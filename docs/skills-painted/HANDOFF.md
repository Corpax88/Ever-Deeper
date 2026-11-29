# DEV15.71 · Håndmalt portrett i Skills

Det håndmalte portrettet av Pappa Hammer og muldvarpen bruker en transparent PNG. Blågrå klær og kjøligere pels gir mer kontrast mot den eksisterende gruvebakgrunnen. Åpne **Skills** fra en pågående ekspedisjon i [DEV](https://corpax88.github.io/Ever-Deeper/dev/) for å se portrettet.

Kanonisk spillkilde `107959af72dd2f89cd1b70baa18f17480cf74b0f` fra `codex/skills-painted-portrait-20261129`. Produksjonspakke SHA-256 `31f8a45399cb377e79a35da728d47d59bd0f8fbe65e5c15ffe851d3b5b2f99d3`.

## Bekreftelse og gjentakelse

[Mac-test 46240813467](https://github.com/Corpax88/Ever-Deeper/actions/runs/46240813467) kjørte Godot 4.7.2 ved 667×375, 844×390 og 932×430. Åpning, portrettets transparens, bytte til Map, retur til Skills og lukking ble kontrollert. Seks skjermbilder ble inspisert. WebKit på Mac bestod oppstart, lagring og gjenlasting. Fysisk iPhone er uprøvd.

Bygg fra kildegrenen med `python3 .github/skills-painted/package.py /sti/til/godot /sti/til/DEV15.70/index.pck /sti/til/kandidat`. Grunnpakkens mappe må inneholde de ni DEV-nettfilene. Kjør `tools/review_painted_skills.gd` mot kandidatens PCK med `SKILLS_PORTRAIT=miner-mole-portrait-painted-v2.png` og `SKILLS_OUTPUT` som bildemappe. Testen bruker Mossvein. Det eldre overflatekartet ga samme feil om `MOSS_CAMP_TERRACE_RECT` på publisert DEV15.70 og kandidaten.

[Publisering](https://github.com/Corpax88/Ever-Deeper/actions/runs/46241124290) verifiserte alle 26 offentlige filer. [Kvittering](https://github.com/Corpax88/Ever-Deeper/actions/runs/46241124290/artifacts/15302415749).

[Endringsloggen](https://ever-deeper-game.corpax88.chatgpt.site/patch-notes.html#skills-painted) er publisert fra `d4de715fa81ddd011a191a9c9dca49fe7f0696b8`, versjon 20, publisering `appgdep_6b0bde6dc52c8191ba56a56b7d081927`. 92 tidligere utgivelsesoppføringer er bevart og 174 lokale lenker er kontrollert.
