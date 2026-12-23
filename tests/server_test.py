"""server/wt_server.py against a made-up LibreTranslate and a made-up model."""
import http.client
import json
import os
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "server"))
import wt_server as wt

total = failed = 0


def check(name, got, want):
    global total, failed
    total += 1
    if got != want:
        failed += 1
        print("FAIL %s\n   got:  %r\n   want: %r" % (name, got, want))


class Fake(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    seen = []
    answer = staticmethod(lambda body: (200, b"{}"))

    def log_message(self, *a): pass

    def do_POST(self):
        body = self.rfile.read(int(self.headers.get("Content-Length") or 0))
        self.seen.append((self.path, body, dict(self.headers)))
        status, data = type(self).answer(body)
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)
    do_GET = do_POST


def serve(handler):
    s = ThreadingHTTPServer(("127.0.0.1", 0), handler)
    s.daemon_threads = True
    threading.Thread(target=s.serve_forever, daemon=True).start()
    return s, s.server_address[1]


class Libre(Fake):
    seen = []
    answer = staticmethod(lambda body: (200, json.dumps({"translatedText": "libre"}).encode()))


class Llama(Fake):
    seen = []


def says(text, **more):
    return 200, json.dumps({"choices": [dict({"message": {"content": text}, "finish_reason": "stop"}, **more)]}).encode()


Llama.answer = staticmethod(lambda body: says("Hello\nthere"))
libre, libre_port = serve(Libre)
llama, llama_port = serve(Llama)
wt.Handler.model = wt.Model("http://127.0.0.1:%d" % llama_port, 1, 1, 2)
wt.Handler.libre = wt.urlsplit("http://127.0.0.1:%d" % libre_port)
server, port = serve(wt.Handler)


def post(body, path="/translate", headers=None, method="POST"):
    c = http.client.HTTPConnection("127.0.0.1", port, timeout=10)
    c.request(method, path, body, headers or {"Content-Type": "application/json"})
    r = c.getresponse()
    data = r.read()
    c.close()
    return r.status, data


def ask(q):
    status, data = post(json.dumps({"q": q, "source": "zh", "target": "en", "format": "text"}))
    return json.loads(data)["translatedText"] if status == 200 else status


check("probe", ask("#wt1?"), "#wt1 ok")
check("nothing marked reaches LibreTranslate", len(Libre.seen), 0)
check("old addon", ask("现在去 http://gl.wt/1 "), "libre")
check("handed on unchanged", json.loads(Libre.seen[-1][1])["q"], "现在去 http://gl.wt/1 ")
check("the player's address", Libre.seen[-1][2].get("X-Forwarded-For"), "127.0.0.1")
check("mark inside a text", ask("see #wt1"), "libre")
check("other pages", (post(None, "/languages", method="GET")[0], Libre.seen[-1][0]), (200, "/languages"))

check("translated, one line", ask("#wt1\n你好\n战士=Warrior\n坏\nxp=a=b"), "#wt1 = Hello there")
prompt = json.loads(Llama.seen[-1][1])["messages"][0]["content"]
check("sentence last", prompt.endswith("\n\n你好"), True)
check("words", "战士 translates to Warrior\nxp translates to a=b\n" in prompt, True)
check("no words, no list", "Reference" in wt.build_prompt("你好", []), False)
check("nothing to translate", ask("#wt1\n\n战士=Warrior"), "#wt1 no")
check("too long", ask("#wt1\n" + "好" * 700), "#wt1 no")

link = "#wt1\n看 http://ph.wt/1 和 http://ph.wt/2"
Llama.answer = staticmethod(lambda body: says("look at http://ph.wt/2 and http://ph.wt/1"))
check("links kept", ask(link), "#wt1 = look at http://ph.wt/2 and http://ph.wt/1")
Llama.answer = staticmethod(lambda body: says("look at http://ph.wt/1"))
check("link lost", ask(link), "#wt1 no")
for name, answer in (("left in Chinese", says("你好你好")), ("rambling", says("a " * 200)), ("empty", says(" ")),
                     ("cut off", says("Hello", finish_reason="length")), ("no JSON", (200, b"<html>")),
                     ("other JSON", (200, b"[]")), ("error", (500, b"{}"))):
    Llama.answer = staticmethod(lambda body, a=answer: a)
    check(name, ask("#wt1\n你好"), "#wt1 no")


def slow(body):
    time.sleep(0.5)
    return says("slow")


Llama.answer = staticmethod(slow)
results = []
threads = [threading.Thread(target=lambda: results.append(ask("#wt1\n你好"))) for _ in range(4)]
[t.start() for t in threads]
[t.join() for t in threads]
check("one runs, one waits, two are sent away", sorted(results), ["#wt1 = slow"] * 2 + ["#wt1 no"] * 2)

check("not JSON", post(b"#wt1")[0], 200)
check("huge", post(b"x" * (wt.MAX_BODY + 1))[0], 413)
check("bad length", post(None, headers={"Content-Length": "-5"})[0], 413)

llama.shutdown()
llama.server_close()
wt.Handler.model.checked = -1e9
check("model off", ask("#wt1?"), "#wt1 off")
check("model off, sentence", ask("#wt1\n你好"), "#wt1 off")
check("LibreTranslate still there", ask("hello"), "libre")
libre.shutdown()
libre.server_close()
check("LibreTranslate off", ask("hello"), 502)

print("%d checks, %d failed" % (total, failed))
sys.exit(1 if failed else 0)
