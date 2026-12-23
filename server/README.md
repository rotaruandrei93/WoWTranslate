# The better model on your own server

`wt_server.py` puts the free translation model [Hy-MT3](https://huggingface.co/tencent/Hy-MT3-7B-GGUF) (Tencent, Apache 2.0) in front of LibreTranslate.

- Chinese chat for addon version 3.6 or newer goes to Hy-MT3, as a whole sentence and with the addon's word list.
- Everything else (older addon versions, player names, your own messages, other languages) goes to LibreTranslate as before.
- If the model is off, busy or gives a useless answer, LibreTranslate translates the line. The addon notices by itself when the model is there, within 5 minutes.

```
game -> wt_server.py (port 5000) -> llama-server (port 8080, Hy-MT3)
                                 -> LibreTranslate (port 5001)
```

## What you need

- **Python 3.8** or newer. No packages.
- **llama.cpp**: from its [releases](https://github.com/ggml-org/llama.cpp/releases) the *Vulkan* build for Windows x64 or Ubuntu x64. Vulkan works on AMD, NVIDIA and Intel cards. Unpack it anywhere.
- **One model file**:

| File | Size | For |
|---|---|---|
| [`Hy-MT3-7B-Q4_K_M.gguf`](https://huggingface.co/tencent/Hy-MT3-7B-GGUF/resolve/main/Hy-MT3-7B-Q4_K_M.gguf) | 5.1 GB | a graphics card with 8 GB; uses about 5.5 GB of it (best) |
| [`Hy-MT3-1.8B-Q4_K_M.gguf`](https://huggingface.co/tencent/Hy-MT3-1.8B-GGUF/resolve/main/Hy-MT3-1.8B-Q4_K_M.gguf) | 1.3 GB | a smaller card, a card that also runs a heavy game, or no card |

## Set it up

**1. Move LibreTranslate to port 5001.** Started by hand: `libretranslate --port 5001`. With Docker: `-p 127.0.0.1:5001:5000` instead of `-p 5000:5000`.

**2. Start the server** (it starts and stops the model by itself).

Windows:

```bat
py wt_server.py --llama C:\llama\llama-server.exe --model C:\llama\Hy-MT3-7B-Q4_K_M.gguf
```

Linux:

```sh
python3 wt_server.py --llama ~/llama/llama-server --model ~/llama/Hy-MT3-7B-Q4_K_M.gguf
```

**3. Test it.** In the game: `/wt show`, *Status*, *Test the Server*. The server line must say "with the better model".

The router still forwards port 5000 only. Leave 5001 and 8080 closed.

## The graphics card is in another PC

Run the model there, where only your home network can reach it:

```sh
llama-server -m Hy-MT3-7B-Q4_K_M.gguf -ngl 99 -c 4096 -np 2 --host 0.0.0.0 --port 8080
```

and this program on the server, with the address of that PC:

```sh
python3 wt_server.py --model-url http://192.168.1.50:8080
```

That PC can be switched off at any time. LibreTranslate takes over, and those lines are translated again when the model is back and they come up again.

## Settings

`python3 wt_server.py --help` lists them all: ports, how many lines run at the same time (`--parallel`) and how many may wait (`--waiting`).

**Too slow or "out of memory"?** Use the 1.8B file, or `--parallel 1`. Look at the lines llama-server prints at the start: it must name your graphics card.

Chat lines are not logged by this program.
