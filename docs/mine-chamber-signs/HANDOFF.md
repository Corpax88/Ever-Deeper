# DEV15.73 · Flytende kammerskilt fjernet

De flytende skiltene med kammernavn og belønningsstatus er fjernet på dyp 1 og 2 i Mossvein, Moonglass, Emberdeep og Starfall. Dette dekker både Burning Grotto og Deep Burning Grotto. Delområdenavn på dyp 1 vises fortsatt under minikartet. Kammerinnhold, belønninger og spillmeldinger bruker de eksisterende løypene. Oppdater [DEV](https://corpax88.github.io/Ever-Deeper/dev/) og velg Continue. Bruk Burning Grotto i Emberdeep Works for å gjenta spillerprøven.

## Kilde og test

Kanonisk spillkilde `3f26adce9bbf226edea70a05568672c5bb59db0d` på `codex/mine-chamber-signs-20261129`. DEV-PCK SHA-256 `b2f3f69af39fa7007e96509a2467d3f44c35400ccae9b2e6cbdcb4503c1293ba`.

[Mac-testen](https://github.com/Corpax88/Ever-Deeper/actions/runs/46244977908) kontrollerte 68 kamre og belønningsstatus på begge dyp i 667×375, 844×390 og 932×430. Elleve skjermbilder fra [det verifiserte utvalget](https://github.com/Corpax88/Ever-Deeper/actions/runs/46245530392/artifacts/15303243510) ble inspisert. Burning Grotto ble inspisert på alle tre størrelser. Dyp 2 er representert fra alle fire gruver. Apple WebKit 26.5 med Apple GPU bestod oppstart, lagring og gjenlasting. Fysisk iPhone er uprøvd.

Headless på Linux bestod samme 68-kammerstest. På DEV15.72 fant den alle åtte kombinasjoner av gruve og dyp med gamle skilt. `input` bestod. Den bredere `one-point-zero-world` traff samme eksisterende feil ved gruveslag mot et generert malmfelt på både DEV15.72 og DEV15.73. Kodegjennomgangen omfattet også The Deep og Deepheart for tilsvarende flytende navneskilt.

Bygg kandidaten med `.github/mine-chamber-signs/package.py` fra de ni DEV15.72-nettfilene i rollback-arkivet. Kjør `tools/review_mine_chamber_signs.gd` som eksternt skript med Godot 4.7.2 og kandidatens `--main-pack`. Sett `CHAMBER_OUTPUT` til bildemappen. Se [testmiljøet](../TESTMILJO-HANDOFF.md) for kjøring og kilde.

## Publisering

[Publiseringen](https://github.com/Corpax88/Ever-Deeper/actions/runs/46245390542) verifiserte alle 26 offentlige filer. [Kvitteringen](publication-receipt.json) bekrefter åtte bevarte LIVE-filer og ni Worn-filer. [Rollback](https://github.com/Corpax88/Ever-Deeper/actions/runs/46245390542/artifacts/15304055272) inneholder DEV15.72.

[Endringsloggen](https://ever-deeper-game.corpax88.chatgpt.site/patch-notes.html#mine-chamber-signs) er publisert på versjon 22 fra `382bea984702c974f80bbc63cdfcd9de6cacee83`. Publisering `appgdep_6b0beb2ac4d08191b88e5b1cb47173c1` lyktes. 94 eldre oppføringer er bevart og 253 lokale lenker er kontrollert.
