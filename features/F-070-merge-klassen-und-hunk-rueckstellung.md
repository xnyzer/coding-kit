---
id: F-070
title: Merge-Klassen korrigieren und einzelne Hunks zurückstellen
type: fix
status: DONE
size: L
created: 2026-11-22
done: 2026-12-03
depends-on:
superseded-by:
---

# F-070 — Merge-Klassen korrigieren und einzelne Hunks zurückstellen

## Erfassung

**Problem:** `merge` nennt einen sauberen Dreiwege-Merge `caught-up`, sobald das
Ergebnis dem Template gleicht, auch wenn die Projektdatei davon abweicht. Der Skill
übernimmt `caught-up` ohne Diff und trägt die Registry-Zeile aus. So kam eine
zurückgestellte Template-Zeile ungesehen ins Projekt. Ausgelöst wurde das, weil sich
nur ganze Dateien zurückstellen lassen, keine einzelnen Hunks.

**Ziel:**
- **Ist:**
  - `caught-up` wird nach `git merge-file` vergeben, ohne Vergleich mit dem Projekt.
  - Zurückstellen geht nur je Datei. Der Ausweg „Basis der Datei alt halten“ verfälscht
    `status` (+32/−6 statt einer Zeile). Außerdem meldet dann kein Lauf mehr Änderungen an
    Fragmenten ohne alte Basis.
  - `deviates` trennt Ergänzung nicht von Ersetzung. In einem Projekt enthielten fünf
    von sechs abweichenden Dateien das ganze Template und dazu eigene Zeilen, und für
    jede wurde eine Registry-Zeile angeboten.
- **Soll:** `caught-up` gibt es nur, wenn Projekt und Template gleich sind. Einzelne
  Hunks lassen sich zurückstellen und kommen im nächsten Lauf wieder. Reine Ergänzungen
  sind als solche erkennbar.
- **Reproduzieren:** ein Projekt, das einen Teil einer Template-Änderung schon hat →
  `merge` meldet `caught-up`, das Ergebnis enthält aber auch den Rest.

**Lösungsskizze:**
- `caught-up` nur bei Projekt = Template, sonst `merged`. Der Skill bekommt die Regel: Wo
  Projekt und Ergebnis verschieden sind, wird nie ohne Diff übernommen.
- Zurückstellen je Hunk: Die Basis wird der neue Stand ohne die zurückgestellten Hunks;
  Datum, Grund und Hunk-Text liegen in `<ziel>.deferred` unter `.claude/template-base/`.
  Der nächste Merge bietet sie von selbst wieder an.
- Eine Klasse `extends`, wenn der Diff Basis → Projekt nur aus hinzugefügten Zeilen
  besteht. Eine Registry-Zeile ist dafür freiwillig. Der Skill sagt klar, dass eine
  Registry-Zeile keine Datei ändert, sondern nur dokumentiert.
- Verworfen:
  - eine Registry-Art `defer`. Die Registry hält dauerhafte Entscheidungen, eine
    Rückstellung ist vorübergehend;
  - eine eigene Basis für den Fragment-Slot (Entscheidungen in der Spezifikation).

**Abhängigkeiten:** keine. Nah an F-071, denn der Umzug auf das Template erzeugt genau den
Zustand `extends`. Baut auf dem erledigten F-041 auf.

**Noch zu analysieren:**
- Das Format der Datei mit den zurückgestellten Hunks.
- Wie `status` und der Backstop von step-done zurückgestellte Hunks zählen.
- Ob `extends` eine eigene Klasse wird oder ein Merkmal von `deviates`.

## Spezifikation

Grundlage ist der Code-Stand vom 2026-12-03 (3.12.0, unveröffentlicht):
- `merge` vergibt `caught-up` an zwei Stellen: wenn Projekt und Template gleich sind und
  die Basis abweicht, und wenn `git merge-file` sauber läuft und das Ergebnis dem
  Template gleicht. Im zweiten Fall weicht das Projekt vom Template ab. Nachgestellt am
  2026-12-03: Basis `a b c`, Projekt `a X c`, Template `a X c d` → `caught-up`, Ergebnis
  `a X c d`.
- update-conventions Schritt 5 übernimmt `caught-up` ohne Diff. Bei `kept` zeigt er nur,
  wo das Projekt gewonnen hat; die übrigen Template-Änderungen kommen ohne Diff mit.
- Zurückstellen geht nur je Datei („diesmal nicht“: kein Snapshot, die alte Basis bleibt).
- `status` und `changed` kennen `unchanged`, `deviates` und `missing`. Eine Datei, die nur
  Zeilen hinzufügt, ist `deviates` und bekommt in Schritt 10 und im Backstop von
  step-done eine Registry-Zeile angeboten.
- `zones` liest die Basis eines Fragments nur für die Zählung bei `override`.
- choose-stack trifft die Entscheidungen von update-conventions Schritt 5 und setzt den
  Snapshot selbst; choose-license übernimmt nur die Ziele, die an der Lizenz hängen.

### Regeln

**R1 — caught-up.** `merge` meldet `caught-up` nur, wenn Projekt und Template gleich sind
und die Basis abweicht (verglichen nach der Normalisierung wie heute: Zeilenenden, letzte
Zeile, Slot). Läuft `git merge-file` sauber und gleicht das Ergebnis dem Template,
während das Projekt abweicht, heißt die Klasse `merged`.
- Beispiel: Basis `a b c`, Projekt `a X c`, Template `a X c d` → `merged`, Ergebnis
  `a X c d`.
- Gegenbeispiele: Basis `a b c`, Projekt und Template `a X c` → `caught-up`. Ohne Basis
  und gleich → `identical` (wie heute).

**R2 — Nie ohne Diff.** Weicht das Ergebnis vom Projekt ab, übernimmt update-conventions
es erst, nachdem der Diff Projekt → Ergebnis gezeigt wurde — bei jeder Klasse, auch bei
`kept` (dort zusätzlich, wo das Projekt gewonnen hat). `caught-up` und `project-only`
haben nichts zu übernehmen. Die Regel steht als Grundsatz im Skill.

**R3 — Hunks.** Ein Hunk ist ein zusammenhängender Änderungsblock des Diffs Projekt →
Ergebnis, so geschnitten wie `git diff -U0`. `template-sync.sh hunks` listet die Hunks
eines Ziels nummeriert und zeigt sie; `defer` nimmt dieselbe Nummerierung.
- Beispiel: Das Ergebnis bringt oben eine neue Zeile und weiter unten eine geänderte →
  zwei Hunks.
- Gegenbeispiel: zwei geänderte Nachbarzeilen → ein Hunk.

**R4 — Zurückstellen.** `template-sync.sh defer` stellt Hunks eines Ziels mit Grund
zurück. Es schreibt nur in das Merge-Verzeichnis: das Ergebnis ohne diese Hunks
(`OUT/<ziel>`), die vorbereitete Basis — den Render ohne diese Hunks — und die
Einträge für `<ziel>.deferred`. Den Snapshot schreibt es nicht.
- Angeboten wird es bei jeder Klasse mit Basis, deren Ergebnis vom Projekt abweicht:
  `template-only`, `merged`, `kept` und `conflict` nach der gewählten Auflösung (sie
  steht dann in `OUT/<ziel>`).
- Verweigert, ohne etwas zu schreiben: ein Ziel ohne Basis (`two-way`, `new`), eine
  unbekannte Hunk-Nummer, ein leerer Grund oder einer mit Tab oder Zeilenumbruch, ein
  zweiter Aufruf für dasselbe Ziel im selben Merge-Verzeichnis, und ein Hunk, der sich
  nicht sauber aus dem Render nehmen lässt, weil er an eine eigene Änderung des Projekts
  grenzt. Die Meldung nennt den Grund bzw. den Hunk.
- Beispiel: Basis `a b c`, Projekt `a b c X`, Template `z a B c`. Ergebnis
  `z a B c X`, Hunk 1 `+z`, Hunk 2 `b` → `B`. Hunk 1 zurückgestellt → Ergebnis
  `a B c X`, vorbereitete Basis `a B c`.
- Gegenbeispiel: alle Hunks übernommen → kein Eintrag; die Basis wird der Render.

**R5 — Snapshot.** `snapshot --deferred OUT` setzt für ein Ziel mit vorbereiteter Basis
diese Basis und `<ziel>.deferred`. Jedes andere Ziel bekommt wie heute den Render als
Basis und verliert ein altes `<ziel>.deferred`; ein `removed`-Ziel verliert beides.
„Diesmal nicht“ für die ganze Datei ändert wie heute nichts, auch nicht an
`<ziel>.deferred`.

**R6 — Wiederkehr.** Weil die Basis die zurückgestellten Hunks nicht enthält, sieht der
nächste Merge sie als Template-Änderung und bietet sie wieder an, und `status` und
`changed` zählen sie nicht als Abweichung. `merge`, `status` und `changed` melden als
fünftes Feld die Zahl der zurückgestellten Hunks des Ziels (`-` ohne). update-conventions
zeigt beim erneuten Angebot Datum und Grund aus `<ziel>.deferred`.
- Beispiel: nach R4, Template unverändert → `merge` meldet `merged` mit 1 im fünften
  Feld, Ergebnis `z a B c X`; `status` meldet `extends +1 -0` (die eigene Zeile `X`).
- Gegenbeispiel: Das Template nimmt die zurückgestellte Änderung zurück → der Merge
  bietet nichts an; der nächste Snapshot entfernt `<ziel>.deferred`.

**R7 — Datei `<ziel>.deferred`.** Sie liegt neben der Basis in `.claude/template-base/`.
Je Hunk ein Eintrag: eine Kopfzeile `## <JJJJ-MM-TT> — <Grund>`, darunter der Hunk im
Unified-Format. Wird ein Hunk mit gleichem Text erneut zurückgestellt, bleibt das Datum
der ersten Rückstellung, der Grund ist der neue. Generiert wie der ganze Ordner, nie von
Hand bearbeitet.

**R8 — extends.** `status` und `changed` melden `extends`, wenn der Diff Basis → Projekt
nur hinzugefügte Zeilen hat (nach derselben Normalisierung wie `deviates`). Eine
geänderte oder gelöschte Zeile bleibt `deviates`.
- Für `extends` ist eine Registry-Zeile freiwillig: update-conventions Schritt 10 und
  der Backstop von step-done nennen die Datei mit Zählung und bieten die Zeile an, ohne
  sie als unregistrierte Abweichung zu führen. `deviates` ohne Zeile bleibt wie heute.
- Beispiel: Basis `a b`, Projekt `a b P` → `extends +1 -0`.
- Gegenbeispiele: Projekt `a B` → `deviates +1 -1`; Projekt `a` → `deviates +0 -1`.

**R9 — Was eine Registry-Zeile bewirkt.** Wo ein Skill eine Registry-Zeile anbietet
(update-conventions Schritte 5 und 10, step-done 1b), sagt er dazu: Eine Zeile mit
leerer Art oder `adapt` ändert keine Datei und nicht den Merge, sie dokumentiert nur den
Grund; `keep` lässt das Projekt bei Konflikten gewinnen, `skip` nimmt die Datei aus dem
Abgleich.

### Abnahmekriterien

- [x] AC-1 — Gegeben das Beispiel aus R1, wenn `merge` läuft, dann meldet es `merged`
  mit dem Ergebnis `a X c d`. Negativ: Die Gegenbeispiele bleiben `caught-up` bzw.
  `identical`. — belegt: Fälle „project has part of the template change: merged“ und
  „part of the change: result brings the rest“, Gegenbeispiele „same change on both
  sides: caught-up“ und „no base, equal: identical“ in `tests/template-sync/sync.sh`,
  Gruppe `sync` grün; die Nachstellung vom 2026-12-03 meldet jetzt `merged`.
- [x] AC-2 — Gegeben update-conventions Schritt 5, dann verlangt der Text für jede
  Klasse, deren Ergebnis vom Projekt abweicht, den Diff Projekt → Ergebnis vor dem
  Übernehmen, auch für `kept`; `caught-up` hat nichts mehr zu übernehmen; jedes Angebot
  einer Registry-Zeile sagt, was sie bewirkt (R9). Negativ: Keine Stelle in
  update-conventions oder choose-stack übernimmt ein abweichendes Ergebnis ohne Diff. —
  belegt: Text von update-conventions (Grundsatz „Nie ohne Diff“, Schritt 5 mit Diff bzw.
  Inhalt bei jeder Klasse, auch nach dem Zurückstellen, Absatz zu Registry-Zeilen, Schritt
  10); jede Übernahmestelle per Suche geprüft; choose-stack trifft die Entscheidungen aus
  Schritt 5; unabhängige Reviews von F-070a und F-070c.
- [x] AC-3 — Gegeben das Beispiel aus R4, wenn `hunks` und danach `defer` für Hunk 1
  laufen, dann listet `hunks` zwei Hunks, und `defer` schreibt Ergebnis, vorbereitete
  Basis und Eintrag wie dort. Negativ: Jeder Verweigerungsfall aus R4 endet mit Fehler
  und lässt das Merge-Verzeichnis unverändert. — belegt: Fälle „hunks: numbered, with
  lines of the project around them“, „hunks: two changed neighbouring lines are one
  hunk“, „defer: a line per hunk“, „defer: the result without the hunk“, „defer: the
  prepared base is the render without the hunk“ und „defer: an entry with date, reason
  and hunk“; die Verweigerungen von „defer: an unknown hunk number“ bis „defer: a hunk
  next to a change of the project“ und „defer: refusals leave the merge directory as it
  was“ in `tests/template-sync/sync.sh`, Gruppe `sync` grün; die Meldung jeder
  Verweigerung unter dash und bash nachgesehen.
- [x] AC-4 — Gegeben ein vorbereitetes `defer`, wenn `snapshot --deferred` läuft, dann
  liegen Basis und `<ziel>.deferred` wie in R5 und R7 im Snapshot; ein erneutes
  Zurückstellen desselben Hunks behält das erste Datum. Negativ: Ein Ziel ohne
  Rückstellung verliert ein altes `<ziel>.deferred`, ein `removed`-Ziel beides. —
  belegt: Fälle „snapshot --deferred: listing“, „… the prepared base“, „… the entries“,
  „defer again: the first date stays“, „snapshot --deferred: a target without deferral
  gets the render“ samt „… and loses its old entries“ und „snapshot: a target no longer
  rendered“ samt Basis und Einträgen in `tests/template-sync/sync.sh`.
- [x] AC-5 — Gegeben ein Projekt nach AC-4 und unverändertes Template, wenn `merge` und
  `status` laufen, dann bietet der Merge genau den zurückgestellten Hunk wieder an und
  meldet die Zahl im fünften Feld, und `status` meldet nur die eigene Änderung des
  Projekts. Negativ: Nimmt das Template die Änderung zurück, bietet der Merge nichts an.
  — belegt: Fälle „merge: the deferred hunk comes back, counted“, „merge: the result has
  the deferred hunk again“, „status: only the project's own line counts“ und „merge:
  nothing offered when the template takes the change back“ in
  `tests/template-sync/sync.sh`.
- [x] AC-6 — Gegeben die Beispiele aus R8, dann melden `status` und `changed` `extends`
  bzw. `deviates` wie dort; update-conventions Schritt 10 und step-done 1b bieten für
  `extends` die Zeile nur freiwillig an. Negativ: Die Gegenbeispiele bleiben `deviates`
  und werden wie heute als unregistriert gemeldet. — belegt: Fälle „status: lines only
  added: extends, with diffstat“, „status: a changed line: deviates“, „status: a deleted
  line: deviates“ und „changed: touched managed file, lines only added: extends“ in
  `tests/template-sync/sync.sh`; Texte in update-conventions Schritt 10 und step-done 1b.
- [x] AC-7 — Gegeben der Vertrag, dann beschreiben MANIFEST (§ Base snapshot,
  § Deviation registry), der Kopf des Skripts, `.claude/README.md` und
  `HOW-TO-CODE-WITH-CLAUDE.md` des Templates das neue `caught-up`, `extends`, das
  Zurückstellen und `<ziel>.deferred`, und choose-stack setzt den Snapshot mit
  `--deferred`. `just check-all` und `just version-rule` sind grün. — belegt: MANIFEST
  § Base snapshot (Basis ohne zurückgestellte Hunks, `<target>.deferred`, `extends`) und
  § Deviation registry (`extends`, R9); Kopf von `template-sync.sh` (`caught-up`,
  `extends`, `hunks`, `defer`, `snapshot --deferred`); `.claude/README.md` und
  `HOW-TO-CODE-WITH-CLAUDE.md` des Templates; choose-stack Schritt 4; `just check-all`
  Exit 0 und `just version-rule --since origin/main` grün.
- [x] AC-8 — Gegeben ein Testprojekt im Scratchpad mit Basis, eigener Ergänzung und einer
  Template-Änderung aus zwei Hunks, wenn die Befehlsfolge aus update-conventions läuft
  und ein Hunk zurückgestellt wird, dann kommt im zweiten Lauf genau dieser Hunk mit
  Datum und Grund wieder, und `status` meldet die Ergänzung als `extends`. — belegt: Probe
  vom 2026-12-03 an einer `.gitignore` (eigene Zeile `coverage/`, Template-Änderung aus
  einer Kopfzeile und `.env.*`): Lauf 1 stellt die Kopfzeile zurück, `status` meldet
  `extends +1 -0` mit einem zurückgestellten Hunk; Lauf 2 bietet genau die Kopfzeile mit
  Datum und Grund wieder an; nach dem Übernehmen setzt `snapshot` den Render, und der
  Eintrag ist weg.

### Randfälle

- EC-1 — Ein Hunk grenzt an eine eigene Änderung des Projekts → `defer` verweigert und
  nennt den Hunk; der Skill bietet Übernehmen oder für die ganze Datei „diesmal nicht“.
- EC-2 — Alle Hunks zurückgestellt → Das Projekt bleibt unverändert, die Basis ist der
  Render ohne alle Hunks; anders als bei „diesmal nicht“ stehen Datum und Grund fest.
- EC-3 — Das Template ändert die zurückgestellte Stelle erneut → Der Merge bietet die
  neue Fassung an; der alte Eintrag erscheint als Hinweis.
- EC-4 — Der Nutzer übernimmt einen zurückgestellten Hunk zwischendurch von Hand →
  `changed` meldet die Datei als Abweichung mit der Zahl zurückgestellter Hunks. Der
  Backstop von step-done zeigt dazu den Eintrag; entspricht die Abweichung ihm, bietet er
  keine Registry-Zeile an. Der nächste Abgleich sieht auf beiden Seiten dieselbe
  Änderung, und der Snapshot räumt den Eintrag auf.
- EC-5 — Eine Datei mit zurückgestellten Hunks wird ganz „diesmal nicht“ → Basis und
  `<ziel>.deferred` bleiben.
- EC-6 — Das Ziel fällt aus dem Template (`removed`) → Basis und `<ziel>.deferred`
  werden entfernt.
- EC-7 — Hunks im Fragment-Slot gibt es nicht: Der Slot zählt beim Merge nicht, und die
  vorbereitete Basis bekommt den Slot des Renders.
- EC-8 — Migration A3 (a) mit `--base`: `defer` nimmt die Basis wie `merge` per
  `--base`; Schritt 9 setzt die vorbereitete Basis wie sonst.
- EC-9 — Projekt mit CRLF-Zeilenenden → Hunks und Ergebnis normalisiert wie beim Merge
  (LF).

### Nicht-Ziele

- Kein Zurückstellen bei `two-way` und keine Merge-Art „Vereinigung“ → F-071.
- Keine eigene Basis für den Fragment-Slot (Entscheidung 2026-12-03).
- Kein Zurückstellen in Zonen und Fragmenten: Dort gilt je Block schon „diesmal nicht“.
- Keine Registry-Art `defer` (in der Erfassung verworfen).
- Kein Aufspüren von Zeilen, die frühere Läufe über `caught-up` ungesehen übernommen
  haben → F-092 (vollständiger Vergleich mit dem Template).
- choose-license bekommt kein Zurückstellen: Die Lizenz-Ziele wechseln ganz.

### Tests

- AC-1, AC-3, AC-4, AC-5 und der Skript-Teil von AC-6: Fälle in
  `tests/template-sync/sync.sh` (unter dash und bash, System-awk und mawk); je Fall vor
  dem Fix rot, das Rot steht im Verlauf.
- AC-2, der Skill-Teil von AC-6 und AC-7: Review der Texte; `just check-all` und
  `just version-rule` grün.
- AC-8: manuell — die Befehlsfolge aus dem Skill-Text an einem Testprojekt im
  Scratchpad; Ausgaben im Verlauf.

### Einbettung

- `template-sync.sh`: `merge` (R1, fünftes Feld), `status` und `changed` (`extends`,
  fünftes Feld), neue Befehle `hunks` und `defer`, `snapshot --deferred`; Kopf und
  `usage`.
- update-conventions: Grundsatz R2; Schritte 4 (Tabelle), 5 (Klassen, Zurückstellen,
  R9), 9 (`--deferred`), 10 (`extends`, R9), Modus `status` (zurückgestellte Hunks
  berichten), A3 Schritt 2 (Basis bei Variante (a)).
- step-done 1b: `extends`, fünftes Feld, EC-4, R9.
- choose-stack Schritt 4: `snapshot --deferred <tmp>/out`. choose-license bleibt.
- new-project Schritt 5 bleibt richtig: Das Konkretisieren entfernt den
  `template:adapt`-Marker, die Datei bleibt `deviates`.
- Template: MANIFEST § Base snapshot (Inhalt der Basis, `<target>.deferred`) und
  § Deviation registry (`extends`, R9); `core/.claude/README.md` (Abschnitt
  `template-base/`), `core/HOW-TO-CODE-WITH-CLAUDE.md` (Zeile `/update-conventions`).
  Template-Inhalt ändert sich → CHANGELOG mit `### Template`.
- Version: in die unveröffentlichte 3.12.0, falls sie bis zum Bau nicht veröffentlicht
  ist, sonst 3.13.0.
- F-071 baut auf `extends` auf (der Umzug auf das Template erzeugt genau diesen Zustand);
  die Reihenfolge F-070 → F-071 passt.
- Stützt das Ziel „Bestandsprojekte aktuell halten, ohne ihre eigenen Anpassungen zu
  verlieren“; kein Widerspruch zu den Nicht-Zielen. Das Kit hat keinen ADR-Ordner; die
  Regel zur Basis gehört in den Vertrag (MANIFEST).

### Offene Fragen

- keine

### Entscheidungen

- 2026-12-03 — Zurückstellen über die Basis: Sie ist der Render ohne die
  zurückgestellten Hunks, `<ziel>.deferred` dient nur der Anzeige. Verworfen wurde die
  Skizze mit voller Basis und einem Patch, den `merge`, `status`, `changed` und `zones`
  bei jedem Lauf rückwärts anwenden müssten. Am Beispiel aus R4 durchgerechnet: Basis,
  Wiederkehr und `status` stimmen.
- 2026-12-03 — Zurückstellen bei allen Klassen mit Basis, deren Ergebnis vom Projekt
  abweicht, `conflict` nach der Auflösung; nicht bei `two-way` (→ F-071).
- 2026-12-03 — `extends` ist ein eigener Zustand in `status` und `changed`, kein Merkmal
  von `deviates`.
- 2026-12-03 — Keine eigene Basis für den Fragment-Slot (Punkt der Skizze gestrichen):
  `zones` liest die Fragment-Basis nur für die Zählung bei `override`; das Problem kam
  vom Ausweg „Basis alt halten“, der mit dem Zurückstellen je Hunk wegfällt.
- 2026-12-03 — Der bisherige `caught-up`-Fall mit abweichendem Projekt wird schlicht
  `merged`, ohne eigenen Hinweis: Nach dem Übernehmen meldet `status` `unchanged`, und
  Schritt 10 bietet das Austragen der Zeile ohnehin an. Bleibt ein Hunk zurückgestellt,
  bleibt die Zeile zu Recht.
- 2026-12-03 — Hunks folgen dem Schnitt von `git diff -U0`, damit Anzeige und `defer`
  dieselbe Nummerierung haben.

## Plan

**Größe:** L — berührt den Vertrag mit den Projekten (MANIFEST, eine neue Dateiart im
Basis-Ordner), das Skript, drei Skills und die Template-Doku; bis zur Spezifikation
waren mehrere Fragen offen.

**Ansatz:**
- `merge`: Der zweite `caught-up`-Zweig entfällt; ein sauberer Dreiwege-Merge heißt
  immer `merged` (R1).
- `status` und `changed`: Die Zählung, die es heute schon gibt (`+a -d`), entscheidet
  zwischen `extends` (keine gelöschte Zeile) und `deviates` (R8). Das fünfte Feld (R6)
  zählt die Kopfzeilen in `<ziel>.deferred`; eine Hilfsfunktion dient `merge`, `status`
  und `changed`.
- `hunks` und `defer` arbeiten auf denselben Fassungen wie der Merge (normalisiert, Slot
  ausgeblendet), daher gibt es im Slot keine Hunks (EC-7). Den Diff erzeugt `git diff
  --no-index -U0` mit festen Optionen (ohne Farbe, ohne externes Diff-Programm, fester
  Algorithmus), damit Einstellungen des Nutzers die Nummerierung nicht ändern. Ein
  awk-Lauf nummeriert die Hunks; ein zweiter wendet die gewählten auf das Projekt an.
- `defer` rechnet die vorbereitete Basis so wie am Beispiel erprobt: `git merge-file`
  mit dem Render als eigener Seite, dem Ergebnis als Basis und dem Ergebnis ohne die
  zurückgestellten Hunks als anderer Seite; danach kommt der Slot des Renders zurück.
  Meldet `git merge-file` einen Konflikt, prüft `defer` die Hunks einzeln und nennt den
  ersten, der an eine Projektänderung grenzt (EC-1). Alles wird geprüft, bevor etwas
  geschrieben wird. Die Dateien landen unter `OUT/.deferred/`, nach dem Muster von
  `OUT/.zones/` bei `zones`.
- `snapshot --deferred OUT` nimmt die vorbereitete Basis, wo es eine gibt, und räumt
  sonst ein altes `<ziel>.deferred` weg (R5).
- Skills: update-conventions bekommt den Grundsatz R2 und in Schritt 5 einen
  gemeinsamen Entscheidungsblock für alle Klassen mit Diff — übernehmen, Hunks
  zurückstellen (Nummern und Grund), diesmal nicht, dauerhaft ablehnen. choose-stack
  übernimmt ihn über seinen Verweis auf Schritt 5 und setzt den Snapshot mit
  `--deferred`.
- Tests in `tests/template-sync/sync.sh` (Gruppe `sync`), unter dash und bash, mit
  System-awk und mawk; je Fall eine Fixture, die vor dem Fix rot ist. Das Rot wird mit
  dem Stand vor dem Teilschritt gezeigt und steht im Verlauf.
- Version: F-070 kommt in die unveröffentlichte 3.12.0; der CHANGELOG-Eintrag wächst je
  Teilschritt, Template-Änderungen unter `### Template`. Wird 3.12.0 vorher
  veröffentlicht (nur auf deine Anweisung), wird es 3.13.0.
- Verworfen:
  - Skizze mit voller Basis und Patch (Entscheidungen in der Spezifikation);
  - Hunks per `git apply` mit einem gefilterten Patch — ohne Kontextzeilen braucht
    `git apply` Sonderoptionen und verschiebt Hunks bei Abweichungen still; das
    awk-Anwenden der `-U0`-Hunks auf das Projekt ist eindeutig;
  - der Skill schneidet die Hunks selbst aus dem Ergebnis — der Skill führt keine
    Dateien zusammen, und Anzeige und Rechnung bräuchten dieselbe Nummerierung.
- Erkennung (Frameworks, Sprachen, Werkzeuge): nichts Neues. Neu sind die Befehle
  `hunks` und `defer`, die Option `snapshot --deferred` und die Projektdatei
  `.claude/template-base/<ziel>.deferred`; keine Endpunkte, keine Config, keine
  Abhängigkeiten.

### F-070a — Merge-Klasse und extends

- `merge` nach R1; `status` und `changed` mit `extends` nach R8; Kopf des Skripts.
- Tests: das Beispiel und die Gegenbeispiele aus R1 und R8.
- update-conventions (über `/add-skill`): Grundsatz R2; Schritt 5 — `caught-up` ohne
  Übernahme, `kept` mit Diff Projekt → Ergebnis, R9 beim dauerhaften Ablehnen;
  Schritt 10 — `extends` freiwillig, R9; Modus `status`.
- step-done 1b: `extends` freiwillig, R9.
- MANIFEST § Deviation registry (`extends`, R9).
- CHANGELOG 3.12.0 mit `### Template`.
- Erfüllt AC-1, AC-2 (ohne das Zurückstellen) und AC-6.

### F-070b — Hunks zurückstellen im Skript

- Neue Befehle `hunks` und `defer` (R3, R4, R7), `snapshot --deferred` (R5), fünftes
  Feld in `merge`, `status` und `changed` (R6); Kopf und `usage`.
- Tests: die Beispiele aus R3 bis R7, jeder Verweigerungsfall aus R4, EC-1, EC-2, EC-5,
  EC-6, EC-7, EC-8 und EC-9.
- Die Skills lesen weiter die Felder 1 bis 4, das fünfte stört sie nicht; ohne
  Skill-Anbindung bleibt der Ablauf wie nach F-070a.
- CHANGELOG ergänzt.
- Erfüllt AC-3, AC-4 und AC-5.

### F-070c — Zurückstellen in den Skills, Vertrag und Probe

- update-conventions (über `/add-skill`): Schritt 4 (fünftes Feld, Einträge zeigen),
  Schritt 5 (Hunks zurückstellen bei `template-only`, `merged`, `kept` und `conflict`
  nach der Auflösung; die Auflösung erst nach `<tmp>/out/<ziel>` schreiben), Schritt 9
  (`snapshot --deferred <tmp>/out`), Modus `status` (zurückgestellte Hunks berichten),
  A3 Schritt 2 (Variante (a)), Kontext-Recovery (ist `<tmp>` weg, Rückstellungen neu
  wählen).
- step-done 1b: fünftes Feld und EC-4.
- choose-stack Schritt 4: `snapshot --deferred <tmp>/out`.
- MANIFEST § Base snapshot; Template `core/.claude/README.md` (Abschnitt
  `template-base/`) und `core/HOW-TO-CODE-WITH-CLAUDE.md` (Zeile `/update-conventions`).
- CHANGELOG ergänzt (`### Template`).
- Probe AC-8: die Befehlsfolge des Skills an einem Testprojekt im Scratchpad, zwei Läufe.
- Erfüllt AC-7, AC-8 und den Rest von AC-2.

## Verlauf

### F-070a — fertig 2026-12-03

- **Umgesetzt:**
  - `template-sync.sh merge`: Ein sauberer Dreiwege-Merge heißt immer `merged`;
    `caught-up` bleibt für Projekt = Template bei abweichender Basis (R1). Der Kopf des
    Skripts beschreibt beide Klassen neu.
  - `template-sync.sh status` und `changed` (`compare_line`): `extends`, wenn die
    Zählung keine gelöschte und mindestens eine hinzugefügte Zeile hat, sonst
    `deviates` (R8). Ein Unterschied, den git nicht zählen kann (binär), bleibt
    `deviates`.
  - update-conventions: Grundsatz „Nie ohne Diff“ (R2). Schritt 5 erklärt, was eine
    Registry-Zeile bewirkt (R9), nennt bei `merged` den Rest-Fall, zeigt bei `kept` und
    bei `conflict` nach der Auflösung den Diff Projekt → Ergebnis, bei `new` und
    `missing` den Inhalt; `caught-up` übernimmt nichts, `project-only` verweist auf
    Schritt 10. Schritt 6 zeigt ein neues Fragment vor dem Anhängen. Schritt 10 trennt
    `extends` (Zeile freiwillig) von `deviates`, der Modus `status` ebenso.
  - step-done 1b: `extends` ohne Zeile wird genannt, die Zeile ist freiwillig; `missing`
    bietet eine `skip`-Zeile oder das Zurücknehmen der Löschung an; beim Anbieten einer
    Zeile sagt der Skill, was sie bewirkt (R9).
  - MANIFEST § Base snapshot (Punkt Deviation) und § Deviation registry; CHANGELOG
    3.12.0 mit `### Template` und einem Punkt unter „Nach dem Abgleich“.
  - Tests in `tests/template-sync/sync.sh`: Teil einer Template-Änderung → `merged` mit
    Ergebnis; ergänzte, geänderte und gelöschte Zeilen in `status`; eine gelöschte Datei
    in `changed`; die bisherigen Fälle mit reiner Ergänzung erwarten `extends`. Gegen den
    Stand vor dem Schritt 18 Fehlschläge (6 je Kombination aus Shell und awk), danach
    `just check` grün.
- **Entscheidungen:**
  - `kept` bietet neben „übernehmen“ auch „diesmal nicht“ an: Mit dem Diff ist es eine
    echte Entscheidung.
  - Dauerhaft abgelehnt wird eine Template-Änderung durch den Snapshot, nicht durch die
    Registry-Zeile; das steht jetzt in update-conventions und im MANIFEST.
  - Die aufgelöste Fassung eines Konflikts kommt vor dem Übernehmen nach
    `<tmp>/out/<Ziel>`, damit der Diff sie zeigen kann.
  - AC-2 bleibt bis F-070c offen: Der Teil ohne Zurückstellen ist belegt (Schritte 5
    und 6 in update-conventions, jede Übernahmestelle geprüft); das Zurückstellen kommt
    dort erst mit F-070c dazu.
- **Abweichung vom Plan:** Im MANIFEST zusätzlich § Base snapshot, Punkt Deviation, statt
  erst in F-070c. Die README bleibt unverändert, ihre Zeilen zu update-conventions und
  step-done stimmen weiter.
- **Funde:**
  - Behoben nach dem unabhängigen Review: `conflict`, `new` und `missing` in Schritt 5
    sowie ein neues Fragment in Schritt 6 übernahmen ohne Diff bzw. ohne gezeigten
    Inhalt; R2 gilt jetzt auch dort.
  - Behoben, vorhandener Fehler: Der Backstop von step-done überging eine gelöschte
    managed Datei (`missing`); belegt mit dem Fall „changed: deleted managed file:
    missing“.

### F-070b — fertig 2026-12-03

- **Umgesetzt:**
  - `template-sync.sh hunks PROJECT OUT TARGET` (R3): nummeriert die Hunks des Diffs
    Projekt → Merge-Ergebnis, beide wie beim Merge normalisiert und ohne Slot-Inhalt,
    und zeigt je Hunk zwei Zeilen des Projekts davor und danach. Den Diff schreibt
    `hunk_diff` mit festen Optionen; das awk-Programm `AWK_HUNKS` liest ihn und
    nummeriert, wendet gewählte Hunks an oder schreibt die Einträge.
  - `template-sync.sh defer [--base DIR] [--snapshot DIR] PROJECT SOLL OUT TARGET REASON
    N…` (R4, R7): Das neue Ergebnis ist das Projekt mit allen anderen Hunks, die
    vorbereitete Basis entsteht per `git merge-file` aus Render, Ergebnis und neuem
    Ergebnis, danach kommt der Slot des Renders hinein. Je Hunk ein Eintrag
    `## <Datum> — <Grund>` mit dem Hunk; ein früherer Eintrag mit gleichen Zeilen gibt
    sein Datum weiter. `defer` prüft alles, bevor es nach `OUT/` und `OUT/.deferred/`
    schreibt.
  - `snapshot --deferred OUT` (R5); beim Setzen des Renders und beim Entfernen eines
    Ziels räumt `snapshot` ein altes `<ziel>.deferred` mit weg.
  - Fünftes Feld in `merge`, `status` und `changed` (R6) über `deferred_count`.
  - Tests in `tests/template-sync/sync.sh` für R3 bis R7, jeden Verweigerungsfall aus
    R4, EC-1, EC-2, EC-5 bis EC-9 und die Git-Einstellungen des Nutzers; gegen den Stand
    vor dem Schritt 171 Fehlschläge (57 je Kombination aus Shell und awk). Die 17
    exakten Zeilenvergleiche der Merge-Tests haben das fünfte Feld bekommen.
- **Entscheidungen:**
  - `defer` prüft zusätzlich, dass der nächste Merge mit der neuen Basis das Ergebnis
    genau wiederherstellt, und verweigert sonst. So hält die Zusage aus R6 in jedem
    Fall.
  - Für ein vorbereitetes Ziel meldet `snapshot` die Zeile `deferred`. Auch
    `snapshot-edited` und `unignored` haben ein fünftes Feld (`-`), damit jede Zeile
    gleich viele Felder hat.
  - Der Grund darf kein Steuerzeichen enthalten, nicht nur keinen Tab und Zeilenumbruch,
    und geht über `ENVIRON` an awk, damit awk keine Escape-Folgen auswertet. Eine doppelt
    genannte Hunk-Nummer zählt einmal; `--deferred` mit `--seeds` wird abgelehnt.
  - Der Diff für die Hunks hat feste Optionen: myers, Einrückungs-Heuristik, keine
    Farbe, kein externes Diff-Programm, kein textconv, kein Zusammenlegen naher Hunks;
    `GIT_DIFF_OPTS` wird für den Aufruf geleert. Liefert `git diff` trotzdem
    Kontextzeilen, verweigert das Skript.
- **Abweichung vom Plan:** keine.
- **Funde:**
  - Behoben nach dem unabhängigen Review: `GIT_DIFF_OPTS=--unified=N` hat Vorrang vor
    `-U0` und ließ `defer` Zeilen aus dem Ergebnis verlieren, ohne dass die Prüfung
    anschlug; ein textconv-Treiber aus den Git-Attributen hätte umgewandelten Text ins
    Ergebnis geschrieben. Belegt mit den Fällen „git setup: …“, vor der Korrektur 12
    Fehlschläge. `diffstat` ist nicht betroffen: `--numstat` zählt auch mit einem
    textconv-Treiber gleich, und Kontextzeilen zählt es nicht.

### F-070c — fertig 2026-12-03

- **Umgesetzt:**
  - update-conventions: Schritt 4 zeigt die Einträge zurückgestellter Hunks, auch als
    Hinweis, wenn das Template die Stelle erneut geändert hat. Schritt 5 bietet „Hunks
    zurückstellen“ bei `template-only`, `merged`, `kept` und `conflict` nach der
    Auflösung an (`hunks`, `defer`, Diff vor dem Übernehmen, Verweigerung erklärt).
    Schritt 9 setzt den Snapshot mit `--deferred`. Dazu Modus `status`, A3 Schritt 2
    (`defer --base`, kein Zurückstellen bei `two-way`) und die Kontext-Recovery.
  - step-done 1b: zeigt die Einträge neben der Abweichung; ein von Hand übernommener
    zurückgestellter Hunk bekommt keine Registry-Zeile (EC-4).
  - choose-stack Schritt 4: `snapshot --deferred <tmp>/out`.
  - Template: MANIFEST § Base snapshot (Basis ohne zurückgestellte Hunks,
    `<target>.deferred`), `.claude/README.md` (Abschnitt `template-base/`) und die Zeile
    `/update-conventions` in `HOW-TO-CODE-WITH-CLAUDE.md`. CHANGELOG 3.12.0 und die
    README-Zeile des Kits.
  - Probe AC-8 mit zwei Läufen im Scratchpad (siehe Abnahmekriterium).
- **Entscheidungen:**
  - Der Grund steht im Befehl in einfachen Anführungszeichen; ein Apostroph darin wird
    `'\''`.
  - Anders wählen heißt neu mergen. Im neuen Verzeichnis werden die Rückstellungen aller
    Ziele dieses Laufs neu getroffen, weil Schritt 9 die vorbereiteten Basen nur aus
    einem Verzeichnis nimmt.
- **Abweichung vom Plan:** Die README-Zeile des Kits zu update-conventions ist
  dazugekommen (Checkliste von add-skill). Die HOW-TO-Zeile nennt zusätzlich den Diff vor
  jeder Übernahme und dass reine Ergänzungen keine Registry-Zeile brauchen.
- **Funde:**
  - Behoben nach dem unabhängigen Review: „Anders wählen“ sagte nichts über die
    Rückstellungen der anderen Ziele; Schritt 4 ließ den Fall aus EC-3 weg; step-done
    zeigte die Einträge nicht (EC-4); der CHANGELOG schrieb der HOW-TO-Zeile die Dateien
    `<file>.deferred` zu; die Klammer „Teil G: ab G1“ in der Kontext-Recovery stand an
    der falschen Stelle.
  - Behoben, vorhandener Fehler: „übernehmen heißt dorthin kopieren“ in Schritt 5 nannte
    die falsche Richtung; jetzt „von dort ins Projekt“. choose-stack war schon richtig.
