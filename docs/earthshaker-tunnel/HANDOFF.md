# DEV15.74 · Dig Together

Earthshaker digs a one-tile-wide tunnel up to seven tiles long. It starts in the hero's mining direction, uses the existing directional digging animation per tile, and runs back toward the hero. Release Mine once the first tile breaks to let the mole finish by itself. Before the first impact, releasing or turning still cancels automatic activation. Manual Dig Together picks a nearby accessible wall. Ordinary terrain, tool gates, bedrock and the eight-second recharge use the existing rules.

Rebuild against the public DEV15.73 web package with `python3 .github/earthshaker-tunnel/package.py BASE/index.pck CANDIDATE`. Game and authored frame evidence uses Godot 4.7.2 with `--main-pack CANDIDATE/index.pck --script tools/review_earthshaker_tunnel.gd`. Set `EARTHSHAKER_OUTPUT` for the five visual frames. See [testmiljøet](../TESTMILJO-HANDOFF.md).
