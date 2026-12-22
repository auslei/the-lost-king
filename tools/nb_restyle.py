"""Redraw one enemy sprite sheet in our own style with Nano Banana 3 via OpenRouter (~4 US cents).

Usage (from the project folder):  python3 tools/nb_restyle.py <job> <try number> [extra picture ...]
  e.g.  python3 tools/nb_restyle.py skeleton_walk 1
        python3 tools/nb_restyle.py skeleton_rise 1 assets/sprites/enemies/raw/skeleton_walk_1.jpg   (match this look)
Jobs are listed in tools/enemy_jobs.json. First run  Godot --headless --path . -s res://tools/enemy_sheets.gd -- grid
to make the input picture assets/sprites/enemies/raw/<job>_in.png (the current frames on magenta).
Sends that picture, the knight (for the style) and the prompt (tools/nb_prompts/_enemy.txt +
enemy_<creature>.txt); saves assets/sprites/enemies/raw/<job>_<try>.<jpg|png>.
Needs OPENROUTER_API_KEY in .env (never committed). Next step: set "pick" in enemy_jobs.json if it
is not try 1, then  Godot --headless --path . -s res://tools/enemy_sheets.gd -- cut
"""
import base64, json, os, sys, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if len(sys.argv) < 3:
    sys.exit("Usage: python3 tools/nb_restyle.py <job> <try number> [extra picture ...]")
if not os.path.exists(ROOT + "/.env"):
    sys.exit("No .env file (it holds OPENROUTER_API_KEY=...)")
key = next((l.split("=", 1)[1].strip().strip("\"'") for l in open(ROOT + "/.env") if l.startswith("OPENROUTER_API_KEY=")), "")
if not key:
    sys.exit("No OPENROUTER_API_KEY=... line in .env")
name, attempt, extras = sys.argv[1], sys.argv[2], sys.argv[3:]
jobs = json.load(open(ROOT + "/tools/enemy_jobs.json"))
if name not in jobs:
    sys.exit("No job '%s'. Jobs: %s" % (name, ", ".join(jobs)))
job = jobs[name]
if not os.path.exists(ROOT + "/assets/sprites/enemies/raw/" + name + "_in.png"):
    sys.exit("No raw/%s_in.png yet: run  Godot --headless --path . -s res://tools/enemy_sheets.gd -- grid" % name)
rows = -(-job["frames"] // job["cols"])  # rounded up
prompt = open(ROOT + "/tools/nb_prompts/_enemy.txt").read().format(
    frames=job["frames"], cols=job["cols"], rows=rows, what=job["what"],
    design=open("%s/tools/nb_prompts/enemy_%s.txt" % (ROOT, job["creature"])).read().strip(),
    extra="The other attached picture(s) show the SAME creature already redrawn: match that design and its colours exactly.\n" if extras else "")


def picture(path):
    kind = "png" if path.endswith(".png") else "jpeg"
    return {"type": "image_url", "image_url": {"url": "data:image/%s;base64,%s" % (kind, base64.b64encode(open(path, "rb").read()).decode())}}


raw = ROOT + "/assets/sprites/enemies/raw/"
body = {"model": "google/gemini-nano-banana-3", "modalities": ["image", "text"],
        "image_config": {"aspect_ratio": "16:9"}, "usage": {"include": True},
        "messages": [{"role": "user", "content": [{"type": "text", "text": prompt}, picture(raw + name + "_in.png"),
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
