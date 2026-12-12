---
id: F-118
title: Satzreste in der Ausgabe von just --list beheben
type: fix
status: DONE
size: S
created: 2026-12-12
done: 2026-12-12
depends-on:
superseded-by:
---

# F-118 — Satzreste in der Ausgabe von just --list beheben

## Erfassung

**Problem:** `just --list` zeigt je Rezept nur die letzte Kommentarzeile darüber. Im
justfile des Core und der Module go, python und ts-node steht dort bei `bump-tools` und
`license-check` ein Satzrest, etwa „lines becomes one line.“ Wer die Liste liest, erfährt
nicht, was das Rezept tut.

**Ziel:** Ist: `just --list` in einem Projekt mit einem dieser justfiles zeigt Satzreste.
Soll: Jede Zeile der Liste sagt, was das Rezept tut. Am Verhalten der Rezepte ändert sich
nichts.

**Lösungsskizze:**
- Je Rezept die Zusammenfassung in die letzte Kommentarzeile, die Einzelheiten davor, wie
  im Modul rust seit F-104a; dazu derselbe Hinweis am Anfang der Datei.
- Dasselbe im justfile des Kits, das an vier Stellen denselben Fehler hat.
- Der Validator meldet künftig einen Satzrest über einem Rezept.

**Abhängigkeiten:** keine. Vorbild ist F-104 (Modul rust).

## Spezifikation

**Abnahmekriterien:**

- [x] AC-1 — Gegeben ein Projekt mit dem justfile des Core oder eines der Module go,
  python, ts-node und rust, wenn `just --list` läuft, dann sagt jede Zeile mit Kommentar in
  einem eigenständigen Text, was das Rezept tut; dasselbe gilt im Kit-Repo. Negativfall: An
  den Rezepten selbst ändert sich keine Zeile.
  — belegt: `just --list` für Core, go, python, ts-node, rust und das Kit gelesen; im
  Diff der justfiles stehen nur Kommentarzeilen.
- [x] AC-2 — Gegeben ein justfile des Templates oder das des Kits, in dem die letzte
  Kommentarzeile über einem Rezept einen Satz fortsetzt, wenn `just check` im Kit läuft,
  dann meldet der Validator Datei und Rezept. Negativfall: Ein Rezept mit einer Zeile
  Kommentar, ohne Kommentar oder mit einem Attribut dazwischen (`[positional-arguments]`)
  ist kein Fund.
  — belegt: Die Prüfung meldet alle 18 alten Fassungen und keine der heutigen; 13
  Grenzfälle (neun ohne, vier mit Fund) verhalten sich wie verlangt.
- [x] AC-3 — Gegeben die Versionsregel, dann nennt der CHANGELOG-Abschnitt 3.18.0 unter
  `### Template` alle Module statt nur rust; `just version-rule --since origin/main` und
  `just check` sind grün.
  — belegt: CHANGELOG 3.18.0; `just version-rule --since origin/main` und
  `just check-all` grün.

**Randfälle:**

- EC-1 — Ein Projekt hat einen dieser Kommentare selbst geändert → der Abgleich zeigt einen
  Konflikt in Kommentarzeilen; am Verhalten ändert keine der beiden Seiten etwas.

**Nicht-Ziele:**

- Dieselbe Prüfung in Projekten: Ihre eigenen Rezepte gehören ihnen.
- Das Attribut `[doc('…')]` statt der Reihenfolge: Es bräuchte je Rezept einen zweiten Text.

**Tests:**

- AC-1: `just --list` in fünf gerenderten Projekten und im Kit gelesen; der Diff enthält nur
  Kommentarzeilen.
- AC-2: Sabotage — je eine alte Fassung zurückgesetzt macht `just check` rot.
- AC-3: `just version-rule --since origin/main`, `just check`.

**Einbettung:** Berührt die justfiles von Core, go, python und ts-node, das justfile des
Kits, `scripts/validate.py` und den CHANGELOG. F-119 ändert danach im Modul go einen
anderen Kommentar (`format`).

**Offene Fragen:** keine.

**Entscheidungen:**

- 2026-12-12 — Das justfile des Kits kommt dazu: Es hat denselben Fehler an vier Stellen.
- 2026-12-12 — Der Validator prüft die Regel. Grund: Der Fehler stand an 17 Stellen und fiel
  beim Schreiben nicht auf.

## Plan

**Größe:** S — sieben Dateien, aber nur Kommentarzeilen und eine kleine Prüfung; die Lösung
ist im Modul rust erprobt.

**Ansatz:**

- In den vier justfiles des Templates steht bei `bump-tools` und `license-check` die
  Zusammenfassung in der letzten Kommentarzeile, mit denselben Worten wie im Modul rust; die
  Einzelheiten stehen davor. Der Hinweis darauf kommt an den Anfang jeder Datei.
- Im justfile des Kits dasselbe bei `check`, `test`, `release-notes` und `publish-release`.
- `scripts/validate.py`: eine Prüfung über alle justfiles des Templates und das des Kits.
  Die letzte Kommentarzeile über einem Rezept beginnt mit einem Großbuchstaben, und die
  Zeile davor endet mit einem Satzzeichen.
- CHANGELOG 3.18.0: Der Punkt zu `just --list` nennt alle Module.
- Erfüllt AC-1 bis AC-3.

**Erkennung:** entfällt — keine neuen Frameworks, Dependencies, Sprachen oder Toolchains.
**Neue Endpunkte, Config, Dependencies:** keine.

## Verlauf

### F-118 — fertig 2026-12-12

**Umgesetzt:** In den justfiles von Core, go, python und ts-node und in dem des Kits steht
die Zusammenfassung eines Rezepts in der letzten Kommentarzeile, die Einzelheiten davor; ein
Hinweis am Anfang jeder Datei erklärt es. `check_recipe_summaries` in `scripts/validate.py`
meldet einen mehrzeiligen Kommentar, dessen letzte Zeile einen Satz fortsetzt.

**Entscheidungen:** keine neuen.

**Abweichung vom Plan:** Der Großbuchstabe ist keine Pflicht: Gemeldet wird nur ein
Kleinbuchstabe am Anfang, und nur bei mehrzeiligen Kommentaren. Eine leere Trennzeile gilt
als Satzende.

**Funde:** Es waren 18 Stellen, nicht 17; `setup` im Modul rust fehlte in der Zählung. Das
unabhängige Review fand zwei Punkte, beide am Code bestätigt und behoben: Die Prüfung war
strenger als AC-2.
