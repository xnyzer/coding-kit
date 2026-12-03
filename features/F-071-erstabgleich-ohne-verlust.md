---
id: F-071
title: Erstabgleich von Bestandsprojekten ohne Verlust führen
type: fix
status: DONE
size: L
created: 2026-11-22
done: 2026-12-03
depends-on:
superseded-by:
---

# F-071 — Erstabgleich von Bestandsprojekten ohne Verlust führen

## Erfassung

**Problem:** Beim ersten Abgleich eines Projekts ohne Basis (A3, zweiwegig) gibt es je
Datei nur „ganz Template“ oder „ganz Projekt“. Hätte man in einem Projekt übernommen,
wären CI-Jobs, Linter-Regeln, `*.pem` und `*.key` in `.gitignore` und die
Bedrohungsszenarien in `SECURITY.md` verloren gegangen. Außerdem läuft der erste Merge,
bevor die alte Registry überführt ist, sodass `keep` dort noch nicht greift.

**Ziel:**
- **Ist:**
  - `two-way` wird wie `template-only` behandelt (übernehmen, diesmal nicht, dauerhaft
    ablehnen). Abgelehnte Dateien kommen in jedem Lauf wieder.
  - In A3 wird die Registry erst in Schritt 3 überführt. Das Skript liest die
    Alt-Tabelle nicht und meldet das auch nicht.
- **Soll:** Ein Erstabgleich bringt jede Datei auf den Stand des Templates und behält die
  Inhalte, die nur das Projekt hat. Die Registry gilt ab dem ersten Merge.
- **Reproduzieren:**
  - Projekt ohne Stempel mit eigener CI und erweiterter `.gitignore` → A3, Variante (b).
  - Projekt mit Alt-Registry und einer `keep`-Zeile für die justfile → Der erste Merge
    meldet `conflict` statt `kept`.

**Lösungsskizze:**
- Für `two-way` eine Wahl „auf das Template umziehen“:
  - Claude schlägt die Template-Fassung mit jedem Zusatz des Projekts als eigenem Block
    vor, ein Skript-Check belegt Zeile für Zeile, was verloren ginge, und der Snapshot
    wird gesetzt. Danach mergt das Skript dreiwegig; die Registry-Zeile ist für reine
    Ergänzungen freiwillig.
  - Bei „übernehmen“ zeigt der Skill ausdrücklich, was verloren geht.
  - Ein Projekt ist genau diesen Weg schon erfolgreich von Hand gegangen.
- Für Dateien, die nur eine Menge von Zeilen sind (`.gitignore` und drei weitere), eine
  Merge-Art „Vereinigung“, die das MANIFEST je Ziel festlegt — ohne Basis und dreiwegig.
- A3 überführt die Registry vor dem ersten Merge. `merge`, `status`, `changed` und
  `zones` warnen bei einem alten Registry-Format.
- A3 Schritt 2:
  - Variante (b) samt ihren Folgen erklären und (a) empfehlen, sobald ein Stempel da ist.
  - Dokumentieren, was heute nur im Skript steht: Stempel unter 1.0.0 laufen über die
    importierte Historie, `manifest-format: 1` rendert, und es braucht einen vollen Klon
    statt des Plugin-Caches.
  - Fehlt der Checkout, nennt `base-from-history` den Klonbefehl. Es warnt außerdem, wenn
    sich gerenderte Ziele zwischen Commits derselben Version unterscheiden.
- Dateien, die das Projekt nie hatte, heißen `never-had` statt `missing`. A3 Schritt 1
  sagt, woher `YEAR` kommt.
- Verworfen: `conflict` mit leerer Basis. diff3 macht daraus einen einzigen Block über die
  ganze Datei.

**Abhängigkeiten:** keine. Nah an F-070.

**Noch zu analysieren:**
- Wie der Skill Stellen für Zusätze vorschlägt, ohne Dateien selbst zusammenzuführen.
  Das verbietet der Grundsatz des Skills.
- Welche Ziele die Merge-Art „Vereinigung“ bekommen.

## Spezifikation

Grundlage ist der Code-Stand vom 2026-12-03 (3.12.0, unveröffentlicht):
- `merge` meldet eine Datei ohne Basis, die vom Template abweicht, als `two-way`; das
  Ergebnis ist die Template-Fassung. update-conventions Schritt 5 bietet dafür dasselbe
  wie bei `template-only`: übernehmen, diesmal nicht, dauerhaft ablehnen. Wer übernimmt,
  verliert alle Zeilen, die nur das Projekt hat. `two-way` entsteht bei der Migration
  A3 (b) und in jedem Abgleich, sobald das Template eine Datei neu bringt, die das Projekt
  schon hat.
- A3 überführt die Registry in Schritt 3, der Merge läuft schon in Schritt 2.
  `load_registry` liest nur die Tabelle unter `## Files`; die Alt-Tabelle
  `| File / rule | Deviation | Reason | Since |` (Vorlage bis F-041c, ohne Spalte Kind)
  übergeht es ohne Meldung.
- Mit `--base` (Migration) heißt jede Datei, die die Basis hat und das Projekt nicht,
  `missing` („vom Projekt gelöscht“). Bei „diesmal nicht“ bekommt sie in A3 (a) die Basis
  und bleibt danach dauerhaft `missing`.
- Keine Template-Datei nutzt `{{YEAR}}`; MANIFEST § Answers erlaubt, einen Schlüssel
  wegzulassen, den keine gerenderte Datei braucht.
- `base-from-history` meldet für einen Ordner ohne Git nur „not a git checkout“. Mehrere
  Template-Commits je Version sind üblich (3.11.0: 12, 0.13.2: 6); das Skript nimmt den
  neuesten, ohne Hinweis. Ein Template mit `manifest-format: 1` rendert (Probe mit
  0.10.0), wenn `MODULE` ein Modul dieser Version nennt.

### Regeln

**R1 — Merge-Art Vereinigung.** Vier Ziele sind Listen, in denen jede Zeile für sich
gilt: `.gitignore`, `.gitattributes`, `privacy-allowlist.txt` und `license-policy.txt`.
Das MANIFEST nennt für sie die Policy `union` (Tabelle Core-managed files, § Policies),
und die Template-Datei trägt die Markerzeile `# template:union` (§ Markers). `merge`
liest den Marker aus dem Render.
- Beispiel: Der Render der `.gitignore` hat die Markerzeile → Vereinigung.
- Gegenbeispiel: `ci.yml`, `SECURITY.md`, `.editorconfig` (Abschnitte) → keine
  Vereinigung.

**R2 — Vereinigung ohne Basis.** Bei einem Ziel mit Vereinigung, ohne Basis und mit
abweichender Projektdatei meldet `merge` weiter `two-way`. Das Ergebnis ist aber die
Template-Fassung und danach, nach einer Leerzeile, die eigenen Zeilen des Projekts als
Block: jede Zeile, die das Projekt öfter hat als das Template, in der Reihenfolge des
Projekts. Leerzeilen zählen nicht.
- Beispiel: Projekt `.DS_Store`, `dist/`, `.env`; Template `.DS_Store`, `.env*`, `*.pem`
  → Ergebnis `.DS_Store`, `.env*`, `*.pem`, Leerzeile, `dist/`, `.env`.
- Gegenbeispiel: Das Projekt hat nur Zeilen des Templates, anders sortiert → Ergebnis =
  Template, kein Block.

**R3 — Vereinigung dreiwegig.** Bei einem Ziel mit Vereinigung und Basis löst `merge`
einen Konflikt mit `git merge-file --union` (beide Seiten, das Projekt zuerst): Klasse
`merged`, das dritte Feld zählt die vereinigten Konflikte. Eine `keep`-Zeile geht vor
(`kept`).
- Beispiel: Basis = Render, Projekt = Basis + `out/` am Ende, Template = Basis +
  `.turbo/` am Ende → `merged`, drittes Feld 1, das Ergebnis endet mit `out/`, `.turbo/`.
- Gegenbeispiele: dieselbe Lage in `ci.yml` → `conflict`; mit `keep`-Zeile für die
  `.gitignore` → `kept`.

**R4 — Ergebnis prüfen.** `template-sync.sh result-check PROJECT SOLL OUT TARGET`
vergleicht `OUT/TARGET` mit der Projektfassung und `SOLL/TARGET`, normalisiert wie beim
Merge (Zeilenenden, letzte Zeile, Slot ausgeblendet). Leerzeilen zählen nicht, jede
andere Zeile genau (Einrückung zählt) und so oft, wie sie vorkommt. Je fehlendem oder
überzähligem Vorkommen eine Zeile:
- `lost <Zeile>` — das Projekt hat sie öfter als das Ergebnis: Projektinhalt ginge
  verloren;
- `declined <Zeile>` — das Template hat sie öfter als das Ergebnis: das Projekt lehnt
  sie ab;
- `foreign <Zeile>` — das Ergebnis hat sie öfter als Projekt und Template;

zum Schluss `total <lost> <declined> <foreign>`. Der Befehl schreibt nichts.
- Beispiel: Ergebnis = Template, das Projekt hat zusätzlich `dist/` → `lost dist/`,
  `total 1 0 0`.
- Beispiel: Ergebnis nach R2 → `total 0 0 0`.
- Gegenbeispiel: Eine Zeile steht je einmal in Projekt, Template und Ergebnis → keine
  Zeile.

**R5 — Umzug auf das Template.** Bei `two-way` ohne Vereinigung bietet update-conventions
Schritt 5 zusätzlich **auf das Template umziehen** an — empfohlen, sobald das Projekt
eigene Zeilen hat. Claude schreibt wie bei einer Konfliktauflösung einen Vorschlag nach
`<tmp>/out/<Ziel>`: die Template-Fassung mit unveränderten Zeilen in ihrer Reihenfolge,
dazu jeden eigenen Block des Projekts wörtlich an einer Stelle, an der die Datei gültig
bleibt (ein Job unter `jobs:`, ein Abschnitt in Markdown, ein Schlüssel in seiner
Tabelle). Setzen beide Seiten dieselbe Sache verschieden (eine Version, eine Option),
nimmt der Vorschlag eine Seite und sagt, warum. Dann `result-check`, der Diff Projekt →
Vorschlag und die Zeilen des Checks; jede `lost`- und `foreign`-Zeile wird mit Grund
genannt und ausdrücklich bestätigt, sonst wird der Vorschlag angepasst. Nach dem
Übernehmen setzt Schritt 9 den Render als Basis. Ab dem nächsten Lauf mergt das Skript
dreiwegig, und `status` meldet `extends`, wenn nichts abgelehnt ist.
- Beispiel: Projekt-`SECURITY.md` mit eigenem Abschnitt „Bedrohungsszenarien“, das
  Template ohne ihn → Vorschlag = Template + Abschnitt als eigener Block, Check
  `total 0 0 0`, danach `status` `extends`.
- Gegenbeispiel: Projekt-`ci.yml` setzt `node-version: 20`, das Template `22` → der
  Vorschlag nimmt `22` und begründet es; der Check meldet `lost` für die Zeile des
  Projekts, der Nutzer bestätigt sie.
- Gegenbeispiel: Ziel mit Vereinigung → kein Vorschlag, das Ergebnis kommt aus R2.

**R6 — Übernehmen zeigt den Verlust.** Bevor ein `two-way`-Ergebnis übernommen wird,
lässt update-conventions `result-check` laufen und nennt die `lost`-Zeilen ausdrücklich:
„nur im Projekt, nach dem Übernehmen weg“. Bei Vereinigung bestätigt der Check, dass
nichts verloren geht.
- Beispiel: Projekt-`ci.yml` mit Job `deploy`, Wahl „übernehmen“ → die Zeilen des Jobs
  stehen als `lost` da, bevor übernommen wird.

**R7 — Registry vor dem ersten Merge.** A3 überführt eine Alt-Tabelle, bevor die Basis
gewählt und gemergt wird. Neue Reihenfolge: 1 Antworten, 2 Registry überführen,
3 Basis wählen und mergen, 4 Altprojekte; die Verweise im Skill ziehen nach.
`load_registry` warnt auf stderr, wenn die Registry Tabellenzeilen außerhalb von
`## Files` und `## Rules` hat — sie werden nicht gelesen (Alt-Format oder falscher
Ort). Das gilt für `status`, `changed`, `merge` und `zones`.
- Beispiel: Alt-Tabelle mit `| justfile | Projekt behält seine Fassung | … |` → Warnung;
  nach dem Überführen (`## Files`, `justfile`, `keep`) meldet der erste Merge `kept`
  statt `conflict`.
- Gegenbeispiel: Registry nach der Vorlage (nur `## Files` und `## Rules`) → keine
  Warnung.

**R8 — never-had.** Mit `--base` melden `merge` und `status` ein Ziel, das die Basis hat
und das Projekt nicht, als `never-had`, wenn die Git-Historie des Projekts den Pfad nie
hatte; sonst `missing`. Außerhalb eines Git-Arbeitsbaums bleibt es `missing`, ohne
`--base` immer (der Snapshot belegt, dass das Projekt die Datei hatte).
update-conventions behandelt `never-had` wie `new`: Inhalt zeigen, anlegen oder `skip`;
ohne Anlegen bekommt das Ziel keine Basis, auch nicht bei „diesmal nicht“ in A3 (a).
- Beispiel: Die Basis hat `docs/adr/README.md`, die Historie des Projekts kennt den Pfad
  nicht → `never-had`.
- Gegenbeispiel: Das Projekt hat `.github/workflows/codeql.yml` gelöscht, die Historie
  hat den Pfad → `missing`.

**R9 — Basis aus der Historie.** A3 Schritt 3 (bisher 2) empfiehlt (a), sobald ein
Stempel da ist, und nennt die Folgen von (b): Jede abweichende Datei kommt als `two-way`
(Vereinigung oder Umzug, kein Zurückstellen), und „diesmal nicht“ hinterlässt keine
Basis. Der Schritt dokumentiert: Stempel unter 1.0.0 kommen aus der importierten
Historie; ein Template mit `manifest-format: 1` rendert, wenn `MODULE` ein Modul dieser
Version nennt; es braucht einen vollen Klon — der Plugin-Cache hat keine Historie, ein
flacher Klon zu wenig. A3 Schritt 1 sagt, dass `YEAR` wegfällt: Keine gerenderte Datei
braucht es. `base-from-history`:
- Ist KIT kein Git-Checkout, nennt die Meldung den Klonbefehl mit der `homepage` aus der
  `plugin.json` des Plugins.
- Fehlt die Version in einem flachen Klon, nennt die Meldung `git fetch --unshallow`.
- Unterscheiden sich die Render-Quellen (`core/`, `modules/`) zwischen dem ersten Commit
  mit dieser Version und dem gewählten, folgt nach der ersten Zeile je Datei
  `varies <Pfad>`; die Basis bleibt der neueste Stand.
- Gegenbeispiel: eine Version mit einem einzigen Template-Stand → keine `varies`-Zeile.

### Abnahmekriterien

- [x] AC-1 — Gegeben das Beispiel aus R2, wenn `merge` läuft, dann meldet es `two-way`
  mit dem Ergebnis von dort. Negativ: `ci.yml` ohne Marker → Ergebnis = Template; ein
  Projekt mit nur umsortierten Template-Zeilen → Ergebnis = Template. — belegt: Fälle
  „list without a base: two-way“, „list without a base: the project's own lines follow
  as a block“, „list: only template lines in another order give the template“ und „no
  marker: the two-way result is the template“ in `tests/template-sync/sync.sh`, Gruppe
  `sync` grün.
- [x] AC-2 — Gegeben das Beispiel aus R3, wenn `merge` läuft, dann meldet es `merged` mit
  1 im dritten Feld, und das Ergebnis hat beide Zeilen. Negativ: ohne Marker `conflict`,
  mit `keep`-Zeile `kept`. — belegt: Fälle „list with a base: a conflict keeps both
  sides“, „list with a base: the project's lines first“, „list with a keep row: kept“
  und „both append at the end: conflict“ (ohne Marker) in `tests/template-sync/sync.sh`.
- [x] AC-3 — Gegeben die Beispiele aus R4, wenn `result-check` läuft, dann meldet es die
  Zeilen wie dort. Negativ: Das Gegenbeispiel ergibt keine Zeile; Leerzeilen und
  Slot-Inhalt zählen nie; der Befehl schreibt nichts. — belegt: die zehn Fälle
  „result-check: …“, „result-check writes nothing“ und die vier Verweigerungen in
  `tests/template-sync/sync.sh`; die Meldungen unter dash und bash nachgesehen.
- [x] AC-4 — Gegeben update-conventions Schritt 5, dann bietet der Text bei `two-way`
  ohne Vereinigung den Umzug nach R5 an und vor jedem Übernehmen eines
  `two-way`-Ergebnisses die `lost`-Zeilen (R6); der Grundsatz nennt die Ausnahme für den
  Vorschlag. Negativ: Keine Stelle in update-conventions oder choose-stack übernimmt ein
  `two-way`-Ergebnis ohne Diff und Check. — belegt: update-conventions Schritt 5 (Punkt
  `two-way` mit `result-check` und Diff vor jeder Wahl, Umzug, `lost`-Zeilen vor
  „übernehmen“) und Grundsatz mit den zwei Ausnahmen; jede Stelle mit `two-way` in den
  Skills per Suche geprüft, choose-stack trifft die Entscheidungen aus Schritt 5; Probe
  an einer `ci.yml` im Scratchpad; unabhängiges Review von F-071b.
- [x] AC-5 — Gegeben ein Projekt mit Alt-Tabelle und einer `keep`-Zeile für die justfile,
  wenn A3 läuft, dann überführt Schritt 2 die Registry vor dem Merge, und der erste
  Merge meldet `kept`; `status`, `changed`, `merge` und `zones` warnen bei Zeilen
  außerhalb der beiden Tabellen. Negativ: Registry nach der Vorlage → keine Warnung. —
  belegt: Fälle „old registry: its keep row is not read“, „old registry: merge warns“
  bis „old registry: zones warns“, „transferred registry: the keep row applies“,
  „transferred registry: no warning“ und „half transferred registry: still warns“ in
  `tests/template-sync/sync.sh`; update-conventions A3 Schritt 2 vor Schritt 3; Probe
  (a) im Scratchpad: vor dem Überführen `conflict`, danach `kept`.
- [x] AC-6 — Gegeben Beispiel und Gegenbeispiel aus R8, wenn `merge` und `status` mit
  `--base` laufen, dann melden sie `never-had` bzw. `missing`. Negativ: ohne Git oder
  ohne `--base` → `missing`. Der Skill legt ein `never-had`-Ziel nur nach Zustimmung an
  und gibt ihm sonst keine Basis. — belegt: Fälle „merge --base: never in the history:
  never-had“, „merge --base: deleted in the history: missing“, „status --base: …“
  (beide), „merge with a snapshot: missing, not never-had“, „merge --base outside git:
  missing“, „below the top level: …“ (beide), „without a commit: never-had“ und „merge
  --base: a name with a glob character counts literally“; update-conventions A2
  Schritte 5 und 9, A3 Schritt 3; Probe (a).
- [x] AC-7 — Gegeben die Fälle aus R9, wenn `base-from-history` läuft, dann nennt die
  Meldung den Klonbefehl bzw. `git fetch --unshallow`, und eine Version mit mehreren
  Template-Ständen bekommt `varies`-Zeilen. Negativ: eine Version mit einem Stand → keine
  `varies`-Zeile. A3 Schritte 1 und 3 enthalten die Texte aus R9. — belegt: Fälle
  „base-from-history: no git checkout — the message names the clone command“, „… a file
  that changed within the version varies“, „… bumped before the change — the change
  varies“, „… bump and change in one commit — nothing varies“, „… changes outside core/
  and modules/ do not vary“, „… a release without a template change does not vary“ und
  „… a version missing from a shallow clone names fetch --unshallow“; update-conventions
  A3 Schritte 1 und 3.
- [x] AC-8 — Gegeben der Vertrag, dann beschreiben MANIFEST (§ Policies, § Markers,
  Core-managed files, § Base snapshot), die vier Template-Dateien mit Markerzeile, Kopf
  und `usage` des Skripts sowie die Template-Doku die Vereinigung, `result-check` und
  `never-had`; der Kit-Validator prüft, dass Policy `union` und Markerzeile zueinander
  passen. `just check-all` und `just version-rule` sind grün. — belegt: MANIFEST
  § Policies, § Markers, Core-managed files und § Base snapshot (Punkte Merge und
  Migration); die vier Template-Dateien mit Markerzeile; Kopf und `usage` des Skripts
  (Vereinigung, `result-check`, `never-had`); Zeile `/update-conventions` in
  `HOW-TO-CODE-WITH-CLAUDE.md`; Prüfung im Kit-Validator mit Gegenprobe (F-071a);
  `just check-all` und `just version-rule` grün.
- [x] AC-9 — Gegeben ein Testprojekt im Scratchpad ohne Stempel, mit eigenem CI-Job,
  erweiterter `.gitignore`, eigenem Abschnitt in `SECURITY.md` und einer Alt-Registry
  mit `keep`-Zeile für die justfile, wenn die Befehlsfolge aus update-conventions läuft
  — A3 (b) und in einer Kopie A3 (a) —, dann vereinigt (b) die `.gitignore`, der Umzug
  von `ci.yml` und `SECURITY.md` endet mit `total 0 0 0` oder bestätigten Zeilen, und
  `status` meldet danach `extends`; (a) meldet für die justfile `kept`. Ein zweiter Lauf
  mit einer Template-Ergänzung am Ende der `.gitignore` meldet `merged` ohne Konflikt. —
  belegt: Probe vom 2026-12-03 im Scratchpad, Ausgaben im Verlauf F-071c.

### Randfälle

- EC-1 — Ein Ziel mit Vereinigung, das Git ignoriert und das abweicht → `ignored` wie
  heute; die Klasse wird vor der Vereinigung vergeben.
- EC-2 — Eine `.gitignore` ohne Basis mit eigenen Zeilen → die Zeilen bleiben, `merge`
  meldet keine Datei mehr als `unignored`, die nur diese Zeilen ignorierten (Fall aus
  F-069).
- EC-3 — Projektdatei mit CRLF → Vereinigung, Check und Ergebnis normalisiert (LF) wie
  beim Merge.
- EC-4 — `CODING-STANDARDS.md` als `two-way` → Der Slot zählt weder im Vorschlag noch im
  Check; das Ergebnis behält den Slot des Projekts wie heute.
- EC-5 — Das Projekt entfernt die Markerzeile → `merge` liest sie aus dem Render, die
  Vereinigung gilt weiter; der Check meldet die fehlende Markerzeile als `declined`.
- EC-6 — Eine Projektzeile steht zweimal, das Template hat sie einmal → die Vereinigung
  hängt sie einmal an.
- EC-7 — `skip`-Zeile für ein Ziel mit Vereinigung → `skipped` wie heute.
- EC-8 — Der Vorschlag ist kein gültiges YAML oder JSON → Der Check prüft keine Syntax;
  Schritt 5 prüft JSON nach dem Übernehmen, Schritt 11 `just check`.
- EC-9 — Das Projekt liegt unterhalb der Wurzel seines Repos → `never-had` fragt die
  Historie relativ zum Projektordner.
- EC-10 — Registry halb überführt (neue Tabellen und Reste der alten) → die Warnung
  bleibt, bis keine Zeile mehr außerhalb steht.
- EC-11 — „diesmal nicht“ bei `two-way` → wie heute keine Basis, der nächste Lauf fragt
  wieder.

### Nicht-Ziele

- Kein Zurückstellen von Hunks bei `two-way`: Das Zurückstellen braucht eine Basis, der
  Umzug ersetzt es.
- Keine Vereinigung für strukturierte Dateien (YAML, JSON, TOML, Markdown,
  `.editorconfig`).
- Kein maschinelles Lesen der Alt-Tabelle: Ohne Spalte Kind ist sie nicht eindeutig, der
  Skill überführt sie.
- Keine Reparatur von Projekten, die früher ein `two-way`-Ergebnis übernommen und dabei
  Zeilen verloren haben → F-092.
- Kein Check für Konfliktauflösungen im Dreiwege-Merge; `result-check` ließe sich dafür
  später nutzen (eigene F-Nummer bei Bedarf).
- `YEAR` bleibt registrierter Platzhalter; new-project ändert sich nicht.

### Tests

- AC-1, AC-2, AC-3 und die Skript-Teile von AC-5 bis AC-7: Fälle in
  `tests/template-sync/sync.sh` (unter dash und bash, System-awk und mawk); je Fall vor
  dem Fix rot, das Rot steht im Verlauf.
- AC-4, die Skill-Teile von AC-5 bis AC-7 und AC-8: Review der Texte, ein Fall für die
  Prüfung im Kit-Validator; `just check-all` und `just version-rule` grün.
- AC-9: manuell — die Befehlsfolge aus dem Skill-Text an einem Testprojekt im
  Scratchpad; Ausgaben im Verlauf.

### Einbettung

- `template-sync.sh`: `merge` (R2, R3, R8), `status` (R8), `load_registry` (R7), neuer
  Befehl `result-check` (R4), `base-from-history` (R9); Kopf und `usage`.
- Template: MANIFEST (§ Policies, § Markers, Core-managed files, § Base snapshot Punkt
  Merge); Markerzeile in `core/.gitignore`, `core/.gitattributes`,
  `core/privacy-allowlist.txt` und `core/license-policy.txt` — jedes Projekt bekommt sie
  im nächsten Abgleich als Template-Änderung; Zeile `/update-conventions` in
  `HOW-TO-CODE-WITH-CLAUDE.md`. Template-Inhalt ändert sich → CHANGELOG mit
  `### Template`.
- Kit-Validator `scripts/validate.py`: Policy `union` ⇔ Markerzeile in der Quelle.
- update-conventions: Grundsatz (Ausnahme für den Vorschlag), A2 Schritte 4 und 5
  (`two-way`, Vereinigung, Umzug, `never-had`), Schritt 9 (`never-had`), Modus `status`,
  A3 neu geordnet (Registry vor dem Merge, Verweise auf A3-Schritte im Skill), A3
  Schritte 1 und 3 (R9), Hinweis zur `.gitignore` bei (b).
- choose-stack trifft die Entscheidungen aus A2 Schritt 5 und bekommt den Umzug über den
  Verweis; der Text bleibt, wenn er nichts Eigenes zu `two-way` sagt.
- step-done und new-project: unverändert (`never-had` gibt es nur mit `--base`, `two-way`
  nicht bei der Neuanlage).
- F-069: `unignored` bleibt für Dreiwege-Merges und Konflikte; die Vereinigung nimmt den
  häufigsten Fall weg (EC-2).
- F-092 übernimmt die Reparatur früherer Verluste.
- Version: in die unveröffentlichte 3.12.0, falls sie bis zum Bau nicht veröffentlicht
  ist, sonst 3.13.0.
- Stützt das Ziel „Bestandsprojekte aktuell halten, ohne ihre eigenen Anpassungen zu
  verlieren“; kein Widerspruch zu den Nicht-Zielen. Das Kit hat keinen ADR-Ordner; die
  Merge-Art gehört in den Vertrag (MANIFEST).

### Offene Fragen

- keine

### Entscheidungen

- 2026-12-03 — Größe L. Entscheidung des Nutzers nach Empfehlung.
- 2026-12-03 — Umzug als Vorschlag mit Beweis: Claude schreibt den Vorschlag, das Skript
  prüft ihn Zeile für Zeile. Entscheidung des Nutzers nach Empfehlung. Verworfen:
  deterministisch je Hunk (Template, Projekt oder beide) — bei YAML, JSON und Markdown
  zerfällt der Diff in Bruchstücke, „beide“ ergäbe kaputte Struktur; nur die Listen
  vereinigen — strukturierte Dateien blieben Handarbeit.
- 2026-12-03 — Vereinigung für die vier Listen, ohne Basis und dreiwegig. Entscheidung des
  Nutzers nach Empfehlung. Grund: Sonst gäbe jede Template-Ergänzung am Dateiende einen
  Konflikt mit dem Block des Projekts.
- 2026-12-03 — Die Merge-Art steht als Markerzeile in der Template-Datei, die
  Policy-Spalte nennt sie, `merge` liest den Marker aus dem Render. Verworfen: eine Option
  `--template` für `merge` (jeder Aufruf müsste sie mitgeben, ohne sie fiele die
  Vereinigung still weg) und eine Begleitdatei im Render (jeder Befehl, der den Render
  liest, müsste sie ausnehmen).
- 2026-12-03 — Der Grundsatz des Skills bekommt für den Umzug dieselbe Ausnahme wie die
  Konfliktauflösung: Claude schreibt nach `<tmp>/out`, das Skript prüft.
- 2026-12-03 — Alt-Registry: Das Skript warnt nur und liest sie nicht; der Skill
  überführt sie vor dem Merge.
- 2026-12-03 — `never-had` nur mit `--base` und über die Git-Historie des Projekts: Ein
  Snapshot belegt, dass das Projekt die Datei hatte.
- Aus der Erfassung: `conflict` mit leerer Basis verworfen — diff3 macht daraus einen
  einzigen Block über die ganze Datei.

## Plan

**Größe:** L — der Erstabgleich kann Projektinhalte verlieren; es ändern sich der Vertrag
mit den Projekten (MANIFEST bekommt eine Merge-Art, vier Template-Dateien eine
Markerzeile), das Skript, update-conventions und der Kit-Validator; der Mechanismus des
Umzugs war bis zur Spezifikation offen.

**Ansatz:**
- `merge` erkennt die Vereinigung an der Markerzeile `# template:union` im Render des
  Ziels (allein auf ihrer Zeile, wie jeder Marker). Ohne Basis hängt ein awk-Lauf an die
  Template-Fassung die Zeilen an, die das Projekt öfter hat als das Template (R2). Mit
  Basis läuft bei einem Konflikt ohne `keep`-Zeile `git merge-file --union` nach; die
  Zahl der Konflikte aus dem ersten Lauf kommt ins dritte Feld (R3).
- `result-check` normalisiert die drei Fassungen wie `merge` (Slot ausgeblendet) und
  zählt die Zeilen in einem awk-Lauf; die Ausgabe folgt der Reihenfolge der jeweiligen
  Datei, damit sie stabil ist (R4).
- Der Umzug selbst bleibt Text im Skill: Claude schreibt den Vorschlag wie eine
  Konfliktauflösung nach `<tmp>/out/<Ziel>`, `result-check` prüft, der Nutzer bestätigt.
  `snapshot` braucht nichts Neues, Schritt 9 setzt den Render als Basis (R5).
- `load_registry` zählt Tabellenzeilen außerhalb von `## Files` und `## Rules` und warnt
  einmal je Lauf (R7).
- `never-had`: Im Zweig für fehlende Dateien fragt `merge` bzw. `status` nur mit
  `--base` und in einem Git-Arbeitsbaum `git log` nach dem Pfad, relativ zum
  Projektordner; ohne Commit gilt ein Pfad als nie gehabt (R8).
- `base-from-history`: Die `homepage` für den Klonbefehl kommt aus der `plugin.json`
  neben dem Skript. Ein flacher Klon (`git rev-parse --is-shallow-repository`) bekommt
  den Hinweis auf `git fetch --unshallow`. Für `varies` sucht es den ersten Commit mit
  der Version und vergleicht `core/` und `modules/` per `git diff --name-only` mit dem
  gewählten (R9).
- Kit-Validator: Policy `union` in der Core-Tabelle ⇔ Markerzeile in der Quelldatei.
- Tests in `tests/template-sync/sync.sh` (Gruppe `sync`) unter dash und bash, mit
  System-awk und mawk; je Fall eine Fixture, die vor dem Fix rot ist. Das Rot wird mit
  dem Stand vor dem Teilschritt gezeigt und steht im Verlauf.
- Skill-Änderungen über `/add-skill`.
- Version: in die unveröffentlichte 3.12.0; der CHANGELOG-Eintrag wächst je Teilschritt,
  Template-Änderungen unter `### Template`. Wird 3.12.0 vorher veröffentlicht (nur auf
  deine Anweisung), wird es 3.13.0.
- Verworfen (Gründe in den Entscheidungen der Spezifikation): Umzug deterministisch je
  Hunk; nur die Listen vereinigen; die Merge-Art als Option von `merge` oder als
  Begleitdatei im Render; `conflict` mit leerer Basis.
- Erkennung (Frameworks, Sprachen, Werkzeuge): nichts Neues. Neu sind der Befehl
  `result-check`, die Klasse bzw. der Zustand `never-had`, die Policy `union` und der
  Marker `# template:union`; keine Endpunkte, keine Config, keine Abhängigkeiten.

### F-071a — Vereinigung und Ergebnis-Prüfung im Skript

- `merge` nach R1 bis R3, neuer Befehl `result-check` nach R4; Kopf und `usage`.
- Template: MANIFEST (§ Policies `union`, § Markers, Core-managed files, § Base snapshot
  Punkt Merge); Markerzeile mit kurzer Erklärung in `core/.gitignore`,
  `core/.gitattributes`, `core/privacy-allowlist.txt` und `core/license-policy.txt` —
  geprüft, dass Render, Privacy-Lint und Lizenz-Check die Zeile als Kommentar übergehen.
- Kit-Validator: Policy `union` ⇔ Markerzeile.
- Tests: die Beispiele und Gegenbeispiele aus R2 bis R4, EC-1 bis EC-3, EC-5 bis EC-7.
- CHANGELOG 3.12.0 mit `### Template`.
- Für sich lauffähig: Der Skill zeigt `two-way` weiter mit Diff; das Ergebnis einer
  Liste behält jetzt die Projektzeilen.
- Erfüllt AC-1, AC-2, AC-3 und den Skript- und Vertragsteil von AC-8.

### F-071b — Umzug und Verlust-Anzeige in update-conventions

- update-conventions (über `/add-skill`): Grundsatz mit der Ausnahme für den Vorschlag;
  Schritt 5 — eigener Punkt für `two-way`: Liste (Ergebnis behält die Projektzeilen,
  Check bestätigt) und sonst die Wahl Umzug nach R5 / übernehmen mit `lost`-Zeilen nach
  R6 / diesmal nicht / dauerhaft ablehnen; Schritt 9 nennt den Umzug wie übernehmen;
  Schritt 10 (`extends` nach dem Umzug, Zeile freiwillig).
- choose-stack: Verweis auf Schritt 5 prüfen, nur bei Bedarf ändern.
- Template: Zeile `/update-conventions` in `HOW-TO-CODE-WITH-CLAUDE.md`; README-Zeile des
  Kits, falls die Checkliste von add-skill sie verlangt.
- CHANGELOG ergänzt (`### Template`).
- Erfüllt AC-4 und den Doku-Teil von AC-8.

### F-071c — Migration: Registry, never-had, Basis aus der Historie, Probe

- `load_registry` nach R7, `never-had` in `merge` und `status` nach R8,
  `base-from-history` nach R9; Kopf und `usage`.
- Tests: Beispiele und Gegenbeispiele aus R7 bis R9, EC-9 und EC-10; für
  `base-from-history` ein Fixture-Repo mit zwei Template-Ständen einer Version, ein
  flacher Klon und ein Ordner ohne Git.
- update-conventions (über `/add-skill`): A3 neu geordnet (Registry vor Basis und
  Merge), Verweise auf A3-Schritte im Skill; A3 Schritt 1 (`YEAR`), Schritt 3 (R9, die
  `.gitignore` bei (b)); A2 Schritte 4, 5 und 9 sowie Modus `status` für `never-had`.
- CHANGELOG ergänzt.
- Probe AC-9: die Befehlsfolge des Skills an einem Testprojekt im Scratchpad, A3 (b) und
  A3 (a), dazu ein zweiter Lauf mit Template-Ergänzung an der `.gitignore`.
- Erfüllt AC-5, AC-6, AC-7 und AC-9.

## Verlauf

### F-071a — fertig 2026-12-03

- **Umgesetzt:**
  - `template-sync.sh merge` erkennt eine Liste an der Markerzeile `# template:union` im
    Render (`is_union`). Ohne Basis hängt `union_two_way` an die Template-Fassung die
    Zeilen, die das Projekt öfter hat, als Block nach einer Leerzeile (R2). Mit Basis
    löst `git merge-file --union` einen Konflikt ohne `keep`-Zeile: Klasse `merged`, das
    dritte Feld zählt die Konflikte (R3).
  - `template-sync.sh result-check PROJECT SOLL OUT TARGET` (R4) zählt die nicht leeren
    Zeilen der drei normalisierten Fassungen in einem awk-Lauf und meldet `lost`,
    `declined` und `foreign` in der Reihenfolge ihrer Datei, dann `total`.
  - Template: Markerzeile mit Erklärzeile in `core/.gitignore` und `core/.gitattributes`
    (oben) sowie in `core/privacy-allowlist.txt` und `core/license-policy.txt` (am Ende
    des Kopfkommentars); MANIFEST § Policies (`union`), § Markers, Core-managed files und
    § Base snapshot, Punkt Merge. Render, Privacy-Lint und Lizenz-Check übergehen die
    Zeile als Kommentar (Probe mit dem Modul ts-node; Gruppen privacy und license grün).
  - Kit-Validator `check_union_markers`: Policy `union` ⇔ Markerzeile; eine Moduldatei
    mit Marker ist ein Fund. Gegenprobe an einer Kopie mit allen drei Fehlern.
  - Tests in `tests/template-sync/sync.sh`, Abschnitte „merge: lists“ und
    „result-check“; gegen den Stand vor dem Schritt 32 Fehlschläge je Kombination aus
    Shell und awk, danach `just check-all` grün.
- **Entscheidungen:**
  - Der Marker steht in `.gitignore` und `.gitattributes` oben, in den beiden
    Textdateien am Ende des Kopfkommentars, damit deren Erklärtext vorne bleibt.
  - Ein vereinigter Konflikt behält seine Zahl im dritten Feld, obwohl die Klasse
    `merged` ist: So sieht der Skill, dass beide Seiten zusammengelegt wurden.
  - AC-8 bleibt bis F-071b offen: Skript- und Vertragsteil sind belegt (MANIFEST, die
    vier Template-Dateien, Kopf und `usage`, Validator, `just check-all` und
    `just version-rule` grün); die Zeile in `HOW-TO-CODE-WITH-CLAUDE.md` kommt mit
    F-071b.
- **Abweichung vom Plan:** Der Validator prüft zusätzlich, dass keine Moduldatei den
  Marker trägt; das MANIFEST sagt dazu „and only there“.
- **Funde:**
  - `defer` probt den nächsten Merge ohne Vereinigung. Bei einer Liste kann es deshalb
    ein Zurückstellen verweigern, das der echte Merge schaffen würde — vorsichtig und
    ohne Verlust, die Meldung nennt den Ausweg „ganze Datei“. Nicht geändert.
  - Unabhängiges Review: keine Befunde.

### F-071b — fertig 2026-12-03

- **Umgesetzt:**
  - update-conventions Schritt 5: eigener Punkt für `two-way`, vor jeder Wahl
    `result-check` und der Diff. Eine Liste behält ihre Projektzeilen (übernehmen,
    diesmal nicht, dauerhaft ablehnen). Sonst gibt es **auf das Template umziehen** (R5):
    Claude schreibt den Vorschlag, `result-check` prüft ihn, jede `lost`- und
    `foreign`-Zeile wird mit Grund bestätigt, `declined`-Zeilen werden genannt. Wer das
    Template allein übernimmt, sieht vorher die `lost`-Zeilen (R6). Der Punkt `merged`
    nennt die vereinigten Konflikte einer Liste.
  - Grundsatz: Claude schreibt in zwei Fällen selbst eine Fassung nach `<tmp>` — die
    Auflösung eines Konflikts und den Umzug-Vorschlag, den `result-check` prüft.
    Schritte 9 und 10: Eine umgezogene Datei bekommt den Render als Basis und zählt
    danach als `extends`.
  - Zeile `/update-conventions` in `HOW-TO-CODE-WITH-CLAUDE.md` des Templates, die
    Beschreibung des Skills, die README-Zeile des Kits und CHANGELOG 3.12.0.
  - Probe im Scratchpad an einer `ci.yml` mit eigenem Job `deploy`: „übernehmen“ meldet
    fünf `lost`-Zeilen; der Umzug-Vorschlag behält den Job und meldet nur noch die
    `on:`-Zeile, die das Template anders setzt.
- **Entscheidungen:**
  - Der Vorschlag beginnt bei der Datei aus `<tmp>/out/<Ziel>`, die schon den
    Slot-Inhalt des Projekts trägt (EC-4).
  - AC-8 bleibt bis F-071c offen: Die Doku zu `never-had` kommt dort mit dem Skript-Teil.
- **Abweichung vom Plan:**
  - Der Vorschlag entsteht in `<tmp>/umzug/<Ziel>` und kommt erst nach der Annahme nach
    `<tmp>/out/<Ziel>`; R5 nennt `<tmp>/out`. So bleibt das Template-Ergebnis für
    „übernehmen“ stehen, wenn der Nutzer den Vorschlag verwirft.
  - A3 Variante (b) schon hier statt in F-071c korrigiert: Der Satz, die
    Template-`.gitignore` ersetze die des Projekts ganz, stimmt seit F-071a nicht mehr.
  - Dazu die Beschreibung des Skills und die README-Zeile (Checkliste von add-skill).
    choose-stack bleibt unverändert: Es trifft die Entscheidungen aus Schritt 5 und
    kopiert aus `<tmp>/out`, wohin der angenommene Vorschlag kommt.
- **Funde:**
  - Unabhängiges Review: ein Befund — der Ort des Vorschlags weicht vom Wortlaut von R5
    ab; am Text bestätigt und als Abweichung vom Plan festgehalten.

### F-071c — fertig 2026-12-03

- **Umgesetzt:**
  - `load_registry` warnt auf stderr, wenn die Registry Tabellenzeilen außerhalb von
    `## Files` und `## Rules` hat (R7) — damit `status`, `changed`, `merge` und `zones`.
  - `never-had` (R8): Mit `--base` fragen `merge` und `status` in einem
    Git-Arbeitsbaum `git log` nach dem Pfad, wörtlich (`:(literal)`) und relativ zum
    Projektordner; ein Repo ohne Commit hatte nie eine Datei. `merge` legt das Ergebnis
    wie bei `new` an.
  - `base-from-history` (R9): ohne Checkout der Klonbefehl mit der `homepage` der
    `plugin.json` neben dem Skript; fehlt die Version in einem flachen Klon, `git fetch
    --unshallow`. `varies` je Datei unter `core/` und `modules/`, die sich zwischen dem
    ersten Stand mit der Version und dem gewählten unterscheidet; der erste Stand ist
    der Elter des ältesten Template-Commits, wenn die Version dort schon galt.
  - update-conventions (über `/add-skill`): A3 in der Reihenfolge Antworten, Registry,
    Basis; Schritt 1 nennt `YEAR`; Schritt 3 empfiehlt (a) bei Stempel, nennt die
    Folgen von (b) und erklärt Stempel vor 1.0.0, Format 1, `MODULE` der Version,
    vollen Klon und `varies`. `never-had` in A2 Schritten 5 und 9, im Modus `status` und
    in A3; die Verweise auf A3-Schritte sind nachgezogen.
  - MANIFEST § Base snapshot, Punkt Migration; Kopf des Skripts, README-Zeile und
    CHANGELOG 3.12.0.
  - Tests in `tests/template-sync/sync.sh` für R7 bis R9, EC-9 und EC-10, mit einer
    kleinen Kit-Historie für fünf Versionsfälle und einem flachen Klon; gegen den Stand
    vor dem Schritt 15 Fehlschläge je Kombination aus Shell und awk, ohne `:(literal)`
    scheitert der Fall mit dem Glob-Zeichen. `just check-all` grün.
  - Probe AC-9 im Scratchpad, (b): Warnung vor dem Überführen, keine danach;
    `.gitignore` vereinigt mit `total 0 0 0`; Umzug von `SECURITY.md` `total 0 0 0`,
    von `ci.yml` `total 1 0 2` — die vom Template ersetzte `on:`-Zeile und `runs-on:`
    und `steps:` des zweiten Jobs, je mit Grund zu bestätigen; `status` danach
    `extends` für alle drei; ein zweiter Lauf mit einer Template-Ergänzung am Ende der
    `.gitignore` meldet `merged` mit einem vereinigten Konflikt. (a) mit Basis 3.0.0:
    vor dem Überführen der Registry `justfile` `conflict` samt Warnung, danach `kept`;
    `lefthook.yml` `never-had`, das gelöschte ADR-Template `missing`, in `merge` wie in
    `status`.
- **Entscheidungen:**
  - `foreign` bleibt wie in R4: öfter als im Projekt und öfter als im Template. In der
    Probe hatte ich die Grenze auf beide zusammen gelegt, weil ein zweiter Job
    `runs-on:` und `steps:` braucht; das unabhängige Review zeigte, dass dann ein
    Vorschlag mit doppelten gemeinsamen Zeilen `total 0 0 0` ergäbe. Entscheidung des
    Nutzers nach Empfehlung: zurück zu R4, die zweite Kopie wird mit Grund bestätigt.
    Belegt mit den Fällen „a second copy of a line both sides bring is foreign“ und „the
    template with the whole project file behind it doubles lines“.
  - Die Warnung kommt aus `load_registry`, damit sie jeden Befehl erreicht, der die
    Files-Tabelle liest; sie meldet auch eine leere Alt-Tabelle, die entfernt gehört.
  - Ohne Commit gilt jede fehlende Datei als `never-had`; außerhalb von Git bleibt
    `missing`.
- **Abweichung vom Plan:** Die README-Zeile ist dazugekommen (Checkliste von add-skill).
  A3 sagt zusätzlich, was bei einem `MODULE` zu tun ist, das es in der Basis-Version
  nicht gab (eine Kopie der Antworten in `<tmp>` für den Basis-Render).
- **Funde:**
  - Unabhängiges Review, zwei Befunde: (1) die geänderte `foreign`-Grenze — am Code
    bestätigt und nach Entscheidung des Nutzers zurückgenommen, die gleichen Stellen in
    Kopf, Kommentar, Skill und CHANGELOG mit; (2) der Kommentar über `compare_line`
    nannte `never-had` nicht — behoben.
