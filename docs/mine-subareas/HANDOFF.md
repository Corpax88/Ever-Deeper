# DEV15.70 · Delområdenavn under minikartet

De flytende delområdeskiltene og gulvmarkørene er fjernet fra Mossvein, Moonglass, Emberdeep og Starfall. På dyp 1 vises nærmeste delområdenavn under minikartet innenfor samme avstand som tidligere. Oppdater [DEV](https://corpax88.github.io/Ever-Deeper/dev/) og trykk Continue. Gå mellom Furnace Maze og Cooling Tunnels i Emberdeep for å se navnet skifte.

## Test og publisering

Kanonisk spillkilde er `180b1e7039a8ad07378c7d1c7e00a4a513b396ff` på `codex/mine-subareas-minimap-20261129`. PCK SHA-256 `af3903e79ed594b9f44ba7a462b36df1bcde724eb38b4673a9519c0c63aa773e`.

[Mac-test](https://github.com/Corpax88/Ever-Deeper/actions/runs/46220777973) med Godot 4.7.2 dekket alle tolv navn, navnløse områder og overgangen til dyp 2 og overflaten. 27 skjermbilder ble inspisert fra 667×375, 844×390 og 932×430. Apple WebKit 26.5 bestod ordinær oppstart, lagring og gjenlasting. Fysisk iPhone er uprøvd. Tidligere kjente feil i `onboarding` og `one-point-zero-ui` ble gjenskapt på både DEV15.69 og kandidaten før versjonsbyttet.

[Publisering](https://github.com/Corpax88/Ever-Deeper/actions/runs/46221120936) fra `3f4abd86298c312c557fbe55ff32276f3d5f1b2f` verifiserte alle 26 offentlige filer inkludert LIVE og Worn. [Kvittering](https://github.com/Corpax88/Ever-Deeper/actions/runs/46221120936/artifacts/15293856909).

[Endringsloggen](https://ever-deeper-game.corpax88.chatgpt.site/patch-notes.html#mine-subareas) er publisert fra `b7493f038d5b3ff1ae8f8353c4b8b5878fd11cd2`, versjon 19, publisering `appgdep_6b0b9e9ed5f88191beb6ac6faccaf655`. 91 tidligere utgivelsesoppføringer er bevart og 173 lokale lenker er kontrollert.

## Gjenta testen

Bygg pakken med `python3 .github/mine-subareas/package.py /sti/til/DEV15.69/index.pck /sti/til/kandidat` fra kildegrenen. Basismappen må også inneholde de åtte øvrige DEV15.69-filene. Kjør `tools/review_mine_subareas.gd` med Godot 4.7.2, `--main-pack /sti/til/kandidat/index.pck` og `SUBAREA_OUTPUT` satt til ønsket bildemappe. Se [testoppsettet](../TESTMILJO-HANDOFF.md) for lokal grafisk kjøring.

Stående godkjenning til vanlig GitHub- og DEV-publisering ligger i [AGENTS.md](../../AGENTS.md).
