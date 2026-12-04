---
id: F-091
title: Migrationsprotokoll und Kit-Vorschläge nach jedem Abgleich schreiben
type: feature
status: DONE
size: M
created: 2026-11-22
done: 2026-12-04
depends-on:
superseded-by:
---

# F-091 — Migrationsprotokoll und Kit-Vorschläge nach jedem Abgleich schreiben

## Erfassung

**Problem:** Nach einem Lauf von update-conventions bleibt nur der Commit. Was übernommen,
was behalten und was zurückgestellt wurde und warum, steht verstreut im Gesprächsverlauf
und geht mit der Session verloren. Vorschläge fürs Kit, die ein Lauf findet, stehen nur
im Chat. Bisher hat der Nutzer beides je Migration von Hand angefordert, mit wechselndem
Namen, Ort und Aufbau.

**Ziel:** Als Nutzer möchte ich für jeden Abgleich ein eigenes Protokoll und eine
fortgeführte Liste der Kit-Vorschläge mit festem Namensschema in `private/` haben, damit
ich jede Entscheidung samt Grund je Lauf nachlesen und die Vorschläge dem Kit übergeben
kann.

**Lösungsskizze:**
- Wann: am Ende jedes Laufs, der ein Projekt anfasst (Abgleich, Migration,
  Dokumentmodell, Host-Wechsel, `revise`), auch ohne Änderungen, und bei einem
  abgebrochenen Lauf mit dem Stand bis dahin. `status` schreibt nichts, `global` allein
  hat kein Projekt. Bei `alle` bekommt jedes Projekt seine Dateien.
- Wo, im Ordner `private/template-migration/` mit festem Namensschema:
  - `log-JJJJ-MM-TT-<von>-to-<nach>.md` — ein Protokoll je Lauf, nie überschrieben.
    `<von>` ist der Stempel vor dem Lauf (`none` ohne Stempel), `<nach>` die
    Kit-Version des Laufs. Ein zweiter Lauf mit gleichem Namen bekommt `-2`.
  - `proposals.md` — Kit-Vorschläge, fortgeführt.
  - Den Vergleich mit dem Template legt F-092 in denselben Ordner.
- Vor dem Schreiben prüft `git check-ignore`, dass der Ordner ignoriert ist; sonst nicht
  schreiben und melden. Keine Werte von Secrets, nur Pfade und Namen.
- Jede Datei beginnt mit einem Kopfblock aus `feld: wert`-Zeilen:
  - Protokoll: Datum, Version vorher und nachher (Stempel), Plugin-Version des Laufs,
    Art des Laufs, vollständig oder abgebrochen, Modul, Fragmente, Host, Sichtbarkeit,
    Commit vor dem Lauf, Ergebnis von `just check`, Dateiname des vorigen Protokolls.
  - Vorschläge: Datum der letzten Änderung, Version vorher und nachher des Laufs, der sie
    zuletzt geändert hat, Zahl der Vorschläge.
- **Protokoll:** was der Lauf je Ziel, Zone und Fragment getan hat (Template übernommen,
  Projekt behalten, zusammengeführt, Hunk zurückgestellt, neu, entfernt, übersprungen),
  jede Entscheidung mit Begründung und wer entschieden hat (Nutzer, Default, Skript).
  Getrennt davon, wo das Template für das Projekt konkretisiert wurde
  (`template:adapt`, Platzhalter, optionale Blöcke) und wo ein Override oder eine
  Registry-Zeile entstand. Dazu „nicht diesmal“-Antworten, die Meldungen der Skripte und
  Prüfungen, abgebrochene Schritte und offene Fragen. Nur Protokoll: keine Empfehlungen,
  keine Änderung am Projekt außer den Dateien.
- Der Skill notiert Entscheidungen und Funde fortlaufend während des Laufs, damit sie eine
  Verdichtung des Kontexts in langen Läufen überstehen.
- **Kit-Vorschläge:** Quellen sind Abweichungen, die eine Lücke im Template oder einen
  Fehler im Kit zeigen, und Funde des Laufs, etwa eine Anweisung des Skills, die nicht
  passte, oder ein Skript, das sich falsch verhielt. Je Vorschlag ein Abschnitt mit
  Titel, Kategorie, Fundort, Datum und Kit-Version und einem Text im Format von
  propose-to-template: verallgemeinert, ohne Projektnamen und Personendaten, in der
  Sprache des Kits. Ein Lauf fügt neue Vorschläge an und trägt keinen doppelt ein. Der
  Nutzer übergibt die Datei und entfernt danach die übergebenen Abschnitte. Einen
  Vorschlag, den das Template inzwischen selbst enthält, entfernt der Lauf und nennt ihn
  im Protokoll. Eingetragen werden sie von propose-to-template im Dateimodus, mit der
  neuen Art „Fehler im Kit“.
- Sprache des Protokolls: die Antwortsprache des Nutzers.
- Den vollständigen Vergleich mit dem Template und die Frage danach am Ende des Laufs
  bringt F-092.
- Verworfen:
  - Ein einziges Protokoll, das jeder Lauf ersetzt. Die Läufe sollen einzeln nachlesbar
    bleiben; den Gesamtstand zeigt der Vergleich aus F-092.
  - Die Vorschläge im Protokoll. Das Protokoll bleibt frei von Empfehlungen, und die
    Vorschläge überdauern mehrere Läufe.
  - Die Dateien unter `docs/` versionieren. Sie können private Inhalte nennen und sind
    Arbeitslisten für den Nutzer, keine lebende Doku.

**Abhängigkeiten:** keine. Nimmt die Ergebnisse aus F-068 (Nachweis), F-070
(zurückgestellte Hunks) und F-075 (Zonen) auf, sobald es sie gibt.

**Geklärt:** Die Ablage nur in `private/` reicht (Spezifikation, Entscheidungen).

## Spezifikation

Grundlage ist der Code-Stand vom 2026-12-03 (3.12.0):
- update-conventions schreibt kein Protokoll. Was ein Lauf entschieden hat, steht nur im
  Gespräch. Versioniert bleiben die Registry-Zeilen mit Grund, die Einträge
  zurückgestellter Hunks (`.claude/template-base/<Ziel>.deferred`, Datum und Grund) und
  der Commit.
- Funde fürs Kit gibt propose-to-template nur als Text im Chat aus. update-conventions
  startet ihn in A2 Schritt 2 (Tool ohne Vorlage), Schritt 5 (Projektfassung besser als
  das Template), Schritt 6 (projektlokales Fragment) und in Teil G (globale Regeln).
  propose-to-template kennt vier Arten — Tool, Fragment, managed Datei, globale Regel —,
  Fehler im Kit selbst nicht.
- Die `.gitignore` der Vorlage ignoriert `private/*` außer `private/README.md`.
  `template-sync.sh blocklist` schreibt schon nach `private/` und prüft vorher mit
  `git check-ignore`; ohne Arbeitsbaum oder Regel schreibt es nichts.
- Je Projekt beginnt der schreibende Teil des Laufs mit der Sitzungsmarke (`mark-sync`,
  vor dem ersten Schreiben) und endet nach der Commit-Frage oder beim Abbruch
  (`clear-sync`).
- `merge` meldet eine Datei als `unignored`, die Git heute ignoriert und mit dem Ergebnis
  der `.gitignore` nicht mehr (A2 Schritt 5).

### Regeln

**R1 — Wann.** Jeder Lauf von update-conventions, der in ein Projekt schreibt, führt ein
Protokoll: Abgleich (A2), Migration (A3), Dokumentmodell (A4, auch mit dem Argument
`features`), Host-Wechsel (A6) und `revise`. Auch ein Lauf ohne Änderungen, und ein
abgebrochener mit dem Stand bis dahin. Kein Protokoll: `status` (schreibt nichts) und
`global` allein (kein Projekt). Bei `alle` bekommt jedes Projekt seine eigenen Dateien.

**R2 — Datei und Kopfblock.** Das Protokoll heißt
`private/template-migration/log-JJJJ-MM-TT-<von>-to-<nach>.md`: `<von>` ist der Stempel
vor dem Lauf (`none` ohne Stempel), `<nach>` die Kit-Version des Laufs. Gibt es den Namen
schon, kommt `-2`, `-3` … dazu; ein Protokoll wird nie überschrieben. Vor dem Anlegen
prüft das Skript mit `git check-ignore`, dass Git die Datei ignoriert; sonst schreibt es
nichts. Der Kopfblock besteht aus `feld: wert`-Zeilen in fester Reihenfolge, Feldnamen
englisch:
- beim Start: `started` (Datum und Uhrzeit), `stamp-before`, `kit-version`, `kind`
  (`sync`, `migration`, `features`, `host`, `revise`, kommagetrennt), `commit-before`
  (kurzer Hash, `none` ohne Commit), `previous-log` (Name des Protokolls mit der
  spätesten Startzeit im Ordner, `-` ohne), `state: running`;
- am Ende: `stamp-after`, `state` (`complete` oder `aborted`), `check` (`green`, `red`
  oder `not-run`) und aus den Antworten, wie sie dann stehen, `module`, `fragments`,
  `host`, `visibility` (`-`, wo ein Wert fehlt). Bis dahin stehen diese Felder mit `-`
  da.

**R3 — Inhalt des Protokolls.** In der Antwortsprache des Nutzers, chronologisch: je
Schritt des Laufs ein Abschnitt, angehängt, sobald der Lauf ihn erreicht (etwa „A2.5
Dateien“). Claude schreibt jede Entscheidung gleich nach ihr hinein, nicht gesammelt am
Ende — so übersteht sie eine Verdichtung des Kontexts und einen Abbruch. Ein Eintrag
nennt Ort (Ziel, Zone oder Fragment), Klasse bzw. Zustand, Aktion (übernommen, Projekt
behalten, zusammengeführt, umgezogen, Hunks zurückgestellt, angelegt, entfernt, diesmal
nicht, dauerhaft abgelehnt, übersprungen), wer entschieden hat (Nutzer, Default, Skript)
und den Grund. Dazu kommen die Tabellen von `merge` und `zones` ohne die
`identical`-Zeilen, wörtlich, die Warnungen und Verweigerungen der Skripte, die
Ergebnisse der Prüfungen (`result-check`, `lock-check`, `just check`), abgebrochene
Schritte und offene Fragen. Am Ende steht eine Übersicht aus den Einträgen:
Konkretisierungen (`template:adapt`, Platzhalter, optionale Blöcke), neue, geänderte und
ausgetragene Registry- und Override-Zeilen, „diesmal nicht“, offene Fragen und
abgebrochene Schritte. Nur Protokoll: keine Empfehlungen, keine Diffs oder
Dateiinhalte, keine Werte von Secrets — Pfade, Namen, Klassen, Zählungen und Gründe.

**R4 — Kit-Vorschläge.** `private/template-migration/proposals.md` wird fortgeführt.
propose-to-template bekommt die Art **Fehler im Kit** — eine Anweisung eines Skills, die
nicht passte, oder ein Skript, das sich falsch verhielt — und einen **Dateimodus**: Nennt
der Aufrufer die Datei, ist das Format Issue ohne Frage, und der Vorschlag kommt als
Abschnitt in die Datei statt in den Chat. Ein Abschnitt hat den Issue-Titel als
Überschrift, darunter die Zeilen `category`, `source` (Skill und Schritt bzw. Datei),
`date` und `kit-version`, dann den Issue-Body in einem `~~~~`-Block, generalisiert wie
heute. Vor dem Anhängen liest der Skill die Datei: Ein Fund, der schon dasteht (dieselbe
Art, derselbe Gegenstand), kommt nicht noch einmal. Den Kopfblock — `updated` und `run`
(`<von>-to-<nach>`) des Laufs, der die Datei zuletzt geprüft hat, und `count` (die Zahl
der Abschnitte) — setzt das Skript am Ende jedes Laufs (`log-end --proposals`). Der
Nutzer übergibt die Datei und löscht danach die übergebenen Abschnitte. Zu Beginn jedes
Laufs prüft der Skill jeden Vorschlag gegen die CHANGELOG-Einträge über seiner
`kit-version`: Enthält das Kit ihn inzwischen, entfernt er den Abschnitt und nennt ihn im
Protokoll.

**R5 — Kontext-Recovery.** Nach einer Verdichtung des Kontexts liest der Skill das
offene Protokoll dieses Laufs (Pfad aus `log-start`) und übernimmt daraus, was schon
entschieden ist; er macht beim ersten Punkt weiter, den es nicht nennt.

### Abnahmekriterien

- [x] AC-1 — Gegeben ein Projekt, in dem Git `private/template-migration/` ignoriert,
  wenn `log-start` läuft, dann legt es das Protokoll nach R2 mit dem Kopfblock des Starts
  an und meldet Pfad und vorheriges Protokoll samt dessen `state`; ein zweiter Start mit
  demselben Namen ergibt `-2`. Negativ: Ignoriert Git die Datei nicht oder ist das
  Projekt kein Git-Arbeitsbaum → `not-ignored`, nichts geschrieben; Dateien im Ordner
  ohne Kopfblock zählen nicht als vorige Protokolle. — belegt: die Fälle „log-start: …“
  in `tests/template-sync/log.sh`, Gruppe `log` grün unter dash und bash, mit System-awk
  und mawk; `just check` grün.
- [x] AC-2 — Gegeben ein Protokoll mit `state: running`, wenn `log-end` mit Zustand und
  Prüfergebnis läuft, dann setzt es die Felder des Endes nach R2 — die Antworten auch aus
  `--answers` — und lässt alles unter dem Kopfblock Byte für Byte stehen. Mit
  `--proposals` setzt es den Kopfblock der `proposals.md` nach R4 und stellt ihn voran,
  wo er fehlt. Negativ: ein unbekannter Zustand oder Prüfwert, ein Protokoll außerhalb
  von `private/template-migration/` oder ohne Kopfblock → verweigert, nichts geschrieben.
  — belegt: die Fälle „log-end: …“ in `tests/template-sync/log.sh` (Endfelder,
  `--answers`, Text Byte für Byte, `--proposals` mit und ohne Kopfblock, alle
  Verweigerungen ohne Schreiben, auch ein Pfad durch einen Ordner `log-a`); `just check`
  grün.
- [x] AC-3 — Gegeben ein Lauf nach R1, dann öffnet update-conventions das Protokoll vor
  dem ersten Schreiben ins Projekt, schreibt nach R3 und schließt es nach der
  Commit-Frage bzw. beim Abbruch (`aborted`) mit der Übersicht; nach einer Verdichtung
  arbeitet es nach R5 weiter. Negativ: `status` und `global` allein legen keine Datei an;
  bei `not-ignored` läuft der Lauf ohne Protokoll weiter und sagt das in einem Satz.
  — belegt: Review des Skill-Textes (Abschnitt „Protokoll des Laufs“, Verweise in A1, A2
  Schritte 10 und 11, A4 Schritt 8, A6 Schritt 4, Kontext-Recovery) samt unabhängigem
  Review; `just check-all` grün. Den Lauf selbst probt AC-5 (F-091c).
- [x] AC-4 — Gegeben ein Fund in update-conventions (Tool ohne Vorlage, projektlokales
  Fragment, Projektfassung besser als das Template, Fehler im Kit), dann trägt
  propose-to-template ihn im Dateimodus nach R4 in die `proposals.md` ein, und das
  Protokoll nennt ihn. Negativ: Ein Fund, der schon dasteht, kommt nicht doppelt; ein
  Vorschlag, den das Kit inzwischen enthält, wird entfernt und im Protokoll genannt; ohne
  Dateimodus — aus step-done, prep-step, choose-stack, Teil G oder bei `not-ignored` —
  bleibt die Ausgabe im Chat. — belegt: Skill-Text (propose-to-template § 0, § 4 und
  § 4a; update-conventions „Protokoll des Laufs“ Punkte 1, 3 und 4 und die
  Aufrufstellen in A2) samt unabhängigem Review; Probe: der Fund kam als Abschnitt in
  `proposals.md` und im zweiten Lauf nicht noch einmal; `just check` grün.
- [x] AC-5 — Gegeben ein Testprojekt im Scratchpad mit einer Template-Änderung und einem
  Tool ohne Vorlage, wenn ein Abgleich nach dem Skill-Text läuft, dann gibt es ein
  Protokoll mit vollständigem Kopfblock und allen Entscheidungen des Laufs und eine
  `proposals.md` mit einem Abschnitt; `git status` im Projekt zeigt keine der beiden
  Dateien. — belegt: Probe im Scratchpad (Verlauf F-091c): Kopfblock vollständig, alle
  Entscheidungen des Laufs im Protokoll, `proposals.md` mit einem Abschnitt, `git status`
  im Projekt leer.

### Randfälle

- EC-1 — Die Sitzung endet ohne `log-end` → das Protokoll bleibt `state: running`; der
  nächste `log-start` nennt es als voriges mit diesem Zustand, und der Skill sagt, dass
  der Lauf unterbrochen wurde. Die alte Datei bleibt unverändert.
- EC-2 — Migration ohne Stempel und ohne Antworten → `stamp-before none`, Name
  `…-none-to-<nach>.md`; die Antwortwerte setzt `log-end`, mit `--answers <tmp>/…`,
  solange `.claude/` nicht freigegeben ist.
- EC-3 — `alle` → je Projekt ein Protokoll und eine `proposals.md`; ein Fund, der in
  mehreren Projekten auftritt, steht in der Datei jedes dieser Projekte.
- EC-4 — Der Lauf übernimmt eine `.gitignore`, die `private/` nicht mehr ignoriert
  (Abweichung des Projekts) → `merge` meldet Protokoll und `proposals.md` als
  `unignored` wie jede andere Datei (A2 Schritt 5).
- EC-5 — Eine `proposals.md` ohne Kopfblock, etwa von Hand angelegt → `log-end
  --proposals` stellt ihn voran; ihr Inhalt bleibt, wie er ist.

### Nicht-Ziele

- Kein Protokoll in anderen Skills (choose-stack im Bestandsprojekt, new-project).
  Vorschläge aus step-done, prep-step, choose-stack und Teil G bleiben im Chat — Teil G
  gehört zu keinem Projekt.
- Kein Vergleich mit dem Template und keine Frage danach → F-092; ebenso das Übernehmen
  von Gründen aus früher von Hand angelegten Protokollen.
- Kein Übergeben der Vorschläge (kein Issue, nichts wird gesendet) und keine
  Kurzfassung im Commit.

### Tests

- AC-1, AC-2: Fälle in einer neuen Testdatei `tests/template-sync/log.sh` (Gruppe `log`),
  unter dash und bash, mit System-awk und mawk; je Fall vor dem Bau rot, das Rot steht im
  Verlauf.
- AC-3, AC-4: Review der Skill-Texte über `/add-skill`; `just check-all` (Validator:
  Pfade, Frontmatter, Länge der Beschreibung).
- AC-5: manuell — die Befehlsfolge aus dem Skill-Text an einem Testprojekt im
  Scratchpad; Ausgaben im Verlauf.

### Einbettung

- `template-sync.sh`: neue Befehle `log-start` und `log-end` (mit `--answers` und
  `--proposals`); Kopf und `usage`.
- update-conventions: neuer Abschnitt „Protokoll“ neben der Sitzungsmarke; A1 (Art des
  Laufs je Projekt), Kontext-Recovery, Abschluss in A2 Schritt 11, A4 Schritt 8
  (`features`), A6 Schritt 4 (Abbruch) und `revise` (endet nach Schritt 10); die Aufrufe
  von propose-to-template in A2 Schritte 2, 5 und 6 im Dateimodus; die Beschreibung um
  einen Halbsatz (Grenze 1536 Zeichen).
- propose-to-template: Art „Fehler im Kit“, Dateimodus, Beschreibung.
- go-public startet update-conventions mit einer Prämisse und bekommt das Protokoll
  dadurch mit; sein Text ändert sich nicht.
- Template: `core/private/README.md` nennt `template-migration/` → CHANGELOG mit
  `### Template`; jedes Projekt bekommt den Absatz im nächsten Abgleich. MANIFEST
  unverändert (kein neues Ziel).
- Kit-README: die Zeilen zu update-conventions und propose-to-template.
- F-092 liest die Protokolle und schreibt in die `proposals.md`; F-082 (Bedienung von
  update-conventions) arbeitet am selben Skill, ohne Widerspruch.
- Version 3.13.0, CHANGELOG-Abschnitt „— unveröffentlicht“.
- Stützt das Ziel „Bestandsprojekte aktuell halten, ohne ihre eigenen Anpassungen zu
  verlieren“. Die Vorschläge bleiben generalisiert, kein Widerspruch zum Nicht-Ziel
  „keine Inhalte konkreter Projekte“. Kein ADR.

### Offene Fragen

- keine

### Entscheidungen

- 2026-12-03 — Größe M. Entscheidung des Nutzers nach Empfehlung.
- 2026-12-03 — Name, Ignore-Prüfung und Kopfblock legt das Skript fest (`log-start`,
  `log-end`), die Einträge schreibt Claude. Entscheidung des Nutzers nach Empfehlung.
  Verworfen: alles im Skill-Text — Name, Kopfblock und Prüfung hingen an Claudes
  Sorgfalt.
- 2026-12-03 — Protokoll chronologisch je Schritt, mit Übersicht am Ende. Entscheidung
  des Nutzers nach Empfehlung. Verworfen: nach Art gruppiert — das Einsortieren mitten in
  der Datei ist fehleranfälliger als Anhängen.
- 2026-12-03 — Vorschläge über propose-to-template mit der Art „Fehler im Kit“ und
  Dateimodus. Entscheidung des Nutzers nach Empfehlung. Verworfen: update-conventions
  schreibt selbst — zwei Formate und doppelte Regeln zum Entfernen privater Angaben.
- 2026-12-03 — Ablage nur in `private/`. Entscheidung des Nutzers nach Empfehlung. Grund:
  Was dauerhaft gilt, ist versioniert (Registry, zurückgestellte Hunks, Commit); den
  Gesamtstand rechnet F-092 neu aus. Verworfen: eine Kurzfassung im Commit-Text.
- 2026-12-03 — `<nach>` ist die Kit-Version des Laufs, weil `revise` und `features` den
  Stempel nicht ändern. Das vorige Protokoll bestimmt die Startzeit im Kopfblock, weil
  sich die Namen nicht sortieren lassen (3.9 nach 3.10, `-2`).
- 2026-12-03 — Verworfen: das Protokoll erst am Ende aus dem Gespräch schreiben — eine
  Verdichtung verliert Einzelheiten, ein Abbruch hinterließe nichts.

## Plan

**Größe:** M — etwa 8–10 Dateien (Skript mit Tests, update-conventions,
propose-to-template, README der Vorlage, Kit-README, CHANGELOG); die offenen Punkte hat
das Interview geklärt; Projektinhalte können nicht verloren gehen.

**Ansatz:**
- `log-start PROJECT KIND` prüft die Art, liest den Stempel
  (`.claude/template-version`, sonst `none`) und die Kit-Version aus der `plugin.json`
  neben dem Skript (wie der Klonhinweis von `base-from-history`), fragt `git
  check-ignore` nach dem neuen Namen und schreibt die Datei über eine Temp-Datei im
  selben Ordner (Vorbild `blocklist`). Das vorige Protokoll findet ein awk-Lauf über die
  Kopfblöcke der `log-*.md` (spätestes `started`). Ausgabe: `log <pfad>`,
  `previous <name|-> <state|->` oder `not-ignored`.
- Der Kopfblock steht zwischen `---`-Zeilen wie bei den Feature-Dateien, damit
  Markdown-Vorschauen ihn als Kopf zeigen.
- `log-end` ersetzt nur die Zeilen des Kopfblocks und hängt den Rest der Datei
  unverändert an (`tail`, Byte für Byte). Die Antworten liest es mit `load_answers`,
  `--answers` wie bei `detect`. `--proposals` zählt die `## `-Überschriften der
  `proposals.md` außerhalb von Codeblöcken und setzt deren Kopfblock auf dieselbe Weise.
- Skill-Änderungen über `/add-skill`. In update-conventions steht der Ablauf an einer
  Stelle, einem Abschnitt „Protokoll“ neben der Sitzungsmarke; die Schritte verweisen nur
  dorthin.
- propose-to-template bekommt den Dateimodus als eigenen Abschnitt; die Generalisierung
  (Schritt 2) gilt unverändert, auch für die Art „Fehler im Kit“.
- Tests in `tests/template-sync/log.sh`, neue Gruppe `log` in `ALL_GROUPS` von
  `tests/template-sync/run.sh`; unter dash und bash, mit System-awk und mawk; je Fall vor
  dem Bau rot, das Rot steht im Verlauf.
- Version 3.13.0, CHANGELOG-Abschnitt „— unveröffentlicht“, der je Teilschritt wächst;
  die Template-Änderung unter `### Template`.
- Verworfen: die Anweisungen zum Protokoll in jeden Schritt von update-conventions
  schreiben — der Skill hat schon über 1000 Zeilen, ein Abschnitt mit Verweisen bleibt
  lesbar. Weitere verworfene Wege stehen in den Entscheidungen der Spezifikation.
- Erkennung (Frameworks, Sprachen, Werkzeuge): nichts Neues. Neu sind die Befehle
  `log-start` und `log-end`; keine Endpunkte, keine Config, keine Abhängigkeiten.

### F-091a — Protokoll-Datei im Skript

- `log-start` und `log-end` nach R2, dazu der Kopfblock der `proposals.md` nach R4;
  `parse_opts` (`--answers`, `--proposals`), Kopf und `usage`.
- Tests: AC-1, AC-2, EC-1, EC-2, EC-5 und die Verweigerungen; Gruppe `log`.
- `plugin.json` 3.13.0, CHANGELOG.
- Für sich lauffähig: Die Befehle gibt es, noch ruft sie kein Skill auf.
- Erfüllt AC-1 und AC-2.

### F-091b — Protokoll in update-conventions

- update-conventions: Abschnitt „Protokoll“ nach R1, R3 und R5 — Öffnen mit der Art aus
  A1, `not-ignored`, unterbrochenes voriges Protokoll (EC-1), Schließen nach A2 Schritt 11,
  A4 Schritt 8, nach `revise` und beim Abbruch (auch A6 Schritt 4); Verweise in A1, in der
  Kontext-Recovery und in den Schluss-Schritten; die Beschreibung.
- Template: `core/private/README.md` mit einem Absatz zu `template-migration/`;
  CHANGELOG mit `### Template`.
- Kit-README: Zeile update-conventions.
- Erfüllt AC-3.

### F-091c — Kit-Vorschläge in die Datei, Probe

- propose-to-template: Art „Fehler im Kit“, Dateimodus nach R4, Beschreibung.
- update-conventions: A2 Schritte 2, 5 und 6 im Dateimodus, eigene Funde des Laufs als
  „Fehler im Kit“, die Prüfung der vorhandenen Vorschläge zu Beginn, `log-end
  --proposals` am Ende.
- Kit-README: Zeile propose-to-template.
- Probe AC-5 im Scratchpad: ein Abgleich eines Testprojekts nach dem Skill-Text, mit
  einer Template-Änderung und einem Tool ohne Vorlage.
- Erfüllt AC-4 und AC-5.

## Verlauf

### F-091a — fertig 2026-12-03

**Umgesetzt:**
- `template-sync.sh log-start PROJECT KIND` legt das Protokoll unter
  `private/template-migration/` an. Der Name kommt aus Datum, Stempel und der Version der
  `plugin.json` neben dem Skript, bei vergebenem Namen mit `-2`, `-3` …. Geschrieben wird
  nur, wenn Git die Datei ignoriert, über eine Temp-Datei im Ordner wie bei `blocklist`.
  Die Datei hat nur den Kopfblock zwischen `---`-Zeilen; das vorige Protokoll findet der
  Befehl über `started` in den Kopfblöcken.
- `template-sync.sh log-end [--answers FILE] [--proposals] PROJECT LOG STATE CHECK`
  ersetzt nur die Zeilen des Kopfblocks, der Rest kommt per `tail` Byte für Byte mit.
  `--proposals` zählt die `## `-Überschriften der `proposals.md` außerhalb von
  Codeblöcken — ein Zaun der anderen Art im Issue-Text schließt keinen — und setzt oder
  ergänzt deren Kopfblock. Protokoll und `proposals.md` werden erst ersetzt, wenn beide
  fertig vorbereitet sind.
- Neue Testgruppe `log` (`tests/template-sync/log.sh`, in `ALL_GROUPS` von `run.sh`), 165
  Prüfungen unter dash und bash, mit System-awk und mawk; ein neuer Fall in `sync.sh`.
  Vor dem Bau rot: 29 Fälle (28 in `log`, 1 in `sync`); die Verweigerungsfälle waren
  schon grün, weil das Skript die Befehle nicht kannte.
- Version 3.13.0, CHANGELOG-Abschnitt „— unveröffentlicht“.

**Entscheidungen:**
- `log-end` verweigert ein Protokoll, das nicht mehr `running` ist: Ein falscher Pfad
  kann so kein abgeschlossenes Protokoll umschreiben.
- Zwei Läufe mit derselben Startzeit ordnet `log-start` nach dem Namen ohne `.md`, sodass
  `X-2` nach `X` kommt; mit `.md` sortiert `-` vor `.`.
- R4 angepasst, Entscheidung des Nutzers nach Empfehlung: `updated` und `run` der
  `proposals.md` nennen den Lauf, der sie zuletzt geprüft hat, und jeder Lauf schließt mit
  `--proposals`. Sonst bliebe `count` nach dem Löschen übergebener Abschnitte falsch.
  Verworfen: „zuletzt geändert“ mit `--proposals` nur nach einer Änderung.

**Abweichung vom Plan:** keine im Ansatz; dazu kamen die Entscheidungen oben und der
behobene Fehler unten. Nebenwirkung: `proposals.md` hat nach `log-end --proposals` die
Rechte 600 wie die Temp-Datei, aus der sie entsteht.

**Funde:**
- Behoben: Im eigenen Ordner mit bloßem Namen aufgerufen, fand `template-sync.sh` die
  `plugin.json` daneben nicht; `base-from-history` nannte im Klonhinweis dann nur einen
  Platzhalter. Die neue Hilfe `kit_plugin_json` dient jetzt beiden Befehlen; Fall in
  `tests/template-sync/sync.sh`.
- Die gleiche Startzeit fiel erst im vollen Testlauf auf (der Fall „a third start gets
  -3“ scheiterte nur unter Last); jetzt prüft ein fester Fall sie.
- Unabhängiges Review: drei Befunde, alle am Code bestätigt und behoben — die zweite
  Pfadprüfung von `log-end` hatte keinen Test (neuer Fall mit einem Pfad durch einen
  Ordner `log-a`; ohne die Prüfung schrieb `log-end` eine Datei außerhalb um,
  gegengeprobt); die Bedeutung von `run` und `count` mit `--proposals` war
  widersprüchlich (R4 angepasst, oben); ein Satz im Kopfkommentar war mehrdeutig und zu
  lang (neu formuliert und umbrochen).

### F-091b — fertig 2026-12-04

**Umgesetzt:**
- update-conventions: neuer Abschnitt „Protokoll des Laufs“ neben der Sitzungsmarke.
  Geöffnet wird per `log-start` mit der Art des Laufs aus A1, zu Beginn des Laufs für ein
  Projekt. Geschrieben wird nur am Ende der Datei, je Schritt unter einer Überschrift,
  jede Entscheidung gleich nach ihr. Geschlossen wird mit einer Übersicht und `log-end`
  nach der Commit-Frage, mit `features` nach A4 Schritt 8, mit `revise` nach Schritt 10
  und bei einem Abbruch des Laufs. `not-ignored` und ein unterbrochener voriger Lauf
  werden in einem Satz genannt. Verweise in A1, A2 Schritte 10 und 11, A4 Schritt 8 und
  A6 Schritt 4; die Kontext-Recovery liest zuerst das Protokoll dieses Laufs. Die
  Beschreibung nennt das Protokoll.
- Template: `core/private/README.md` mit dem Abschnitt `template-migration/`, die Zeile
  `/update-conventions` in `HOW-TO-CODE-WITH-CLAUDE.md`; CHANGELOG mit `### Template`.
- Kit-README: Zeile update-conventions.

**Entscheidungen:**
- Das Protokoll öffnet zu Beginn des Laufs für ein Projekt, nicht erst beim ersten
  Schreiben: So bekommt auch ein Lauf ohne Änderungen oder ein früh abgebrochener eins
  (R1).
- Die Kontext-Recovery stellt Hunks erneut so zurück, wie das Protokoll sie nennt, statt
  neu zu fragen. Ist der Pfad des Protokolls verloren, nennt sie die offenen Protokolle
  und fragt, denn ein Protokoll mit `state: running` kann von einem früheren,
  unterbrochenen Lauf stammen (EC-1).
- Ein Schritt, der scheitert, während der Lauf weitergeht (etwa ein Umzug aus A2
  Schritt 2), lässt das Protokoll offen; nur ein Abbruch des Laufs schließt es mit
  `aborted`.
- Für den Satz zum Protokoll in der Beschreibung (Grenze 1536 Zeichen) entfielen dort
  zwei Einzelheiten, die im Skill-Text stehen bleiben: die Werte der beiden Settings und
  „sonst Frage nach Umzug“.

**Abweichung vom Plan:** keine.

**Funde:**
- Unabhängiges Review: zwei Befunde, beide am Text bestätigt und behoben — ohne Pfad
  hätte die Kontext-Recovery das neueste Protokoll mit `state: running` genommen, auch
  das eines früheren Laufs (jetzt Frage statt Raten); ein gescheiterter Umzug aus A2
  Schritt 2 hätte das Protokoll geschlossen, obwohl der Abgleich weiterläuft (jetzt ein
  abgebrochener Schritt; A6 Schritt 4 unterscheidet die beiden Fälle).

### F-091c — fertig 2026-12-04

**Umgesetzt:**
- propose-to-template: neue Art „Fehler im Kit“ — eine Skill-Anweisung, die nicht
  passte, ein Skript, das sich falsch verhielt; Issue-Titel `kit: …`, Ziel ist der Skill
  bzw. das Skript, nicht das Template. Neuer § 4a Dateimodus: Nennt der Aufrufer eine
  Vorschlagsdatei, kommt das Issue ohne Formatfrage als Abschnitt hinein — Überschrift,
  Zeilen `category`, `source`, `date` und `kit-version`, Body im `~~~~`-Block —, und ein
  Fund, der schon dasteht, kommt nicht noch einmal. Beschreibung und Grundsatz nennen den
  Dateimodus.
- update-conventions: Im Abschnitt „Protokoll des Laufs“ prüft das Öffnen die
  vorhandenen Vorschläge gegen den CHANGELOG, der neue Punkt „Kit-Vorschläge“ schickt
  die Funde im Dateimodus nach `proposals.md` (eigene als „Fehler im Kit“, Teil G bleibt
  im Chat), und das Schließen ruft immer `log-end --proposals`. Die Aufrufstellen in A2
  Schritte 2, 5 und 6 verweisen darauf; die Beschreibung nennt die Kit-Vorschläge.
- Template: `private/README.md` und `HOW-TO-CODE-WITH-CLAUDE.md` nennen die
  `proposals.md`. Kit-README: Zeilen update-conventions und propose-to-template;
  CHANGELOG.
- Probe (AC-5) im Scratchpad: ein Projekt aus dem Template mit Stempel 3.12.0, eine
  Kit-Kopie mit geänderter `.editorconfig` und `probe-cli` unter `[tools]` der
  `mise.toml`. Der Abgleich nach dem Skill-Text ergab: `log-start` →
  `log-2026-12-04-3.12.0-to-3.13.0.md`; `detect` → `tool probe-cli unknown`, Abschnitt
  in `proposals.md`; `merge` → `.editorconfig template-only` (übernommen) und
  `mise.toml project-only`; nach dem Commit `log-end --proposals` → `ended … complete`,
  `proposals 1`. Der Kopfblock war vollständig (`stamp-after: 3.13.0`, `check: not-run`
  ohne Toolchain, `module: docs-only`, `host: git`, `visibility: private`); `git status`
  im Projekt war leer, beide Dateien ignoriert Git über `private/*`. Ein zweiter Lauf
  nannte das erste Protokoll als voriges (`complete`) und trug `probe-cli` nicht noch
  einmal ein (`count: 1`).

**Entscheidungen:**
- Der Issue-Body steht im Dateimodus immer in einem `~~~~`-Block: So zählen seine
  Überschriften nicht als Vorschläge, und Codeblöcke mit Backticks darin bleiben
  erhalten.
- Ohne Protokoll (`not-ignored`) prüft der Lauf die Vorschlagsdatei nicht und gibt
  Vorschläge wie bisher im Chat aus.

**Abweichung vom Plan:** Die README der Vorlage unter `private/` und die HOW-TO nennen
zusätzlich die `proposals.md`; geplant war in F-091c nur die Kit-README, der Ordner hält
jetzt aber beides.

**Funde:**
- Behoben, schon vorher vorhanden: Das Prompt-Format von propose-to-template verlangte
  auch für eine globale Regel einen Abschnitt `### Template` und das MANIFEST; jetzt nur,
  wenn sich Template-Inhalt ändert.
- Der Kit-Validator liest einen Pfad mit direkt folgendem `>` als Teil des Pfads; die
  Beispielzeile im Skill nennt den Pfad deshalb im Satz darunter.
- Unabhängiges Review: fünf Befunde, alle am Text bestätigt und behoben — die
  Aufrufstellen in A2 nannten den Dateimodus nicht (Verweise ergänzt); die Prüfung der
  Vorschläge galt dem Wortlaut nach auch ohne Protokoll („nur mit Protokoll“); das
  Prompt-Format passte nicht zu „Fehler im Kit“ (und schon vorher nicht zur globalen
  Regel, siehe oben); die Kit-README versprach alle Vorschläge des Laufs in der Datei
  (Teil G bleibt im Chat); die HOW-TO versprach „issue or prompt“ (jetzt Issue).
