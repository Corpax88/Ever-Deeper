# DEV15.72 · Tydeligere fast fjell i gruvene

Fast fjell har egne håndmalte fjellsider langs gangene i Mossvein, Moonglass, Emberdeep og Starfall. Hakka gir en kort klang og «Unbreakable rock» én gang per trykk på dyp 1 og 2. Oppdater [DEV](https://corpax88.github.io/Ever-Deeper/dev/) og prøv MINE mot fast fjell i Furnace Maze.

Kanonisk spillkilde `7550ef30ec506d15f605d9104eaa9e3a25f2e5a3` fra `codex/bedrock-readability-portrait-20261129`. Produksjonspakke SHA-256 `2127197c7c0591e2b6e5636915fde7af0c5543c814d2d383eff86ddb623009e6`.

## Bekreftelse og gjentakelse

[Mac-test 46242430618](https://github.com/Corpax88/Ever-Deeper/actions/runs/46242430618) kjørte Godot 4.7.2 ved 667×375, 844×390 og 932×430. Testen dekket fire gruver på dyp 1 og en eksponert yttervegg på dyp 2. Den sjekket visning før og ved treff, nytt trykk, visuell respons per hold og at fast fjell ikke tar skade. Tretti Mac-skjermbilder ble inspisert. WebKit på Mac bestod oppstart, lagring og gjenlasting. Fysisk iPhone er uprøvd.

Bygg fra kildegrenen med `python3 .github/bedrock-readability/package.py /sti/til/DEV15.71/index.pck /sti/til/kandidat`. Grunnpakkens mappe må inneholde de ni DEV-nettfilene. Kjør `tools/review_bedrock_readability.gd` mot kandidatens PCK med `BEDROCK_OUTPUT` satt til bildemappen. Lydkallet ble kontrollert i spillets treffløype. Lydutgang på fysisk mobil er uprøvd. Input-testen bestod. Eldre overhaul-test stoppet på samme utdaterte versjonssjekk i DEV15.71 og DEV15.72.

[Publisering](https://github.com/Corpax88/Ever-Deeper/actions/runs/46242891984) verifiserte alle 26 offentlige filer. [Kvittering](https://github.com/Corpax88/Ever-Deeper/actions/runs/46242891984/artifacts/15302259512).

[Endringsloggen](https://ever-deeper-game.corpax88.chatgpt.site/patch-notes.html#bedrock-readability) er publisert fra `f4170c9f44910e0e8e31baac3fd55dfb92bf0733`, versjon 21, publisering `appgdep_6b0be379d4708191a9a50fed74237da7`. 93 tidligere utgivelsesoppføringer er bevart og 175 lokale lenker er kontrollert.
