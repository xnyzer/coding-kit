---
id: F-073
title: Abgleich prüft Toolchain, Pflicht-Rezepte und Standards-Slot
type: fix
status: DONE
size: M
created: 2026-11-22
done: 2026-12-14
depends-on:
superseded-by:
---

# F-073 — Abgleich prüft Toolchain, Pflicht-Rezepte und Standards-Slot

## Erfassung

**Problem:** Der Abgleich setzt stillschweigend voraus, dass ein Projekt den Vertrag
erfüllt. Fehlt etwas, meldet er nichts oder bricht ab. So verlor eine `kept`-justfile die
Pflicht-Rezepte, und Skills, die `just features-index` aufrufen, wären gescheitert.

**Ziel:**
- **Ist:**
  - `lock-check` bricht ohne `mise.toml` mit Exit 1 ab und gibt keine Zeile aus, die
    sich auswerten lässt.
  - `detect` meldet ein deklariertes Fragment als `covered`, obwohl der Slot fehlt. Der
    Skill bietet Fragmente ohne Slot an und beschreibt nicht, wie man den Slot repariert.
  - Bei `keep` fehlen `features-index`, `bump-tools`, `license-check` und die
    Index-Prüfung in `check`, ohne dass es gemeldet wird.
  - A2 Schritt 11 verlangt `just check` und nennt keinen Ersatz, wenn es keine justfile
    gibt.
- **Soll:** Der Abgleich prüft den Vertrag ausdrücklich und meldet jede Lücke mit dem
  Weg, sie zu schließen.
- **Reproduzieren:**
  - Projekt ohne `mise.toml` → `lock-check`.
  - Projekt mit `keep`-Zeile für eine alte justfile → `merge` und Schritt 11.

**Lösungsskizze:** (Stand nach dem Plan vom 2026-12-14)
- Ein neuer Skript-Befehl prüft die justfile: die Rezeptnamen gegen den Standard-Satz aus
  MANIFEST § Module contract, und ob `check` Index-Prüfung, Workflow-Lint und gegebenenfalls
  `license-check` aufruft. Er läuft in jedem Abgleich nach dem Übernehmen der Dateien und im
  Vergleich; der Abgleich bietet an, Fehlendes einzufügen.
- `lock-check` gibt ohne `mise.toml` die Zeile `mise none` aus und endet mit 0.
- `detect` meldet einen fehlenden Slot als eigene Zeile und zählt ein deklariertes Fragment
  dann als `missing`. Der Skill fragt vor den Fragmenten nach der Reparatur und setzt das
  Markerpaar `module:coding-standards` nach dem Merge als reinen Wrapper.
- Ohne justfile nennt Schritt 11 die eigenen Checks des Projekts als Ersatz, wie die
  globale Regel „falls vorhanden“.

**Abhängigkeiten:** keine.

## Spezifikation

Grundlage ist ein Probeprojekt im Scratchpad (2026-12-14, Stand 3.20.0). Alle vier Lücken
der Erfassung bestehen:
- **Toolchain:** `lock-check` endet ohne `mise.toml` mit Exit 1 und ohne auswertbare
  Zeile. Nur `compare` umgeht das mit einer eigenen Zeile.
- **Slot:** Ohne den Slot `module:coding-standards` meldet `detect` das Sprachfragment des
  Moduls als `covered`. `zones` meldet dieselben Fragmente als `unmarked`; keine Zeile
  davon steht im Projekt, und der nächste Lauf bringt sie auch nicht.
- **justfile:** Mit `keep`-Zeile und unverändertem Template ist die Klasse `project-only`,
  es gibt also gar keine Frage zur Datei. Im Versuch fehlten sechs Standard-Rezepte und
  `license-check`, dazu in `check` die Index-Prüfung, der Workflow-Lint und das
  Lizenz-Gate.
- **Abschluss:** A2 Schritt 11 verlangt `just check` ohne Ersatz. build-step und step-done
  haben die Regel für Projekte ohne justfile schon.

### Abnahmekriterien

- [x] AC-1 — Gegeben ein Projekt und das Template, wenn `template-sync.sh recipe-check`
  läuft, dann gibt es je Rezept des Standard-Satzes (MANIFEST § Module contract) eine
  Zeile `recipe <name> <present|missing>` und je Prüfung, die `check` in der Vorlage
  aufruft, eine Zeile `gate <features-index|workflow-lint|license-check>
  <called|missing>`, mit Exit 0. `license-check` gehört nur dazu, wenn das Modul der
  Antworten das Rezept hat. Ohne justfile gibt es die eine Zeile `justfile none`, Exit 0.
  Negativfall: `docs-only` bekommt keine Zeile zu `license-check`. — belegt: Gruppe
  `recipes` (alle fünf Vorlagen, alte justfile, keine justfile, docs-only mit genau 12
  Zeilen), unter dash, bash, mawk und gawk.
- [x] AC-2 — Gegeben eine justfile, die ein Rezept über einen Alias oder einen `import`
  liefert oder eine Prüfung über eine Abhängigkeit von `check` oder über `just <name>`
  aufruft, dann zählt das als `present` bzw. `called`. Negativfall: Eine auskommentierte
  Zeile zählt nicht, und der Befehl führt nichts aus der justfile aus, auch keine
  Backticks. — belegt: Gruppe `recipes` (Alias, `import`, Abhängigkeit, `just <name>`,
  Kommentar; „nothing executed or written“); Rezeptnamen gegen das echte `just`
  verglichen.
- [x] AC-3 — Gegeben eine Lücke in der justfile, wenn update-conventions die Dateien
  übernommen hat (A2 Schritt 5), dann nennt es jede Lücke und bietet an, das Rezept oder
  den Aufruf aus der Vorlage einzufügen: mit Diff und Bestätigung, eigene Rezepte und die
  Registry-Zeile bleiben. Danach läuft die Prüfung erneut. Das gilt für jede Klasse der
  justfile, auch `project-only`. „Diesmal nicht“ speichert nichts; die Lücke steht im
  Bericht und im Protokoll, und der nächste Lauf nennt sie wieder. `status` berichtet nur.
  Negativfall: Ohne Lücke kommt keine Frage. — belegt: Probeprojekt mit alter justfile und
  `keep`-Zeile (`project-only`): vorher 10 Lücken, nach dem Einfügen keine, das echte
  `just check` läuft durch; Diff des Skills.
- [x] AC-4 — Gegeben ein Projekt ohne `mise.toml`, wenn `lock-check` läuft, dann gibt es die
  Zeile `mise none` aus und endet mit 0; choose-stack § Lock-Datei sagt, was sie bedeutet,
  und der Vergleich meldet weiter `lock-check no-mise-toml`. Negativfall: Ein Ordner, den
  es nicht gibt, bleibt ein Fehler. — belegt: Tests in `lock.sh` (Zeile, Exit 0, auch mit
  `.mise.toml`; fehlender Ordner verweigert) und `compare.sh`; choose-stack § Lock-Datei.
- [x] AC-5 — Gegeben eine `CODING-STANDARDS.md` ohne unversehrten Slot, wenn `detect` ohne
  `--changed` und ohne Signale läuft, dann beginnt die Ausgabe mit `slot <datei>
  <missing|broken>`. In jedem Modus ist ein Fragment, das das Modul deklariert, dann
  `missing` statt `covered`. Negativfall: Mit unversehrtem Slot gibt es keine `slot`-Zeile,
  und ein deklariertes Fragment bleibt auch ohne Marker `covered`. — belegt: Abschnitt
  „the standards slot“ in `detect.sh`: kein Slot, nur ein Marker, unversehrt, Datei fehlt,
  `--changed`, Signale.
- [x] AC-6 — Gegeben eine `slot`-Zeile, wenn update-conventions die Erkennung durchläuft,
  dann fragt es vor jedem Fragment, ob der Slot repariert werden soll. Bei Ja setzt es nach
  dem Merge (A2 Schritt 6) das Markerpaar, sofern der Merge es nicht schon gebracht hat;
  danach bietet `zones` die Fragmente als `new` an. Negativfall: Bei Nein kommt kein
  Fragment in `FRAGMENTS`, die fehlenden werden nur genannt. — belegt: Probeprojekte (Slot
  weg, ein Marker weg, Marker weg bei vorhandenen Fragmenten, `docs-only`): nach der
  Reparatur keine `slot`-Zeile, die Fragmente `new` bzw. `identical`; Wortlaut von A2
  Schritt 2 und 6.
- [x] AC-7 — Gegeben ein Projekt ohne justfile, wenn der Abgleich abschließt, dann laufen
  statt `just check` die eigenen Checks des Projekts aus CLAUDE.md oder README, und ihr
  Ergebnis steht im Protokoll (`green`, `red`). Negativfall: Findet sich keiner, sagt der
  Lauf das und trägt `not-run` ein; er rät keinen Stack und meldet nichts als grün. —
  belegt: Probeprojekt ohne justfile: eigener Check aus der README lief, `log-end` trug
  `green` ein; Negativfall am Wortlaut von A2 Schritt 11.
- [x] AC-8 — Gegeben ein Vergleich (compare-template), dann stehen fehlende Rezepte und
  Prüfungen als Funde im Bereich Vertrag, ein Projekt ohne justfile mit einer Zeile.
  Negativfall: `present` und `called` bekommen keinen Eintrag, und die `slot`-Zeile wird
  kein Fund, weil `unmarked` und die Hunks der Datei das schon zeigen. — belegt:
  `compare.sh` (fehlende Rezepte und Prüfungen mit Eintrag, vorhandene ohne, ohne justfile
  eine Zeile, `slot` kein Fund).
- [x] AC-9 — Gegeben `just check` im Kit, dann ist es rot, wenn die Rezeptnamen im Skript
  und im MANIFEST auseinanderlaufen oder einer justfile der Vorlage eines davon fehlt. —
  belegt: Validator an vier Kopien mit je einem Fehler rot, ohne Fehler grün;
  `just check`.

### Randfälle

- EC-1 — `import` wird verfolgt, `mod` nicht: Rezepte eines Moduls heißen `mod::name` und
  erfüllen den Vertrag nicht. Eine importierte Datei, die fehlt, bricht nichts ab.
- EC-2 — Die Datei heißt `Justfile` oder `.justfile`, wie `just` es erlaubt → sie zählt.
- EC-3 — Keine Antworten-Datei → verglichen wird mit dem Standard-Satz ohne
  `license-check`, mit Hinweis auf stderr wie bei `detect`.
- EC-4 — Die Registry nimmt die Datei mit `skip` aus dem Abgleich → Lücke oder fehlender
  Slot werden nur genannt, ohne Angebot.
- EC-5 — Das eingefügte Rezept braucht mehr als sich selbst, etwa eine Variable der
  justfile oder eine Dev-Dependency → das gehört in denselben Diff bzw. wird dabei genannt.
- EC-6 — Die justfile wurde in Schritt 5 mit „diesmal nicht“ zurückgestellt → die Lücke
  wird mit dem Hinweis genannt, dass die zurückgestellte Fassung sie schließt.
- EC-7 — Die `CODING-STANDARDS.md` fehlt ganz → keine `slot`-Zeile und kein anderer Zustand
  als heute: Der Merge bietet die Datei samt Slot und deklarierten Fragmenten an.
- EC-8 — Fragment-Blöcke stehen ohne Slot in der Datei → das Markerpaar kommt um sie herum,
  sonst hinter den letzten Abschnitt. Stehen die Regeln ohne jeden Marker da, wird der
  Text gezeigt und gefragt, damit er nicht doppelt hineinkommt.
- EC-9 — Nur eine `.mise.toml` → ebenfalls `mise none`, denn der Vertrag nennt `mise.toml`.

### Bekannte Einschränkung

Die Prüfung liest Text. Ruft `check` ein eigenes Skript auf, das die Index-Prüfung startet
(etwa `pnpm run ci`), sieht sie das nicht und meldet `missing`. Der Skill schaut deshalb
vor dem Angebot in das Rezept `check` und sagt es dazu.

### Nicht-Ziele

- Keine dauerhafte Ablehnung eines Pflicht-Rezepts, kein neuer Zeilentyp in der Registry.
- Keine Rezept-Prüfung in step-done, choose-stack oder new-project.
- Nicht geprüft wird, was die übrigen Rezepte tun; nur ihre Namen und die Aufrufe in
  `check`.
- Keine justfiles in Unterordnern und keine Prüfung je Paket → F-076.
- Keine neuen Pflicht-Rezepte: `audit` → F-087, `test-integration` → F-112. Sie erweitern
  später nur die Liste.
- Kein Angleichen aus dem Vergleich heraus → F-107.

### Tests

- AC-1, AC-2: neue Gruppe `recipes` in `tests/template-sync/` — vollständige justfile je
  Modul, alte justfile, docs-only, keine justfile; Alias, `import`, Abhängigkeit,
  `just <name>`, Kommentarzeile; ein Backtick, der eine Datei anlegen würde, legt keine an.
- AC-3, AC-6, AC-7: manuell — ein Abgleich an Probeprojekten im Scratchpad und der Diff des
  Skills gegen die Kriterien.
- AC-4: `lock.sh` (Zeile, Exit 0, fehlender Ordner) und `compare.sh`.
- AC-5: `detect.sh` — ohne Slot, mit offenem Slot, mit unversehrtem Slot, ohne Datei, mit
  `--changed`.
- AC-8: `compare.sh`.
- AC-9: Gegenprobe — ein Name im Skript, im MANIFEST und in einer Vorlage entfernt; der
  Validator muss jedes Mal rot sein.

### Einbettung

- Berührt: `template-sync.sh` (neuer Befehl, `lock-check`, `detect`, `compare`, Kopf), die
  Tests dazu, `scripts/validate.py`, MANIFEST (§ Module contract, § Detection),
  `update-conventions`, `choose-stack` (§ Lock-Datei), `deviation-analyst.md`, README,
  CHANGELOG und `plugin.json`. Skill-Änderungen laufen über /add-skill.
- prep-step und step-done lesen `detect` auch. Ihr Text passt schon: „ohne Fragment-Slot
  nur melden“. Neu ist nur, dass sie ein deklariertes Fragment ohne Slot jetzt sehen.
- Ein Projekt ohne `mise.toml`, das schon einen Vergleich hat, sieht dessen Eintrag einmal
  als geändert, weil die Zeile jetzt von `lock-check` selbst kommt.
- F-082 (Bedienung): Der Abgleich bekommt nur dann neue Fragen, wenn etwas fehlt.
- Keine neuen Dependencies, keine Migration. Die Prüfung liest nur; geschrieben wird erst
  nach Bestätigung.

### Offene Fragen

Keine.

### Entscheidungen

- 2026-12-14 — Der Abgleich bietet an, fehlende Rezepte einzufügen, statt nur zu melden.
  Entscheidung des Nutzers nach Empfehlung.
- 2026-12-14 — Kein dauerhaftes Nein. Entscheidung des Nutzers nach Empfehlung. Grund: Die
  Skills rufen diese Namen auf, und ein Rezept mit einer Hinweiszeile genügt. Verworfen:
  eine Rules-Zeile `recipe:NAME`.
- 2026-12-14 — Die Prüfung läuft im Abgleich und im Vergleich, nicht in step-done.
  Entscheidung des Nutzers nach Empfehlung; den Vergleich hat F-092 hierher gegeben.
- 2026-12-14 — Geprüft wird in jedem Lauf nach dem Übernehmen, nicht nur bei `kept` oder
  `keep` (Skizze). Grund: Bei unverändertem Template ist die Klasse `project-only`, und die
  Lücke bliebe unbemerkt.
- 2026-12-14 — Das Skript liest die justfile als Text, statt `just` zu fragen. Grund: Das
  geht auch ohne eingerichtetes `just` und führt sicher nichts aus. Ein Versuch las alle
  fünf Vorlagen und die Sonderfälle aus AC-2 richtig, auch unter mawk und gawk. Verworfen:
  `just --dump` als JSON — braucht das Werkzeug und einen JSON-Leser in der Shell;
  `just --summary` — lässt Aliase weg.

## Plan

**Größe:** M — rund 13 Dateien und 400 bis 500 Zeilen, Tests eingeschlossen. Der Weg ist an
einem Prototyp und an allen fünf Vorlagen erprobt. In Projekten ändert sich nichts ohne
Bestätigung.

**Ansatz:** Was sich eindeutig feststellen lässt, stellt das Skript fest, und der Skill
fragt: Der neue Befehl `recipe-check` liest die justfile, `detect` und `lock-check` melden
fehlenden Slot und fehlende `mise.toml` als eigene Zeile. Was gilt, gibt die Vorlage vor:
Verlangt werden die Namen des Standard-Satzes und die Aufrufe, die `check` in der justfile
des Moduls macht. So kommt `license-check` nur bei Modulen dazu, die es haben, und im Skript
steht kein Modulname.

Verworfen:
- `just` selbst fragen (`--dump`, `--summary`): siehe Entscheidungen.
- Die justfile mit der gerenderten vergleichen: Das tut der Merge schon, sagt aber nicht,
  welche der Unterschiede den Vertrag verletzen.
- Den Slot vom Skript setzen lassen: Es sind zwei Zeilen an einer Stelle, die von der Datei
  abhängt (EC-8). Der Skill setzt sie, `zones` prüft sie danach.

Beide Substeps kommen in die Version 3.21.0. Das CHANGELOG bekommt einen kurzen Abschnitt
`### Template`, weil sich das MANIFEST ändert: Keine Datei in Projekten ändert sich dadurch,
aber der nächste Abgleich kann Lücken in der justfile melden.

### F-073a — Pflicht-Rezepte der justfile prüfen

Zuerst die Tests, die rot sein müssen, dann der Befehl.

- **`template-sync.sh recipe-check [--answers FILE] TEMPLATE PROJECT`:** liest Rezepte,
  Aliase und importierte Dateien als Text und verfolgt von `check` aus Abhängigkeiten und
  Aufrufe `just <name>`. Zeilen und Zustände wie in AC-1, beschrieben im Kopf des Skripts.
- **`compare`:** nimmt die Zeilen in den Bereich Vertrag auf. `deviation-analyst` lernt die
  neuen Zustände.
- **Validator und MANIFEST:** Die Liste der Namen steht im Skript. `just check` vergleicht
  sie mit § Module contract und mit jeder justfile der Vorlage; bisher prüft es dort nur
  einzelne Rezepte.
- **`update-conventions` über /add-skill:** die Prüfung am Ende von A2 Schritt 5 mit
  Angebot, Diff und erneuter Prüfung, dazu `status` und das Protokoll. Schritt 11, A3 und A4
  bekommen den Ersatz für Projekte ohne justfile.
- **Tests:** neue Datei `tests/template-sync/recipes.sh` mit ihrer Gruppe, Ergänzung in
  `compare.sh`; Gegenprobe durch eingebaute Fehler.
- **Probelauf** im Scratchpad: ein Projekt mit alter justfile und `keep`-Zeile, eines ohne
  justfile; nach dem Einfügen muss das echte `just check` laufen.
- `plugin.json` und CHANGELOG 3.21.0, README-Zeile zu update-conventions;
  `HOW-TO-CODE-WITH-CLAUDE.md` nur, wenn seine Zeile dadurch falsch wird.
- Erfüllt AC-1 bis AC-3, AC-7 und AC-9, von AC-8 die Rezepte; EC-1 bis EC-6 (EC-4 nur für
  die justfile).

### F-073b — Fehlenden Slot und fehlende mise.toml melden

- **`lock-check`:** Zeile `mise none` statt Abbruch. In `compare` entfällt die eigene
  Behandlung; Teil und Zustand des Funds bleiben.
- **`detect`:** die Zeile `slot`, und deklarierte Fragmente zählen ohne Slot als `missing`.
  `compare` lässt die `slot`-Zeile aus den Funden heraus.
- **MANIFEST § Detection:** die neue Zeile und die engere Bedeutung von `covered`.
- **Skills über /add-skill:** `update-conventions` fragt in A2 Schritt 2 nach der Reparatur
  und führt sie in Schritt 6 aus, mit den Fällen aus EC-8; `status` berichtet nur.
  `choose-stack` § Lock-Datei erklärt `mise none`.
- **Tests** in `lock.sh`, `detect.sh` und `compare.sh`; Gegenprobe.
- **Probelauf** im Scratchpad: Slot entfernt, repariert, danach sind die Fragmente da; ein
  Lauf ohne `mise.toml`.
- CHANGELOG 3.21.0 ergänzen.
- Erfüllt AC-4 bis AC-6, von AC-8 die `slot`-Zeile; EC-4 (Slot) und EC-7 bis EC-9.

**Erkennung:** entfällt — keine neuen Frameworks, Dependencies, Sprachen oder Toolchains.
**Neue Endpunkte, Config, Dependencies:** keine.

## Verlauf

### F-073a — fertig 2026-12-14

**Umgesetzt:**
- `template-sync.sh recipe-check` liest die justfile eines Projekts als Text und meldet je
  Pflicht-Rezept `present` oder `missing` und je Prüfung in `check` `called` oder `missing`.
  Was verlangt wird, gibt die justfile des Moduls vor. Aliase, importierte Dateien,
  Abhängigkeiten und Aufrufe über `just` zählen mit.
- `compare` führt die Zeilen im Bereich Vertrag; `deviation-analyst` kennt ihre Zustände.
- `update-conventions` prüft in A2 Schritt 5 jede justfile nach dem Übernehmen und bietet
  an, Fehlendes aus dem Render einzufügen. Ohne justfile gelten die eigenen Checks des
  Projekts (Schritt 11, auch für A3 und A4).
- Der Validator vergleicht die Liste der Pflicht-Rezepte im Skript mit dem MANIFEST und mit
  jeder justfile der Vorlage.

**Entscheidungen:**
- Ein Wort in Anführungszeichen zählt als Pfad, jeder andere String als Text. So verdeckt
  eine Meldung wie `echo "von Hand: just license-check"` keine Lücke. Dafür gilt ein Aufruf
  in `sh -c "…"` als `missing`; das fällt auf, weil der Skill in `check` nachsieht.
- Gibt es ein Rezept je System (`[unix]`, `[windows]`), zählen alle Varianten zusammen: Das
  Ergebnis hängt nicht vom Rechner ab.
- Ein Import mit einer Variablen im Pfad wird nicht verfolgt, sondern auf stderr genannt.
- Der Skill schlägt einen `alias` vor, wenn das Projekt dasselbe Rezept unter anderem Namen
  hat, statt es doppelt einzufügen.

**Abweichung vom Plan:** Umfang rund 770 neue Zeilen statt 400 bis 500 für beide Substeps,
davon gut 320 die neue Testdatei. Grund sind die Sonderfälle der justfile-Syntax und
Testdateien, die eine Zeile je Zeile zeigen. `HOW-TO-CODE-WITH-CLAUDE.md` blieb unverändert,
weil seine Zeile weiter stimmt.

**Funde:**
- Eigenes Review: Importe im Kreis liefen endlos, ein `import` auf einen Ordner brach ab,
  und ein Dateiname wie `license-check.log` zählte als Aufruf. Behoben, mit Tests.
- Unabhängiges Review, vier Befunde, alle am echten `just` bzw. am Code bestätigt und
  behoben: Importe mit `~/` und `x'…'`, Text in Strings als Aufruf, Rezepte je System,
  Test-justfiles in einer einzigen Zeile. Dabei fiel auf, dass ein `[unix]` über einer
  Einstellung am nächsten Rezept kleben blieb; ebenfalls behoben.
- Gegenprobe mit 46 eingebauten Fehlern im Skript und vier im Vertrag: alle entdeckt. Die
  Rezeptnamen aller gültigen Testdateien stimmen mit dem echten `just` überein.
- Der geänderte Skill-Text lief noch nicht in einer echten Sitzung, nur von Hand an
  Probeprojekten.

### F-073b — fertig 2026-12-14

**Umgesetzt:**
- `lock-check` gibt ohne `mise.toml` die Zeile `mise none` aus; `compare` braucht dafür
  keine eigene Behandlung mehr.
- `detect` beginnt ohne unversehrten Slot mit `slot <datei> <missing|broken>` und zählt die
  Fragmente des Moduls dann als `missing`. `compare` führt die Zeile nicht als Fund.
- `update-conventions` fragt in A2 Schritt 2 nach der Reparatur, vor jedem Fragment, und
  setzt das Markerpaar in Schritt 6. `choose-stack` erklärt `mise none`.
- MANIFEST § Detection beschreibt die Zeile und die engere Bedeutung von `covered`.

**Entscheidungen:**
- `broken` heißt: nur einer der beiden Marker ist da, oder sie stehen falsch herum. So weiß
  der Skill, dass ein Rest in der Datei steht, der vor der Reparatur wegmuss.
- `FRAGMENTS` in den Antworten bleibt bei fehlendem Slot unverändert: Der Abgleich leitet die
  Liste sonst aus dem Slot ab und hätte vorgeschlagen, sie zu leeren.

**Abweichung vom Plan:** `choose-stack` erklärt auch die `slot`-Zeile, weil es dieselbe
Ausgabe liest und die Regeln des Moduls ohne Slot nicht einbauen kann. Dazu kam die
Korrektur an `zones` (Funde).

**Funde:**
- Vorhandener Fehler, behoben: `zones` ersetzte beim Einsetzen des ersten Fragments alles,
  was im Slot stand, auch eigenen Text des Projekts, und kein Befehl zeigte das. Jetzt weicht
  nur noch der Platzhaltertext der Vorlage; Tests in `zones.sh`.
- Vorhandener Fehler, behoben: Ohne Slot galt auch ein abgelehntes Fragment als `covered`,
  wenn das Modul es deklariert.
- Unabhängiges Review, fünf Befunde, alle nachgestellt bzw. am Text bestätigt und behoben:
  keine Reparatur ohne Fragment-Zeile (`docs-only`), ein übrig gebliebener Marker und eine
  mehrdeutige Anweisung, die beide eigenen Text gekostet hätten, eine falsche Aussage bei
  `.mise.toml` und ein Widerspruch im MANIFEST.
- Gegenprobe: 21 eingebaute Fehler, alle entdeckt. Eine durch die Korrektur überflüssige
  Bedingung fiel dabei auf und ist entfernt.
- Der geänderte Skill-Text lief noch nicht in einer echten Sitzung, nur von Hand an
  Probeprojekten.
