# DEV15.74 · Dig Together

Earthshaker digs a one-tile-wide tunnel up to seven tiles long. It starts in the hero's mining direction, uses the existing directional digging animation per tile, and runs back toward the hero. Release Mine once the first tile breaks to let the mole finish by itself. Before the first impact, releasing or turning still cancels automatic activation. Manual Dig Together picks a nearby accessible wall. Ordinary terrain, tool gates, bedrock and the eight-second recharge use the existing rules.

Rebuild against the public DEV15.73 web package with `python3 .github/earthshaker-tunnel/package.py BASE/index.pck CANDIDATE`. Game and authored frame evidence uses Godot 4.7.2 with `--main-pack CANDIDATE/index.pck --script tools/review_earthshaker_tunnel.gd`. Set `EARTHSHAKER_OUTPUT` for the five visual frames. See [testmiljøet](../TESTMILJO-HANDOFF.md).

## QA

Canonical source `c5aad0b88dbc720330a5dd5fbdc7ef9ca0f7a1f1`. Candidate PCK SHA-256 `b19808a3f5f4ddb7f848141c206e39fec44398a1e3248b89633c4582f0e91558`. [Mac QA and WebKit](https://github.com/Corpax88/Ever-Deeper/actions/runs/46274954966) passed. Godot 4.7.2 Apple Metal rendered and passed 122 checks at each of 667×375, 844×390 and 932×430. All 15 [captures](https://github.com/Corpax88/Ever-Deeper/actions/runs/46274954966/artifacts/15315324614) inspected. The Linux headless sequence passed 117 checks and the retained five-world input release test passed. The historical broad mole-autonomy fixture fails on both DEV15.73 and DEV15.74; its results are not acceptance evidence. The current fixture proves four directions, manual and automatic use, the seven-tile cap, width, bedrock and tool gates, cooldown, return, and pre-impact cancellation. Physical iPhone is untested.

## Publisering

[DEV-publisering](https://github.com/Corpax88/Ever-Deeper/actions/runs/46275412408) bestod og alle 26 offentlige filer ble verifisert. [Kvitteringen](publication-receipt.json) bekrefter åtte bevarte LIVE-filer og ni Worn-filer. [Rollback til DEV15.73](https://github.com/Corpax88/Ever-Deeper/actions/runs/46275412408/artifacts/15315821667).

[Endringsloggen](https://ever-deeper-game.corpax88.chatgpt.site/patch-notes.html#earthshaker-tunnel) er publisert med kilde `1f46989eba01c3c66d06b045ff62bd06adc1a4e0`, versjon 23 og publisering `appgdep_6b0c3db5fc54819193687dbf77d34270`. 95 tidligere oppføringer er bevart og 201 unike lokale lenker er verifisert. Den offentlige HTML-filen matcher den reviderte filen.
