"""Generate one knight sprite sheet with Nano Banana 3 via OpenRouter (~4 US cents a picture).

Usage (from the project folder):  python3 tools/nb_gen.py <prompt name> <try number> [extra picture ...]
  e.g.  python3 tools/nb_gen.py run 1
        python3 tools/nb_gen.py idle 2 assets/sprites/knight/nb_raw/hurt_1.jpg   (also match this sheet)
Reads tools/nb_prompts/<name>.txt (+ the shared _knight.txt), attaches assets/sprites/knight/reference.png so the knight
keeps his look, and saves assets/sprites/knight/nb_raw/<name>_<try>.<jpg|png>.
Needs OPENROUTER_API_KEY in .env (never committed). Next step: tools/nb_strips.gd.
"""
import base64, json, os, sys, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
key = next(l.split("=", 1)[1].strip() for l in open(ROOT + "/.env") if l.startswith("OPENROUTER_API_KEY="))
ref = base64.b64encode(open(ROOT + "/assets/sprites/knight/reference.png", "rb").read()).decode()
name, attempt = sys.argv[1], sys.argv[2]
# _knight.txt (look, background, style) is shared by every prompt.
prompt = open("%s/tools/nb_prompts/%s.txt" % (ROOT, name)).read() + "\n" + open(ROOT + "/tools/nb_prompts/_knight.txt").read()

body = {
    "model": "google/gemini-nano-banana-3",
    "modalities": ["image", "text"],
    "image_config": {"aspect_ratio": "16:9"},
    "usage": {"include": True},
    "messages": [{"role": "user", "content": [
        {"type": "text", "text": prompt},
        {"type": "image_url", "image_url": {"url": "data:image/png;base64," + ref}},
    ] + [{"type": "image_url", "image_url": {"url": "data:image/%s;base64,%s" % (
        "png" if f.endswith(".png") else "jpeg", base64.b64encode(open(f, "rb").read()).decode())}}
        for f in sys.argv[3:]]}],
}
req = urllib.request.Request("https://openrouter.ai/api/v1/chat/completions", json.dumps(body).encode(),
                             {"Authorization": "Bearer " + key, "Content-Type": "application/json"})
try:
    resp = json.load(urllib.request.urlopen(req, timeout=300))
except urllib.error.HTTPError as e:
    sys.exit("HTTP %d: %s" % (e.code, e.read().decode()[:500]))
msg = resp["choices"][0]["message"]
imgs = msg.get("images") or []
if not imgs:
    sys.exit("no image; text: %s" % (msg.get("content") or "")[:500])
head, data = imgs[0]["image_url"]["url"].split(",", 1)
ext = "png" if "png" in head else "jpg"  # it often sends JPEG; keep the true type
out = "%s/assets/sprites/knight/nb_raw/%s_%s.%s" % (ROOT, name, attempt, ext)
open(out, "wb").write(base64.b64decode(data))
u = resp.get("usage", {})
print(os.path.relpath(out, ROOT), "| cost $%s | tokens out %s" % (u.get("cost"), u.get("completion_tokens")))
