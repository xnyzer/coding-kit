---
id: F-108
title: Fehler in compare-template, im Rust-Modul und im Testkopf beheben
type: fix
status: DONE
size: M
created: 2026-12-09
done: 2026-12-10
depends-on:
superseded-by:
---

# F-108 — Fehler in compare-template, im Rust-Modul und im Testkopf beheben

## Erfassung

**Problem:** Der Reviewer-Vergleich in F-106a hat acht Fehler im heutigen Kit gefunden,
am Code bestätigt. Sechs stecken in compare-template und seinem Agenten
deviation-analyst, die seit 3.13.0 ausgeliefert sind und bald an echten Projekten laufen
sollen; zwei davon betreffen fremde Anweisungen und private Dateien. Dazu kommen ein
falscher Satz im Rust-Modul, der in Projekte gelangt, und ein veralteter Testkopf.

**Ziel:**
- **Ist:**
  - Der Arbeitsordner von compare-template enthält in `soll/` die gerenderte
    `CLAUDE.md`. Liest deviation-analyst dort, kann Claude Code sie als Anweisung laden
    — den Effekt, den die Strukturregel für `template/core/` per `claudeMdExcludes`
    ausschließt.
  - Altlasten (`removed`, `renamed`, `old-format`), die Git ignoriert, behalten ihren
    Zustand; das Skript leert nur ihre Prüfsumme. Der Agent schützt nur Funde mit
    Zustand `ignored` und läse sie, obwohl sie Privates enthalten können.
  - deviation-analyst gibt je Eintrag der Kategorie Lücke im Template oder Fehler im Kit
    eine Zeile `proposal`, auch für unveränderte (`same`). Wer übergebene Abschnitte aus
    `proposals.md` löscht, wie es die README in `private/` des Templates sagt, bekommt
    sie bei jedem Vergleich neu eingetragen.
  - `since` zählt Funde ohne Eintrag bei jedem Vergleich als `new`, weil nur Einträge
    ihren Schlüssel im Bericht hinterlassen.
  - Fehlt dem Agenten eine Angabe, meldet er das „in einer Zeile vor dem Bericht“; der
    Skill schreibt alles vor `<!-- end of report -->` in den Bericht, die Zeile landet
    also darin.
  - Die Hunk-Zeile `hunk <n> <+a -d>` nutzt dieselbe Schreibweise wie die Spalte Umfang,
    zählt aber umgekehrt; viele Zustände (`bare`, `unconfirmed`, `stale` …) sind dem
    Agenten nicht erklärt.
  - Modul rust, MODULE.md § Limits und der CHANGELOG-Eintrag dazu: Auf Intel-Macs
    „fehle“ `just check` cargo-deny. Das Rezept ruft `cargo deny` ohne Bedingung auf;
    ohne das Werkzeug bricht `just check` dort ab.
  - Der Kopf von `tests/template-sync/compare.sh` nennt die Helfer `line_in` und
    `file_is`, die die Datei nicht nutzt; `registry` fehlt.
- **Soll:** Der Agent lädt keine Anweisungen aus dem Arbeitsordner und liest keine
  Datei, die Git ignoriert; übergebene Vorschläge kommen nicht wieder; Zählungen und
  Texte stimmen; MODULE.md beschreibt, was auf Intel-Macs geschieht; der Testkopf nennt
  die genutzten Helfer.
- **Reproduzieren:** Fälle und Belege im Verlauf F-106a (Funde). Für die
  `CLAUDE.md` in `soll/` steht der Beleg aus, dass Claude Code sie beim Lesen eines
  Agenten wirklich lädt.

**Lösungsskizze:**
- Zuerst die zwei mit Gewicht: die `CLAUDE.md` des Renders unwirksam machen — Ordner
  `render/`, jede Datei mit der Endung `.render` — und Altlasten, die Git ignoriert, als
  `ignored` melden wie andere Funde.
- `proposal` nur für Einträge, die der Agent im Lauf neu schreibt.
- `since`: Das Skript entscheidet, welcher Fund einen Eintrag bekommt (Stand `-`); die
  Hinweiszeile und die Erklärungen für den Agenten richtigstellen.
- MODULE.md des Moduls rust richtigstellen (Template-Inhalt, also `### Template` im
  CHANGELOG); den Testkopf nachziehen.
- Je Fehler ein Test, wo das Skript betroffen ist.

**Abhängigkeiten:** keine; der Vergleich (F-092) ist fertig. F-107 baut auf einem
verlässlichen Bericht auf.

**Noch zu analysieren:**
- Lädt Claude Code eine `CLAUDE.md` in einem Unterordner, den Git ignoriert, wenn ein
  Agent dort liest? Eine Probe vor dem Bau.
- Ist die Zählung von `since` ein Fehler oder nach R3 von F-092 so gewollt?
- Wird der Text des schon veröffentlichten CHANGELOG-Eintrags korrigiert, oder nur
  MODULE.md?

## Spezifikation

Grundlage, geprüft am 2026-12-10 am Code und in der Doku von Claude Code (Memory,
Subagents, Skills):
- Claude Code lädt `CLAUDE.md` und `CLAUDE.local.md` eines Unterordners, sobald Claude
  dort eine Datei liest — auch in einem Subagenten. Eine Ausnahme für Ordner, die Git
  ignoriert, nennt die Doku nicht; Skills in einem `.claude/skills/` darunter lädt sie
  ebenso. Der Fund aus F-106a gilt damit ohne eigene Probe.
- `compare_legacy` gibt einer Altlast, die Git ignoriert, nur `-` als Inhalt; der
  Zustand bleibt `removed`, `renamed` oder `old-format`. Eigene Dateien (`own`) sind ohne
  ignorierte schon.
- Nach R3 von F-092 bekommt jeder Fund einen Stand, der vorige Bericht trägt aber nur die
  Schlüssel der Einträge. Ein Fund ohne Eintrag ist deshalb bei jedem Vergleich `new` —
  wörtlich nach R3, aber nicht bedacht: Der Kopfblock zählt jedes Mal alle unveränderten
  Dateien als neu.
- `hunks` schreibt `hunk <n> <+a -d>` mit `+a` als Zeilen des Templates; die Spalte
  Umfang zählt `+a` als Zeilen des Projekts. update-conventions liest dieselbe Ausgabe.
- Das Rezept `check` des Moduls rust ruft `cargo deny` ohne Bedingung auf. `MODULE.md`
  wird nicht in Projekte kopiert; den falschen Satz lesen Projekte im CHANGELOG-Eintrag
  von 3.10.0.

### Abnahmekriterien

- [x] AC-1 — Gegeben ein Projekt, wenn `compare` rechnet, dann liegt der Render im
  Ordner `render/` statt `soll/`, jede Datei darin mit der Endung `.render`
  (`render/CLAUDE.md.render`, `render/.claude/settings.json.render`) und dem Inhalt des
  Renders; deviation-analyst liest das Template dort unter `render/<Ziel>.render`.
  Negativfall: Die Ausgabe enthält keine Datei namens `CLAUDE.md` oder `CLAUDE.local.md`
  und in `render/` keine Datei ohne die Endung. — belegt: Tests „render/ is the render …
  with .render“ und „no CLAUDE.md or CLAUDE.local.md in the output“; Probe F-108b,
  Lauf 2: Der Agent las `render/CODE_OF_CONDUCT.md.render`, keine Anweisungsdatei aus
  `render/` wurde geladen.
- [x] AC-2 — Gegeben eine Altlast (`removed`, `renamed`, `old-format`), die Git
  ignoriert, wenn `compare` rechnet, dann hat ihre Zeile den Zustand `ignored`, wie bei
  managed und seed; deviation-analyst liest die Projektfassung keines Funds mit Zustand
  `ignored`, in keinem Bereich. Negativfall: Dieselbe Altlast ohne Ignore-Regel behält
  ihren Zustand. — belegt: Tests zu `.claude/instructions.md` mit Ignore-Regel, ohne und
  hinter einem Symlink; Probe: Das Geheimwort der ignorierten Datei steht in keinem
  Sitzungsprotokoll.
- [x] AC-3 — Gegeben ein voriger Bericht mit einem Eintrag der Kategorie Lücke im
  Template oder Fehler im Kit, den deviation-analyst wörtlich übernimmt (`same`), dann
  gibt er dafür keine Zeile `proposal` — nur für Einträge, die er in diesem Lauf neu
  schreibt. Die Kontext-Recovery von compare-template folgt derselben Regel.
  Negativfall: Ein Vorschlag, den der Nutzer übergeben und aus `proposals.md` gelöscht
  hat, kommt beim nächsten Vergleich nicht wieder. — belegt: Probe, Lauf 2 nach dem
  Löschen aus `proposals.md`: keine Zeile `proposal`, kein neuer Eintrag;
  Kontext-Recovery gelesen.
- [x] AC-4 — Gegeben ein Vergleich, wenn ein Fund keinen Eintrag bekommt (Zustand ohne
  Abstand, managed Datei mit Hunks, Seed-Datei mit `differs` oder `ignored`, die Zeilen
  von Vertrag und Registry ohne Abstand), dann ist sein Stand `-`, mit `--previous`
  `gone`, wenn der vorige Bericht seinen Schlüssel hat; Funde mit Eintrag bekommen
  `same`, `changed` oder `new` wie bisher. Kopfblock und Ausgabe zählen `-` nicht;
  deviation-analyst erkennt Funde ohne Eintrag am Stand `-` statt an einer eigenen
  Liste. Negativfall: Ein zweiter Vergleich ohne Änderung am Projekt, gegen einen
  Bericht mit den Kommentarzeilen des ersten, zählt `new 0`. — belegt: Test „compare
  again: every entry is same, nothing new or gone“ und die Prüfungen zum Stand; Probe:
  `since: new 4`, dann `new 2, same 4`.
- [x] AC-5 — Gegeben deviation-analyst fehlt eine Angabe des Auftrags, dann steht der
  Hinweis als Zeile `note:` nach `<!-- end of report -->`, und compare-template nennt
  ihn in der Zusammenfassung. Negativfall: Der Bericht enthält ihn nicht. — belegt:
  Probe, Lauf 3c: `note:` hinter dem Ende-Marker, nicht im Bericht; die Zusammenfassung
  nannte die Hinweise (Lauf 1) bzw. keine (Lauf 2).
- [x] AC-6 — Gegeben deviation-analyst liest einen Fund, dann erklärt ihm sein Text jeden
  Zustand, den `compare` ausgeben kann, und dass `+a` in der Zeile `hunk <n> <+a -d>` die
  Zeilen des Templates zählt — umgekehrt wie die Spalte Umfang, die für den Eintrag gilt.
  Negativfall: Kein Zustand aus dem Kopfkommentar von `compare` fehlt im Agenten. —
  belegt: Abgleich per Skript gegen den Kopfkommentar von `compare`; die Hunk-Zeile in
  § Die Funde erklärt.
- [x] AC-7 — Gegeben ein Rust-Projekt auf einem Intel-Mac, dann sagt `MODULE.md`
  § Limits, dass `just check` dort an `cargo deny` abbricht, und wie man cargo-deny von
  Hand bekommt, so wie cargo-deny es selbst beschreibt. Der neue CHANGELOG-Eintrag stellt
  im Abschnitt `### Template` den Satz von 3.10.0 richtig; der Eintrag von 3.10.0 bleibt.
  Negativfall: Das Rezept `check` bleibt, wie es ist. — belegt: `MODULE.md` § Limits und
  CHANGELOG 3.14.1 `### Template` gelesen; Weg von Hand nach der Doku von cargo-deny,
  `--version '~X.Y'` nach der Doku von Cargo, mise bezieht cargo-deny nur über aqua
  (`mise registry`); `justfile` unverändert.
- [x] AC-8 — Gegeben `tests/template-sync/compare.sh`, dann nennt ihr Kopf genau die
  Helfer aus `sync.sh`, die die Datei nutzt. — belegt: Kopf nennt `ts`, `tgit`, `put`,
  `registry`, `tree_sum`; Abgleich mit den Aufrufen in der Datei.

### Randfälle

- EC-1 — Ein offener Eintrag (`same`), den ein neues Protokoll belegt und der dadurch
  Lücke im Template oder Fehler im Kit wird → neu geschrieben, mit Zeile `proposal`.
- EC-2 — Kontext-Recovery nach einer Verdichtung, die Zeilen `proposal` fehlen → aus dem
  Bericht nur Einträge der Kategorie Lücke im Template oder Fehler im Kit, deren Fund in
  `<work>/out/findings.tsv` den Stand `new` oder `changed` hat. Ein Eintrag nach EC-1
  geht dabei verloren; er steht im Bericht, nur ohne Vorschlag.
- EC-3 — Eine managed Datei mit `extends` oder `deviates`, zu der `hunks` keinen Hunk
  liefert → sie bekommt selbst den Eintrag, ihr Stand ist nicht `-`.
- EC-4 — Ein Fund hatte im vorigen Bericht einen Eintrag und bekommt jetzt keinen (eine
  Zone wieder `identical`, der Stempel `current`) → Stand `gone`, er steht unter „Seit
  dem vorigen Vergleich behoben“ (bisher `changed` ohne Eintrag).
- EC-5 — Eine Altlast mit Zustand `ignored` → Eintrag als Altlast, die Git ignoriert; ob
  das Template sie umbenannt oder entfernt hat, zeigt die Zeile nicht mehr, und die
  Beschreibung sagt das, statt zu raten.

### Nicht-Ziele

- Spalten von `findings.tsv`, Kategorien, Abschnitte und Ablauf des Berichts bleiben;
  ebenso die Ausgabe von `hunks`, die update-conventions mitnutzt — die Zählung wird
  erklärt, nicht umgedreht.
- Das Rezept `check` des Moduls rust bleibt: Ein Gate, das ohne Werkzeug still
  durchläuft, wäre nicht fail-closed.
- Keine Änderung an F-092; R3 bleibt dort stehen, die Abweichung steht hier als
  Entscheidung.

### Tests

- AC-1: Skript-Test in `tests/template-sync/compare.sh` — `render/` gleicht dem Render
  mit Endung, kein `CLAUDE.md` in der Ausgabe.
- AC-2: Skript-Test — `.claude/instructions.md` mit und ohne Ignore-Regel: `ignored`
  bzw. `old-format`.
- AC-4: Skript-Tests — Stand `-` ohne Eintrag, `new` mit; zweiter Vergleich gegen einen
  Bericht aus den Kommentarzeilen des ersten zählt `new 0`; ein Fund, der seinen Eintrag
  verliert, kommt als `gone`; EC-3 mit einer Datei ohne Hunks, falls sich das bauen
  lässt, sonst am Code begründet.
- AC-3, AC-5, AC-6, der Agenten-Teil von AC-1, AC-2 und AC-4: Probe mit
  `claude -p --plugin-dir plugins/coding-kit` — compare-template zweimal an einem kleinen
  Testprojekt im Scratchpad, mit einem Eintrag der Kategorie Lücke im Template, der beim
  zweiten Lauf `same` ist; dazu die Zustandsliste des Agenten gegen den Kopfkommentar
  von `compare` gelesen.
- AC-7: `MODULE.md` und CHANGELOG gelesen; der Weg von Hand gegen die Doku von cargo-deny
  geprüft; `just check` und die Versionsregel.
- AC-8: Abgleich der Helfer im Kopf mit ihren Aufrufen in der Datei.

### Einbettung

Berührt: `scripts/template-sync.sh` (`compare` und sein Kopfkommentar),
`tests/template-sync/compare.sh`, `agents/deviation-analyst.md`,
`skills/compare-template/SKILL.md` (über `/add-skill`),
`template/modules/rust/MODULE.md`, CHANGELOG und `plugin.json` (3.14.1, mit
`### Template` für das Modul rust). Das MANIFEST bleibt: kein Ziel kommt dazu oder fällt
weg, `MODULE.md` wird nicht kopiert. update-conventions und propose-to-template bleiben
— sie lesen weder den Render des Vergleichs noch den Stand. F-107 baut auf dem
verlässlicheren Bericht auf. Kein ADR, kein Widerspruch zu Zielen oder Nicht-Zielen.
Folge-Nummern: F-111 nennt den Render auch in update-conventions, choose-stack,
new-project, im Argument des Skripts und in den Tests `render` statt `soll`.

### Offene Fragen

Keine.

### Entscheidungen

- 2026-12-10 — Das Skript entscheidet, welcher Fund einen Eintrag bekommt (Stand `-`),
  statt die Zählung zu streichen oder als gewollt zu beschreiben: Die Regel steht dann
  an einer Stelle, ist per Test prüfbar, und die Liste im Agenten entfällt.
- 2026-12-10 — Jede Datei des Renders bekommt eine Endung, statt nur `CLAUDE.md` und
  `CLAUDE.local.md` umzubenennen: Eine Regel ohne Ausnahme deckt auch künftige
  Anweisungsdateien (Skills, Regeln) ab. Ordner `render/` und Endung `.render` (Nutzer),
  gebaut wie `template-base/<Ziel>.base` im Snapshot und benannt nach dem Befehl, der
  sie schreibt. Verworfen: `.template` (verwechselbar mit den Quelldateien des
  Templates), `.expected` (klingt, als sei jede Abweichung falsch), `.dist`, `.should`,
  `.soll`. Die Blöcke der Zonen (`zones/<art>/<name>.template`) bleiben: Ihre Namen
  lädt Claude Code nicht. Den Namen `soll` an den übrigen Stellen ändert F-111
  (Nutzer: eine Fehlerkorrektur und eine reine Umbenennung getrennt prüfen).
- 2026-12-10 — Keine Probe vor dem Bau (Nutzer): Die Doku belegt das Laden, und die
  Korrektur schadet nicht, falls Claude Code den ignorierten Ordner doch auslässt.
- 2026-12-10 — Der CHANGELOG-Eintrag von 3.10.0 bleibt, 3.14.1 stellt ihn richtig
  (Nutzer): Veröffentlichte Einträge werden nicht umgeschrieben.
- 2026-12-10 — Altlasten, die Git ignoriert, bekommen den Zustand `ignored` statt einer
  neuen Spalte: wie bei managed und seed, ohne das Format zu ändern; dafür entfällt die
  Unterscheidung umbenannt oder entfernt (EC-5).

## Plan

**Größe:** M — sieben Dateien, die meisten mit wenigen Sätzen, im Skript drei kleine
Änderungen mit Tests; die Fragen sind geklärt, aber Agent und Skill gehören zum Schutz
privater Dateien und fremder Anweisungen.

**Ansatz:** Das Skript trägt, was sich rechnen lässt — Ordner und Endung des Renders, den
Zustand ignorierter Altlasten und welcher Fund einen Eintrag bekommt —, belegt durch
Tests. Agent und Skill folgen im Text; die Liste „Keinen Eintrag“ im Agenten entfällt,
weil der Stand `-` sie trägt. Verworfen: die Liste im Agenten lassen und nur die
Zählung im Kopfblock berichtigen — dieselbe Regel stünde dann an zwei Stellen und könnte
auseinanderlaufen. Keine neuen Frameworks, Dependencies, Endpunkte oder Config.

### F-108a — Skript und Tests

Erfüllt AC-1, AC-2 und AC-4 im Skript und AC-8; Randfälle EC-3 und EC-4.
- `compare` rendert nach `render/` statt `soll/`. Nachdem `status`, `zones` und `hunks`
  den Render gelesen haben, bekommt jede Datei darin die Endung `.render`, bevor die
  Ausgabe nach OUT geht.
- `compare_legacy`: Zustand `ignored`, wenn Git die Altlast ignoriert.
- `compare_since`: Stand `-` für Funde ohne Eintrag, `gone`, wenn der vorige Bericht
  ihren Schlüssel hat; Kopfblock und Ausgabe zählen `-` nicht. Eine managed Datei
  bekommt `-` nur, wenn `hunks` für sie Hunks liefert (EC-3).
- Kopfkommentar von `compare` nachziehen; Testkopf (AC-8).
- Tests in `tests/template-sync/compare.sh` nach § Tests der Spezifikation.
- CHANGELOG: neue Version 3.14.1 „— unveröffentlicht“, `plugin.json` auf 3.14.1.

### F-108b — Agent und Skill

Erfüllt AC-1 bis AC-6 im Text; Randfälle EC-1, EC-2 und EC-5.
- Über `/add-skill`, deviation-analyst: der Render unter `render/<Ziel>.render`;
  `ignored` in jedem Bereich, die Altlast ohne Unterscheidung (EC-5); Stand `-` statt
  der Liste „Keinen Eintrag“, `gone` statt „`changed` ohne Eintrag“; `proposal` nur für
  Einträge, die er in diesem Lauf neu schreibt (EC-1); Zeilen `note:` nach dem
  Ende-Marker; die Zählung der Hunk-Zeile; jeder Zustand kurz erklärt.
- compare-template: Antwortformat mit `note:`; die Zusammenfassung nennt die Hinweise
  und zählt die Funde mit Eintrag am Stand; Kontext-Recovery nach EC-2.
- Probe: compare-template zweimal in eigenen Sitzungen mit
  `claude -p --plugin-dir plugins/coding-kit` an einem kleinen Testprojekt im
  Scratchpad — aus dem Template gerendert, mit einer Abweichung, die ein Protokoll als
  Lücke im Template belegt, und einem Hinweis, der fehlt. Der zweite Lauf bekommt den
  ersten Bericht als vorigen Vergleich. Geschätzt 2–4 USD (bei F-092 kosteten drei
  Sitzungen rund 3,30 USD); zeichnet sich mehr ab, anhalten und fragen.
- CHANGELOG-Eintrag 3.14.1 ergänzen.

### F-108c — Modul rust

Erfüllt AC-7.
- `MODULE.md` § Limits: `just check` bricht auf Intel-Macs an `cargo deny` ab; der Weg
  von Hand so, wie die Doku von cargo-deny ihn nennt, beim Bau geprüft.
- CHANGELOG 3.14.1 unter `### Template`: stellt den Satz aus 3.10.0 richtig; der Eintrag
  von 3.10.0 bleibt.
- Veröffentlicht wird 3.14.1 erst nach F-108c, nach Freigabe.

## Verlauf

### F-108a — fertig 2026-12-10

**Umgesetzt:**
- `compare` rendert nach `render/`; nachdem `status`, `zones` und `hunks` gelesen haben,
  bekommt jede Datei dort die Endung `.render`, bevor die Ausgabe nach OUT geht.
- Altlasten laufen über den neuen Helfer `legacy_line`: Ignoriert Git die Datei, ist ihr
  Zustand `ignored`, und nichts von ihr geht in die Prüfsumme; kann Git das nicht
  beurteilen, bricht der Vergleich ab wie in `ignored_targets`.
- `compare_since` entscheidet je Fund, ob er einen eigenen Eintrag bekommt; ohne Eintrag
  ist der Stand `-`, mit Schlüssel im vorigen Bericht `gone`. Kopfblock und Ausgabe
  zählen `-` nicht.
- Tests in `tests/template-sync/compare.sh`: `render/` mit Endung und ohne `CLAUDE.md`;
  `.claude/instructions.md` mit Ignore-Regel, ohne und hinter einem Symlink; der Stand
  je Art von Fund; ein zweiter Vergleich gegen den eigenen Bericht (nur `same` und `-`);
  `gone` für verlorene Einträge. Testkopf nachgezogen. Version 3.14.1.

**Entscheidungen:**
- Die Liste der Funde ohne Eintrag kommt wörtlich aus deviation-analyst, auch wo sie eng
  ist (`host` nur mit `host` und `host:remote`): F-108 ändert, wo das entschieden wird,
  nicht was.
- AC-1, AC-2 und AC-4 bleiben bis F-108b offen: Ihr Teil im Skript ist mit den Tests
  belegt, der des Agenten nicht.

**Abweichung vom Plan:** EC-3 ohne Test, am Code begründet: `status` und `hunks`
vergleichen dieselben normalisierten Fassungen; ohne Hunk bliebe nur eine Binärdatei,
und die übersteht schon den Render nicht — er schneidet am ersten Null-Byte ab.
`compare_since` prüft trotzdem die tatsächlichen Hunks.

**Funde:**
- Unabhängiges Review, zwei Befunde, beide am Code bestätigt und behoben:
  1. Ein Fehler von `git check-ignore` (etwa hinter einem Symlink) galt als „nicht
     ignoriert“ — schon vor F-108 so. Jetzt bricht der Vergleich ab, mit Test. Die
     übrigen Aufrufe im Skript schließen sicher: Ein Fehler führt dort zu `not-ignored`.
  2. Kein Test prüfte mehr `old-format` ohne Ignore-Regel: ergänzt.
- Der Render liest Dateien nur als Text; das Template hat keine Binärdateien, heute
  also kein Fehler. Keine Aufgabe angelegt.

### F-108b — fertig 2026-12-10

**Umgesetzt:**
- deviation-analyst: das Template unter `render/<Ziel>.render`; eine Liste aller Zustände
  und die umgekehrte Zählung der Hunk-Zeile; Funde ohne Eintrag am Stand `-`, behobene an
  `gone`; keine Datei lesen, deren Fund `ignored` ist, auch nicht über Zone, Fragment
  oder Registry-Zeile; `proposal` nur für Einträge, die er im Lauf neu schreibt; `note`
  hinter dem Bericht, nachdem er geprüft hat, ob alle sieben Angaben da sind.
- compare-template: Antwortformat mit `note`; die Zusammenfassung zählt die Einträge aus
  dem Bericht und nennt Stand und Hinweise; Kontext-Recovery nach EC-2, mit Hinweis,
  wenn die Zeilen `note` verloren sind. README und CHANGELOG nachgezogen.
- Probe mit `claude -p --plugin-dir` an einem Testprojekt aus dem Template — eine
  Abweichung, die ein Protokoll als Lücke belegt, eine ignorierte Altlast mit Geheimwort:
  zwei Läufe über compare-template (erster Vergleich; nach dem Löschen des Vorschlags und
  einer managed Datei), drei Läufe des Agenten direkt; zusammen 2,17 USD.

**Entscheidungen:** Fehlt die Antwortsprache, erschließt der Agent sie aus den globalen
Regeln und meldet nichts; das bleibt sein Urteil.

**Abweichung vom Plan:** Für AC-5 drei kurze Läufe des Agenten direkt statt nur zwei
Sitzungen: Im Skill bekommt er immer alle Angaben, eine fehlende lässt sich nur so
erzeugen.

**Funde:**
- Die Probe zeigte zwei Schwächen des neuen Texts, beide behoben: `note` auch für
  „keiner“ (jetzt ausgenommen) und keine Prüfung, ob alle Angaben da sind.
- Unabhängiges Review, vier Befunde, alle am Text bestätigt und behoben:
  1. „Alle anderen Funde bekommen einen Eintrag“ schloss `gone` nicht aus.
  2. Über eine Registry-Zeile zu einer ignorierten Datei hätte der Agent sie lesen
     dürfen; ebenso über Zone oder Fragment — jetzt ausgeschlossen.
  3. `.claude/instructions.md` mit `ignored` ist eindeutig das alte Format; „offen, ob
     entfernt oder umbenannt“ war dort falsch (so auch in Lauf 1). EC-5 gilt nur für
     die übrigen Altlasten.
  4. Nach einer Verdichtung gingen die Zeilen `note` still verloren; die
     Zusammenfassung sagt das jetzt.
- EC-1 und EC-2 stehen nur im Text; die Probe hat sie nicht durchgespielt.

### F-108c — fertig 2026-12-10

**Umgesetzt:**
- `template/modules/rust/MODULE.md` § Limits: Auf Intel-Macs brechen `just check` und
  `just audit` an `cargo deny` ab, solange cargo-deny fehlt; der Weg von Hand ist
  `cargo install --locked cargo-deny --version '~X.Y'` mit der Minor-Version aus
  `mise.toml`.
- CHANGELOG 3.14.1 `### Template` stellt den Hinweis von 3.10.0 richtig; der Eintrag
  von 3.10.0 bleibt.

**Entscheidungen:** Der Weg von Hand nennt die Minor-Version aus `mise.toml` als
Anforderung (`~X.Y`) statt einer festen Version: Er passt so zu jedem Stand der Datei,
ohne Versionsnummer im Text. `'~X.Y'` steht in Anführungszeichen, weil zsh `~` sonst als
Home-Verzeichnis liest.

**Abweichung vom Plan:** keine.

**Funde:** Unabhängiges Review: keine Befunde.
