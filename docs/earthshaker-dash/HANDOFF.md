# DEV15.75 · Raskere Dig Together

Earthshaker has a short windup followed by a continuous spinning dash. The mole lunges head-first, rolls around its direction of travel with an extended paw, and leaves a short spiral of dust and sparks. Existing companion artwork supplies the body and paw. The dash opens eligible terrain in a straight line, one tile wide and up to seven tiles long, and preserves the return run and eight-second cooldown.

Rebuild from the verified public DEV15.74 export with `python3 .github/earthshaker-dash/package.py BASE/index.pck CANDIDATE`. Run `godot --main-pack CANDIDATE/index.pck --script tools/review_earthshaker_dash.gd`. Set `EARTHSHAKER_OUTPUT` for visual captures. See [testmiljøet](../TESTMILJO-HANDOFF.md).
