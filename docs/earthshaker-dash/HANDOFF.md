# DEV15.75 · Raskere Dig Together

Earthshaker has a short windup followed by a continuous spinning dash. The mole lunges head-first, rolls around its direction of travel with an extended paw, and leaves a short spiral of dust and sparks. Existing companion artwork supplies the body and paw. The dash opens eligible terrain in a straight line, one tile wide and up to seven tiles long, and preserves the return run and eight-second cooldown.

Rebuild from the verified public DEV15.74 export with `python3 .github/earthshaker-dash/package.py BASE/index.pck CANDIDATE`. Run `godot --main-pack CANDIDATE/index.pck --script tools/review_earthshaker_dash.gd`. Set `EARTHSHAKER_OUTPUT` for visual captures. See [testmiljøet](../TESTMILJO-HANDOFF.md).

## QA

Canonical source `76a62419459ee82cb1a0eb4ac59b8b16e1e7ab6d`. Candidate PCK SHA-256 `db0c08c75d373d370e93748431a8c15b2b404c6875cc6be5f208da13794f6714`. [Mac QA and WebKit](https://github.com/Corpax88/Ever-Deeper/actions/runs/46278069851) passed. Godot 4.7.2 Apple Metal passed 271 checks at 667×375, 844×390 and 932×430. All 15 [captures](https://github.com/Corpax88/Ever-Deeper/actions/runs/46278069851/artifacts/15316888887) inspected. Linux passed 266 focused checks and the retained five-world input release test. First to last impact across seven 48-pixel tiles took 400 ms in every direction. Natural terrain in Mossvein dyp 2 and The Deep each completed seven hits and the return. Earlier Mac fixtures crossed an asynchronous mine relocation while measuring windup; the accepted fixture waits for mine entry to settle before taking measurements. Physical iPhone is untested.
