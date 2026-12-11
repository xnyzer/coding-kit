---
id: F-115
title: Eigenschafts-Fragmente im Abgleich von update-conventions anbieten
type: feature
status: IN-PROGRESS
size: M
created: 2026-12-11
done:
depends-on:
superseded-by:
---

# F-115 — Eigenschafts-Fragmente im Abgleich von update-conventions anbieten

## Erfassung

**Problem:** update-conventions schlägt Katalog-Fragmente nur über Signale vor
(`detect`). Fragmente mit Eigenschafts-Trigger (`*characteristic:*`, heute
`audit-logging`, mit F-105 `cryptography`) erreichen Bestandsprojekte deshalb nie über
den Abgleich, sondern nur, wenn prep-step bei einer passenden Aufgabe darauf stößt oder
choose-stack ein Modul einbaut oder wechselt — bei gleichem Modul stoppt choose-stack.
F-017 hat update-conventions dabei nicht betrachtet.

**Ziel:** Als Maintainer eines Bestandsprojekts möchte ich, dass der Abgleich mich nach
den Eigenschaften noch nicht entschiedener Eigenschafts-Fragmente fragt, damit Regeln
wie `cryptography` mein Projekt erreichen, ohne dass ich den Katalog selbst verfolge.

**Lösungsskizze:**
- `detect` meldet im vollen Lauf je Eigenschafts-Fragment Zustand und Eigenschaft;
  update-conventions stellt bei `open` die Eigenschaft als Ja/Nein-Frage, Default nein.
- Ja → Eintrag in `FRAGMENTS`, Anhängen wie bei Signal-Fragmenten samt Begleithandlung;
  dauerhaft nein → Rules-Zeile `fragment:NAME` mit Grund; diesmal nicht → nichts
  speichern.
- Gefragt wird in jedem Lauf bis zur Entscheidung, wie bei Signal-Fragmenten.
- Der Modus `status` meldet offene Eigenschafts-Fragmente nur.

**Abhängigkeiten:** keine. Berührt F-105 (Fragment `cryptography`, Satz in §8) und F-082
(Bedienung von update-conventions).

**Noch zu analysieren:** Geklärt am 2026-12-11 — siehe Spezifikation (Alternativen,
Entscheidungen, Nicht-Ziele).

## Spezifikation

**Abnahmekriterien:**

- [x] AC-1 — Gegeben ein Projekt und das Template, wenn `template-sync.sh detect` ohne
  `--changed` und ohne Signal-Argumente läuft, dann gibt es je Eigenschafts-Fragment des
  Katalogs eine Zeile `characteristic<TAB>NAME<TAB>ZUSTAND<TAB>EIGENSCHAFT`: `covered`,
  wenn sein Marker im Slot steht oder das Modul der Antworten es deklariert; `declined`,
  wenn die Rules-Tabelle `fragment:NAME` hat; sonst `open`. EIGENSCHAFT ist der Text
  hinter `*characteristic:*`. Negativfall: Mit `--changed` oder mit Signal-Argumenten
  gibt es keine solche Zeile, und für ein Eigenschafts-Fragment nie eine Zeile
  `fragment`. — belegt: Tests im Abschnitt „characteristic fragments“ von
  `tests/template-sync/detect.sh` (`covered` mit Wortlaut, `declined`, zweimal `open`,
  keine Zeile mit `--changed` und mit Signal-Argumenten) und „characteristics after the
  hits, before the tools“, per Sabotage bewiesen; „characteristic triggers are never
  detected“ grün; `just check`.
- [ ] AC-2 — Gegeben eine Zeile `characteristic … open`, wenn update-conventions die
  Erkennung (A2 Schritt 2) durchläuft, dann stellt es die Eigenschaft als Ja/Nein-Frage
  (Default nein): Ja → das Fragment kommt in `FRAGMENTS` und wird angehängt wie ein
  Signal-Fragment, samt Begleithandlung; dauerhaft nein → Rules-Zeile `fragment:NAME`
  mit Grund; diesmal nicht → nichts gespeichert, der nächste Lauf fragt wieder. Jede
  Entscheidung steht als Zeile im Protokoll des Laufs. Negativfall: Zu `covered` und
  `declined` kommt keine Frage.
- [ ] AC-3 — Gegeben eine Rules-Zeile `fragment:NAME` für ein Eigenschafts-Fragment, wenn
  die Registry-Revision (A2 Schritt 10) läuft, dann bietet sie die Zeile nicht zum
  Austragen an, solange `detect` das Fragment als `declined` meldet; sie listet sie nur
  („noch gültig?“).
- [ ] AC-4 — Gegeben der Modus `status`, wenn offene Eigenschafts-Fragmente da sind, dann
  nennt der Bericht sie mit ihrer Eigenschaft und schreibt nichts.
- [ ] AC-5 — Gegeben die Doku, dann beschreibt MANIFEST § Detection die neue Zeilenart,
  der Katalog sagt, dass update-conventions die Eigenschaft fragt, Kernregel §8 nennt
  `/update-conventions` als Weg zum Fragment, und der Abschnitt 3.16.0 im CHANGELOG
  widerspricht dem nicht mehr. Negativfall: Die Version bleibt 3.16.0, `just version-rule`
  ist grün.

**Randfälle:**

- EC-1 — Das Projekt hat keine Antworten-Datei → `covered` zählt nur nach dem Slot, wie
  bei Signal-Fragmenten.
- EC-2 — Die `CODING-STANDARDS.md` hat keinen Fragment-Slot → alle Eigenschafts-Fragmente
  sind `open`; update-conventions meldet sie nur, angehängt wird nichts (wie bei
  Signal-Fragmenten ohne Slot).
- EC-3 — Ein Eigenschafts-Fragment steht mit Override-Zeile im Slot → `covered`; die
  Override-Zeile schützt es weiter.
- EC-4 — Mit `alle` → die Frage kommt je Projekt.
- EC-5 — Das Template entfernt ein Eigenschafts-Fragment → keine Zeile mehr; eine
  verbliebene Rules-Zeile bietet die Revision zum Austragen an.

**Nicht-Ziele:**

- choose-stack nutzt die neuen Zeilen nicht; es fragt Eigenschaften weiter selbst, beim
  Einbau oder Wechsel eines Moduls.
- compare-template und step-done nennen offene Eigenschafts-Fragmente nicht.
- Keine Frage nur für Katalogzeilen, die seit dem Stempel neu sind (Entscheidung unten).

**Tests:**

- AC-1: Checks in `tests/template-sync/detect.sh` — je ein Eigenschafts-Fragment
  `covered` (Marker im Slot), `declined` (Rules-Zeile) und `open`, mit dem Text der
  Eigenschaft; keine Zeile mit `--changed` und mit Signal-Argumenten; der bestehende
  Check „characteristic triggers are never detected“ bleibt grün.
- AC-2, AC-4: manuell — der Diff von `update-conventions/SKILL.md` gegen die Kriterien.
- AC-3: der Check `declined` aus AC-1 und manuell der Wortlaut von A2 Schritt 10.
- AC-5: `just check` (Validator), `just version-rule --since origin/main`, grep.

**Einbettung:**

- Berührt: `template-sync.sh` (`detect`, Kopfkommentar), `tests/template-sync/detect.sh`,
  `update-conventions/SKILL.md` (Erkennung, Modus `status`, Beschreibung im Kopfblock),
  MANIFEST § Detection, den Katalog in `modules/standards/README.md`, Kernregel §8,
  CHANGELOG 3.16.0, ggf. README und `HOW-TO-CODE-WITH-CLAUDE.md`, wo sie update-conventions
  beschreiben. Skill-Änderungen laufen nach `docs/skill-authoring.md` über `/add-skill`.
- choose-stack liest `detect` im vollen Lauf und nennt `declined`-Zeilen als frühere
  Entscheidungen — eine abgelehnte Eigenschaft nennt es dann mit; seine eigene Frage nach
  Eigenschaften bleibt. propose-to-template wertet nur `tool … unknown` aus. Geprüft am
  Text beider Skills.
- F-082 (Bedienung von update-conventions): Der Abgleich bekommt höchstens so viele neue
  Fragen, wie Eigenschafts-Fragmente offen sind — heute zwei, und nur bis entschieden.

**Alternativen:**

- Nur im Skill-Text, ohne Skript: update-conventions liest Katalog, Slot und Rules selbst
  — nicht deterministisch, ohne Tests, und die Registry-Revision bräuchte eine Ausnahme.
  Verworfen.
- Nur Katalogzeilen, die seit dem Stempel neu sind: weniger Fragen, aber
  `audit-logging` und jedes „diesmal nicht“ kämen nie wieder. Verworfen.

**Offene Fragen:** keine.

**Entscheidungen:**

- 2026-12-11 — `detect` liefert den Zustand der Eigenschafts-Fragmente (Zustände
  `covered`, `declined`, `open`), nur im vollen Lauf; update-conventions fragt nur bei
  `open`.
- 2026-12-11 — Gefragt wird in jedem Lauf bis zur Entscheidung, wie bei
  Signal-Fragmenten.
- 2026-12-11 — F-115 teilt die unveröffentlichte Version 3.16.0 mit F-105; §8 und
  CHANGELOG nennen den Abgleich als Weg zum Fragment.
- 2026-12-11 — Der Zustand heißt `open`, nicht `missing`: Ein Signal zeigt einen Bedarf,
  eine Eigenschaft ist eine Frage.

## Plan

**Größe:** M — rund 8–10 Dateien und unter 200 Zeilen; ein Skript mit Tests und ein
Skill, den jedes Projekt im Abgleich durchläuft, dazu Doku an vier Stellen; die
Unsicherheit ist nach der Prüfung am Code klein.

**Ansatz:** `detect` lernt eine vierte Zeilenart `characteristic` — aus dem Katalog,
dem Slot und der Rules-Tabelle, die es schon liest —, nur im vollen Lauf.
update-conventions wertet sie in der Erkennung aus wie eine Fragment-Zeile, mit einer
Ja/Nein-Frage vor dem Anhängen. Die Registry-Revision bleibt unverändert: Eine
abgelehnte Eigenschaft meldet `detect` jetzt als `declined`. Verworfen: die Logik nur im
Skill-Text und die Frage nur für neue Katalogzeilen (siehe Spezifikation, Alternativen).

### F-115a — `detect` meldet Eigenschafts-Fragmente

- `template-sync.sh`: `detect` gibt im vollen Lauf je Eigenschafts-Fragment eine Zeile
  `characteristic` aus (Zustand aus Slot, Modul-Deklaration und Rules-Tabelle; Text der
  Eigenschaft aus dem Katalog), nach den Fragment-Zeilen und vor den Tool-Zeilen;
  Kopfkommentar nachziehen.
- MANIFEST § Detection: die Zeilenart und ihre drei Zustände.
- Tests in `tests/template-sync/detect.sh`: `covered`, `declined`, `open`, keine Zeile
  mit `--changed` und mit Signal-Argumenten; per Sabotage bewiesen.
- CHANGELOG 3.16.0: ein Punkt für das Skript.
- Erfüllt AC-1 und die Grundlage von AC-3.

### F-115b — update-conventions fragt nach offenen Eigenschaften

- `update-conventions/SKILL.md`: Erkennung (A2 Schritt 2) mit Frage, Anhängen,
  dauerhaft nein und diesmal nicht samt Protokollzeile; Modus `status` meldet nur;
  Beschreibung im Kopfblock. Nach `docs/skill-authoring.md`.
- Katalog in `modules/standards/README.md` und Kernregel §8 nennen den Abgleich als Weg
  zum Fragment; CHANGELOG 3.16.0 berichtigt und ergänzt; README und
  `HOW-TO-CODE-WITH-CLAUDE.md`, wo sie update-conventions beschreiben.
- Erfüllt AC-2, AC-3, AC-4 und AC-5.

**Erkennung:** entfällt — keine neuen Frameworks, Dependencies, Sprachen oder
Toolchains. **Neue Endpunkte, Config, Dependencies:** keine.

## Verlauf

### F-115a — fertig 2026-12-11

**Umgesetzt:** `template-sync.sh detect` gibt im vollen Lauf je Eigenschafts-Fragment
eine Zeile `characteristic` aus — Name, Zustand (`covered` aus Slot oder Modul,
`declined` aus der Rules-Tabelle, sonst `open`) und der Wortlaut der Eigenschaft aus dem
Katalog; die neue Funktion nutzt die Listen, die `detect` schon hat. Die Zeilen stehen
nach den Treffern und vor den Tools; mit `--changed` oder eigenen Signalen fehlen sie.
`compare` übernimmt sie nicht in seine Befunde. MANIFEST § Detection beschreibt die
Zeilenart, CHANGELOG 3.16.0 das Skript. Tests in `tests/template-sync/detect.sh` und
`compare.sh`, je per Sabotage bewiesen.

**Entscheidungen:**
- Der MANIFEST nennt `/update-conventions` als den Skill, der bei `open` fragt, und hält
  fest, dass `compare` die Zeilen nicht als Befund führt — eine offene Eigenschaft ist
  eine Frage, keine Abweichung.

**Abweichung vom Plan:**
- Die bestehende Prüfung „fresh docs-only: no hit at all“ verlangt jetzt „keine Zeile
  außer `characteristic`“: Ein frischer docs-only-Render hat die beiden
  Eigenschafts-Zeilen.
- `compare` ist dazugekommen: Es ruft `detect` im vollen Lauf auf und hätte die Zeilen
  sonst als Befunde gemeldet.

**Funde:** Das unabhängige Review fand zwei Befunde, beide behoben — `compare`
übernahm die neuen Zeilen als Befunde, gegen das Nicht-Ziel; der MANIFEST nannte den
fragenden Skill nicht. Keine neuen Aufgaben.
