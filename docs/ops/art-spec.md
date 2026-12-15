# Art Spec — The Lost King

Living reference. Give this to anyone (or any AI tool) making sprites.

## Style
- Gothic, detailed retro pixel art. Mood: castles, ruins, candlelight, moonlit forests.
- Reference feel: 16-bit/32-bit era gothic action-platformers. Our own designs — no copied characters.
- Crisp pixels: **no blur, no anti-aliasing, no soft gradients**. Limited palette per character (about 16–32 colours).
- Transparent background (PNG).

## Sizes
| Thing | Size |
|---|---|
| Game screen | 480 × 270 pixels (scaled up 3× in a window, 4× fullscreen) |
| Tile | 16 × 16 |
| Player / normal mob | about 48 px tall, drawn in a **64 × 64** frame |
| Large mob | 96 × 96 frame |
| Boss | 128 × 128 to 192 × 192 frame |

Every frame of one character uses the **same frame size**, with the feet on the same bottom line, horizontally centred.

## Sprite sheets
- One PNG per animation, frames left to right in one row. Name: `knight_run.png`, `knight_attack_light.png`.
- Character faces **right**. (The game flips it for left.)

## Animations needed
| Character | Animations (approx. frames) |
|---|---|
| Player | idle (4–6), run (8), jump (2), fall (2), land (2), attack_light (4–6), attack_heavy (6–8), roll (6), block (2), block_hit (2), parry (4), hurt (2), death (6–8), heal (6), weapon_skill (6–10, per weapon) |
| Mob | idle, walk, attack (with clear wind-up "telegraph" frames), hurt, stagger, death |
| Boss | idle, walk, 2–4 attacks (each with telegraph), stagger, phase_change, death |

## Tips for AI tools (Gemini / ChatGPT)
- They are good for **concept art and single key poses**. They are weak at frames that stay identical across an animation.
- Ask for: "pixel art sprite, 64x64, side view facing right, transparent background, no anti-aliasing, limited palette".
- Expect to clean up and line frames up by hand (e.g. in Aseprite or LibreSprite) or have an illustrator do it.

## Current placeholder pack
`assets/sprites/gothicvania-cemetery/` — "Gothicvania Cemetery" by Luis Zuno (ansimuz). Public domain (see `LICENSE.txt`). Sound effects in `assets/audio/sfx/`. The pack's music was **not** imported: it needs a credit to Pascal Belisle if we add it.

| Have | Size | Animations |
|---|---|---|
| Hero | 100 × 59 frame | idle 4, run 6, jump 4, attack 5, crouch 1, hurt 1 |
| Skeleton (+ clothed) | 44 × 52 | walk 8, rise-from-grave 6 |
| Ghost | 37 × 65 | float 4 |
| Hell-gato (beast) | 96 × 53 | run 4 |
| Enemy death puff | 44 × 52 | 5 |
| Environment | — | 16 px tileset, background/graveyard/mountains layers (384 px wide, will repeat), props |

**Missing, faked until real art arrives:** roll (crouch frame spun in code + ghost trail), block (attack wind-up frame held), parry (2-frame lance flick + code-drawn spark), heavy attack (slowed attack), death, heal, weapon skills, a boss. These are the first sprites to request.
