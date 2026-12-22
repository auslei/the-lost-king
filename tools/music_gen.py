"""Generate one music track with Google Lyria 4 via OpenRouter (about 10 US cents a track).

Usage (from the project folder):  python3 tools/music_gen.py <prompt name> <try number>
  e.g.  python3 tools/music_gen.py cemetery 1
Reads tools/music_prompts/<name>.txt (+ the shared _style.txt) and saves
assets/audio/music/raw/<name>_<try>.<mp3|wav>. Needs OPENROUTER_API_KEY in .env (never committed).
Next step: listen, copy the best try to assets/audio/music/<name>.mp3, let Godot import it,
then set loop=true in <name>.mp3.import.
"""
import base64, json, os, sys, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
key = next((l.split("=", 1)[1].strip().strip("\"'") for l in open(ROOT + "/.env") if l.startswith("OPENROUTER_API_KEY=")), "")
if not key:
    sys.exit("No OPENROUTER_API_KEY=... line in .env")
name, attempt = sys.argv[1], sys.argv[2]
# _style.txt (instrumental, mood, loop rule) is shared by every prompt.
prompt = open("%s/tools/music_prompts/%s.txt" % (ROOT, name)).read() + "\n" + open(ROOT + "/tools/music_prompts/_style.txt").read()

out_dir = ROOT + "/assets/audio/music/raw"
os.makedirs(out_dir, exist_ok=True)  # before paying for a track, be sure there is somewhere to save it
open(out_dir + "/.gdignore", "a").close()  # tells Godot not to import the tries into the game

# Lyria only answers as a stream: the audio arrives in many small base64 pieces.
body = {"model": "google/lyria-4", "modalities": ["text", "audio"], "stream": True,
        "usage": {"include": True}, "messages": [{"role": "user", "content": prompt}]}
req = urllib.request.Request("https://openrouter.ai/api/v1/chat/completions", json.dumps(body).encode(),
                             {"Authorization": "Bearer " + key, "Content-Type": "application/json"})
try:
    resp = urllib.request.urlopen(req, timeout=900)
except urllib.error.HTTPError as e:
    sys.exit("HTTP %d: %s" % (e.code, e.read().decode()[:500]))
pieces, text, usage = [], [], {}
try:
    for line in resp:
        line = line.decode("utf-8", "replace").strip()
        if not line.startswith("data: ") or line == "data: [DONE]":
            continue
        chunk = json.loads(line[6:])
        if chunk.get("error"):
            sys.exit("error: %s" % json.dumps(chunk["error"])[:500])
        usage = chunk.get("usage") or usage
        for choice in chunk.get("choices", []):
            delta = choice.get("delta", {})
            audio = delta.get("audio") or {}
            if audio.get("data"):
                pieces.append(audio["data"])
            if audio.get("transcript"):
                text.append(audio["transcript"])
            if isinstance(delta.get("content"), str):
                text.append(delta["content"])
except OSError as e:  # the connection dropped: keep what already arrived (it is paid for)
    print("stream cut short: %s" % e)
if not pieces:
    sys.exit("no audio; text: %s" % "".join(text)[:500])
# Each piece may be padded on its own, so decode them one by one.
data = b"".join(base64.b64decode(p) for p in pieces)
ext = "wav" if data[:4] == b"RIFF" else "mp3" if data[:3] == b"ID3" or data[:1] == b"\xff" else "ogg" if data[:4] == b"OggS" else "pcm"
out = "%s/assets/audio/music/raw/%s_%s.%s" % (ROOT, name, attempt, ext)
open(out, "wb").write(data)
print(os.path.relpath(out, ROOT), "| %.1f MB | cost $%s | notes: %s" % (len(data) / 1e6, usage.get("cost"), "".join(text)[:200].replace("\n", " ")))
