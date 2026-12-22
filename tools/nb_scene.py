"""Draw one piece of scenery (a backdrop layer or a texture) with Nano Banana 3 via OpenRouter (~4 US cents).

Usage (from the project folder):  python3 tools/nb_scene.py <name> <try number> [extra picture ...]
  e.g.  python3 tools/nb_scene.py sky 1
Reads tools/nb_prompts/scene_<name>.txt + the shared _scene.txt (art style). Optional first lines of the
prompt: "aspect: 1:1" (shape, default 16:9), "folder: enemies" (where to save), "style: _creature" (shared style file).
Attaches the knight (so the style matches) and saves assets/sprites/highland/raw/<name>_<try>.<jpg|png>.
Needs OPENROUTER_API_KEY in .env (never committed). Next step: tools/scenery.gd (see its top comment).
"""
import base64, json, os, sys, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if len(sys.argv) < 3:
    sys.exit("Usage: python3 tools/nb_scene.py <name> <try number> [extra picture ...]")
if not os.path.exists(ROOT + "/.env"):
    sys.exit("No .env file (it holds OPENROUTER_API_KEY=...)")
key = next((l.split("=", 1)[1].strip().strip("\"'") for l in open(ROOT + "/.env") if l.startswith("OPENROUTER_API_KEY=")), "")
if not key:
    sys.exit("No OPENROUTER_API_KEY=... line in .env")
name, attempt, extras = sys.argv[1], sys.argv[2], sys.argv[3:]
path = "%s/tools/nb_prompts/scene_%s.txt" % (ROOT, name)
if not os.path.exists(path):
    sys.exit("No prompt tools/nb_prompts/scene_%s.txt" % name)
# Optional first lines of a prompt file: "aspect: 1:1", "folder: enemies" (save under
# assets/sprites/<folder>/raw/, default highland), "style: _creature" (shared style file, default _scene).
prompt, head = open(path).read(), {"aspect": "16:9", "folder": "highland", "style": "_scene"}
while prompt.split(":", 1)[0] in head:
    first, prompt = prompt.split("\n", 1)
    head[first.split(":", 1)[0]] = first.split(":", 1)[1].strip()
aspect = head["aspect"]
prompt += "\n" + open("%s/tools/nb_prompts/%s.txt" % (ROOT, head["style"])).read()


def picture(p):
    kind = "png" if p.endswith(".png") else "jpeg"
    return {"type": "image_url", "image_url": {"url": "data:image/%s;base64,%s" % (kind, base64.b64encode(open(p, "rb").read()).decode())}}


raw = "%s/assets/sprites/%s/raw/" % (ROOT, head["folder"])
os.makedirs(raw, exist_ok=True)
open(raw + ".gdignore", "a").close()  # Godot must not import the raw tries
body = {"model": "google/gemini-nano-banana-3", "modalities": ["image", "text"],
        "image_config": {"aspect_ratio": aspect}, "usage": {"include": True},
        "messages": [{"role": "user", "content": [{"type": "text", "text": prompt},
                                                  picture(ROOT + "/assets/sprites/knight/nb_raw/idle_2.jpg")] + [picture(f) for f in extras]}]}
req = urllib.request.Request("https://openrouter.ai/api/v1/chat/completions", json.dumps(body).encode(),
                             {"Authorization": "Bearer " + key, "Content-Type": "application/json"})
try:
    resp = json.load(urllib.request.urlopen(req, timeout=300))
except urllib.error.HTTPError as e:
    sys.exit("HTTP %d: %s" % (e.code, e.read().decode()[:500]))
except OSError as e:  # no network, timeout
    sys.exit("Could not reach OpenRouter: %s" % e)
if not resp.get("choices"):
    sys.exit("error: %s" % json.dumps(resp.get("error", resp))[:500])
msg = resp["choices"][0]["message"]
imgs = msg.get("images") or []
if not imgs:
    sys.exit("no image; text: %s" % (msg.get("content") or "")[:500])
head, data = imgs[0]["image_url"]["url"].split(",", 1)
out = "%s%s_%s.%s" % (raw, name, attempt, "png" if "png" in head else "jpg")
open(out, "wb").write(base64.b64decode(data))
print(os.path.relpath(out, ROOT), "| cost $%s" % resp.get("usage", {}).get("cost"))
