# Case studies

Two problems from building Naiwa Party with AI coding agents. Each is written as situation → problem → what I did → result → lesson.

---

## 1. An AI-generated character that fell apart in motion

**Situation.** Over three weeks, the agents had rebuilt 奶蛙 several times as a hand-scripted model. It never looked right.
I generated a humanoid 奶蛙 in Meshy, with its automatic rig, and exported it as GLB (Mixamo-style skeleton, 30 fps).

**Problem.** In motion, Meshy's own preview dragged the belly out of shape "like a deflated balloon". The game also does
not play animation clips: every pose is computed in code each frame (`scripts/frog_human.gd`).

**What I did.**
- Gave one rule instead of instructions: *every motion must be smooth and humanlike, with no distortion or stretching;
  if an old motion breaks the rule, make a new one to replace it.*
- Asked for a demo video of every motion, and reviewed it frame by frame.

**What the agent found and built.**
- The belly skin was 35–68 % weighted to the thigh bones. The weights were fixed; the mesh shape was left alone.
- Meshy's animations were discarded. Every motion starts from the bind pose:
  - the torso never bends, so the belly stays round;
  - planted feet do not slide (measured per frame in `tests/human_shots_v124.gd`).
- It added a crouch I had not asked for, because the old crouch squashed the whole model, which breaks the rule.

**The rounds.**

| Round | My feedback | Change |
|---|---|---|
| 1 | Armpit dent; first-person arm blurry, wrong colour, cut end visible | Upper-arm skin was weighted to the collarbone; arm normals rebuilt, mesh holes patched |
| 2 | Popsicle held the wrong way round | Item orientation fixed |
| 3 | Two-handed holds and a laugh face | Short arms → side-on rifle stance, big parcel carried on the head |
| 4 | Laugh face rejected (eyes not closed, mouth grotesque); asked for blinking and eyes that follow players | A separate mouth placed over the face |
| 5 | "Is pasting a separate mouth on the face the right method?" | Real lips cut open along the model's own lip line; hinged eyelids; gaze capped at 22° |
| 6 | Happy, except one eye not following and see-through gaps when laughing | Eyes fixed; gap "fixed" without reproducing it first — it was still there |
| 7 | "Still see-through. Keep going and check properly." Also: each player should see the eyes looking at *them* | 264-angle automated leak test reproduced 7 leaks. Cause: lips only ~70 % on the head bone, mouth interior 100 %. Fixed → 0 / 264. Gaze computed locally per viewer |

**Result.** Released after 7 rounds and 8 demo videos, about 61 hours start to finish. Seated poses (cars, bumper cars) and
cart pushing followed the same day.

**Lessons.**
1. Fix causes, don't cover them up.
2. Reproduce a bug before fixing it.
3. Leave alone what the reviewer already approved.
4. Generative 3D tools save the modelling, but their auto-rigs fail in systematic ways. A general model downstream can
   diagnose and repair them.

---

## 2. "Why does it look cheap?" — finding an art direction

**Situation.** After 116 builds the game worked, but looked cheap next to a short AI-made demo shared online. Should it move
to the web? Change engine?

**Diagnosis by the agent.**
- No global illumination, volumetric fog, reflections or reflection probes.
- A procedural sky in all 14 environments.
- 88 materials using vertex colour as albedo.
- No art direction had ever been set, and "looks good" was never part of the release checklist.
- Stay in Godot:
  - the gap is lighting and materials, not the engine;
  - Godot scenes are text, so the agent can edit them directly;
  - a web export would drop the renderer features that matter.

**Iterations.**
1. Lighting and material sample on one map: frame time 11.6 → 21.1 ms, labelled "not shippable as is".
2. Plush-toy style board, then the same 4 maps in "cinematic realism"; 11 side-by-side shots per style.
   The agent recommended plush. I chose realism.
3. "Too dark, like an old film." → everything brightened, ACES tonemapping.
4. "Not just brighter — the castle shot is now too bright." → **cinematic, readable**:
   - warm key vs. cool ambient;
   - low side sun;
   - light haze;
   - about 60 % of the wear;
   - AgX contrast 1.35 with saturation 1.2 restored. ACES was rejected as too saturated and contrasty.

![four looks](media/art_direction_2x2.jpg)

**Result.** Approved, then rolled out the same day to 5 maps, with per-map settings (the `CINE` table in
`tools/build_maps_v33.gd`) and three quality tiers in `scripts/map_look.gd`.

| Tier | What it enables |
|---|---|
| Fine | SDFGI + SSR + volumetric fog |
| Standard | Fog only |
| Smooth | Everything off |

Standard tier: 11–16 ms per frame.

**Lessons.**
1. Name the dimension that is wrong. "Too dark" was read as "make it brighter".
2. Side-by-side options from a fixed camera beat "please improve it".
3. The agent's recommendation and the owner's choice can differ. Its job is to state the cost of the choice: realism
   exposes the weak models.
