#!/usr/bin/env python3
"""Translation server for WoWTranslate: a better model in front of LibreTranslate.

It listens where LibreTranslate used to (port 5000). Lines the addon marks with
"#wt1" go to the Hy-MT3 model (llama.cpp); everything else is handed to
LibreTranslate unchanged, so older versions of the addon keep working.
Only Python 3.8 or newer is needed. See README.md in this folder.

A marked request is an ordinary LibreTranslate request whose text is

    #wt1?                 is the model there?   answer: "#wt1 ok" or "#wt1 off"
    #wt1                  first line, then the sentence, then one line per word
    <Chinese sentence>    of the addon's list
    <Chinese>=<English>

and the answer is "#wt1 = <English>", "#wt1 no" (this line failed: ask the old
way) or "#wt1 off" (no model right now).
"""
import argparse
import http.client
import json
import os
import re
import signal
import subprocess
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit

MARK = "#wt1"
MAX_BODY = 64 * 1024
MAX_SENTENCE = 600          # characters; a chat line has 255 bytes
MAX_TERMS = 30
LINK = re.compile(r"http://ph\.wt/\d+")
CHINESE = re.compile("[\u3400-\u9fff]")
HOP = {"connection", "keep-alive", "proxy-authenticate", "proxy-authorization", "te",
       "trailer", "transfer-encoding", "upgrade", "content-length", "host"}
BACKGROUND = ("[Background Information]\nChat between players of World of Warcraft. "
              "Short, casual gamer English.\n\n")


def build_prompt(sentence, terms):
    prompt = BACKGROUND
    if terms:
        prompt += "Reference the following translations:\n"
        prompt += "\n".join("%s translates to %s" % term for term in terms) + "\n\n"
    return (prompt + "Translate the following text into English. Note that you must ONLY output the "
            "translated result without any additional explanation:\n\n" + sentence)


def parse(text):
    """The sentence and the word list of a marked request; None if malformed."""
    lines = text.split("\n")
    if len(lines) < 2 or lines[0] != MARK:
        return None
    sentence = lines[1].strip()
    if not sentence or len(sentence) > MAX_SENTENCE:
        return None
    terms = []
    for line in lines[2:2 + MAX_TERMS]:
        word, sign, english = line.partition("=")
        if sign and word and english and len(line) < 200:
            terms.append((word, english))
    return sentence, terms


def check_answer(sentence, answer):
    """The answer as one line, or None if it cannot be a translation."""
    answer = " ".join(answer.split())
    if not answer or len(answer) > 80 + 8 * len(sentence):
        return None
    if sorted(LINK.findall(answer)) != sorted(LINK.findall(sentence)):
        return None         # an item link got lost or doubled
    if len(CHINESE.findall(answer)) > 2:
        return None         # left untranslated
    return answer


class Model:
    """Talks to llama.cpp's llama-server."""

    def __init__(self, url, parallel, max_waiting, timeout):
        parts = urlsplit(url)
        self.host, self.port = parts.hostname, parts.port or 80
        self.slots = threading.BoundedSemaphore(parallel)
        self.places = threading.BoundedSemaphore(parallel + max_waiting)
        self.timeout = timeout
        self.checked, self.alive = -1e9, False
        self.lock = threading.Lock()

    def _request(self, method, path, body=None, timeout=None):
        conn = http.client.HTTPConnection(self.host, self.port, timeout=timeout or self.timeout)
        try:
            conn.request(method, path, body, {"Content-Type": "application/json"} if body else {})
            answer = conn.getresponse()
            return answer.status, answer.read()
        finally:
            conn.close()

    def ready(self):
        """Is the model loaded? Looked up at most every 5 seconds."""
        with self.lock:
            if time.monotonic() - self.checked > 5:
                try:
                    self.alive = self._request("GET", "/health", timeout=2)[0] == 200
                except (OSError, http.client.HTTPException):
                    self.alive = False
                self.checked = time.monotonic()
            return self.alive

    def translate(self, sentence, terms):
        """English, or None when this line did not work out."""
        if not self.places.acquire(blocking=False):
            return None                 # too many lines waiting already
        try:
            with self.slots:
                body = json.dumps({
                    "messages": [{"role": "user", "content": build_prompt(sentence, terms)}],
                    "temperature": 0, "max_tokens": 200, "cache_prompt": True,
                }).encode()
                status, answer = self._request("POST", "/v1/chat/completions", body)
            if status != 200:
                return None
            choice = json.loads(answer)["choices"][0]
            if choice.get("finish_reason") == "length":
                return None
            return check_answer(sentence, choice["message"]["content"])
        except (OSError, http.client.HTTPException):
            self.checked = -1e9         # look again before the next line
            return None
        except (ValueError, KeyError, IndexError, TypeError):
            return None
        finally:
            self.places.release()


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    timeout = 30
    model = None
    libre = None

    def log_message(self, *args):
        pass                            # chat lines are nobody's business

    def reply(self, status, body, headers=()):
        self.send_response(status)
        for name, value in headers or [("Content-Type", "application/json")]:
            self.send_header(name, value)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def reply_text(self, text):
        self.reply(200, json.dumps({"translatedText": text}, ensure_ascii=False).encode())

    def handle_any(self):
        try:
            length = int(self.headers.get("Content-Length") or 0)
        except ValueError:
            length = -1
        if length < 0 or length > MAX_BODY or self.headers.get("Transfer-Encoding"):
            self.close_connection = True
            return self.reply(413, b'{"error":"request too large"}')
        body = self.rfile.read(length)
        if self.command == "POST" and urlsplit(self.path).path == "/translate" and MARK.encode() in body:
            try:
                text = json.loads(body)["q"]
            except (ValueError, KeyError, TypeError):
                text = None
            if isinstance(text, str) and text.startswith(MARK):
                return self.answer_marked(text)
        self.forward(body)

    do_GET = do_POST = do_HEAD = do_OPTIONS = handle_any

    def answer_marked(self, text):
        if not self.model.ready():
            return self.reply_text(MARK + " off")
        if text == MARK + "?":
            return self.reply_text(MARK + " ok")
        asked = parse(text)
        english = self.model.translate(*asked) if asked else None
        self.reply_text(MARK + " = " + english if english else MARK + " no")

    def forward(self, body):
        headers = {k: v for k, v in self.headers.items() if k.lower() not in HOP}
        headers["X-Forwarded-For"] = self.client_address[0]     # its limits count per player
        conn = http.client.HTTPConnection(self.libre.hostname, self.libre.port or 80, timeout=25)
        try:
            conn.request(self.command, self.path, body or None, headers)
            answer = conn.getresponse()
            data = answer.read()
            kept = [(k, v) for k, v in answer.getheaders() if k.lower() not in HOP | {"date", "server"}]
        except (OSError, http.client.HTTPException):
            return self.reply(502, b'{"error":"LibreTranslate is not answering"}')
        finally:
            conn.close()
        self.reply(answer.status, data, kept)


def main():
    p = argparse.ArgumentParser(description="Hy-MT3 in front of LibreTranslate, for WoWTranslate")
    p.add_argument("--port", type=int, default=5000, help="where the addon asks (default 5000)")
    p.add_argument("--host", default="0.0.0.0", help="address to listen on (default: all)")
    p.add_argument("--libre", default="http://127.0.0.1:5001", help="LibreTranslate (default %(default)s)")
    p.add_argument("--llama", help="path of llama-server; started and stopped with this program")
    p.add_argument("--model", help="path of the .gguf file (with --llama)")
    p.add_argument("--model-url", default="http://127.0.0.1:8080",
                   help="llama-server that runs already, here or on another PC (default %(default)s)")
    p.add_argument("--parallel", type=int, default=2, help="lines translated at the same time (default 2)")
    p.add_argument("--waiting", type=int, default=6,
                   help="lines that may wait; more than that go to LibreTranslate (default 6)")
    p.add_argument("--timeout", type=float, default=15, help="seconds the model gets for a line (default 15)")
    args = p.parse_args()
    if bool(args.llama) != bool(args.model):
        p.error("--llama and --model belong together")
    for path in (args.llama, args.model):
        if path and not os.path.isfile(path):
            p.error("no such file: " + path)
    if args.parallel < 1 or args.waiting < 0:
        p.error("--parallel must be at least 1, --waiting at least 0")

    Handler.model = Model(args.model_url, args.parallel, args.waiting, args.timeout)
    Handler.libre = urlsplit(args.libre)
    def stop(*_):
        raise KeyboardInterrupt
    signal.signal(signal.SIGTERM, stop)     # so that the model is stopped as well
    server = ThreadingHTTPServer((args.host, args.port), Handler)
    server.daemon_threads = True
    child = None
    if args.llama:
        child = subprocess.Popen([
            args.llama, "-m", args.model, "-ngl", "99", "-c", str(2048 * args.parallel),
            "-np", str(args.parallel), "--host", "127.0.0.1", "--port", str(Handler.model.port)])
    try:
        print("WoWTranslate server on port %d, LibreTranslate at %s" % (args.port, args.libre), flush=True)
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
        if child:
            child.terminate()
            child.wait()


if __name__ == "__main__":
    sys.exit(main())
