---
id: F-106
title: Modell und Effort des unabhängigen Reviewers festlegen
type: change
status: PLANNED
size: M
created: 2026-12-08
done:
depends-on:
superseded-by:
---

# F-106 — Modell und Effort des unabhängigen Reviewers festlegen

## Erfassung

**Problem:** Der Reviewer-Agent von step-done läuft auf dem Modell des Haupt-Chats, weil
seine Definition kein Modell nennt. Läuft der Chat auf dem teuersten Modell (Fable),
kostet jedes Review doppelt so viel wie mit Opus, ohne dass belegt ist, dass es mehr
findet. Den Effort übernimmt der Agent bei einem anderen Modell als dem des Chats nicht;
dann gilt der Standard des Modells, und der liegt für ein Review eher zu niedrig.

**Ziel:** Der Reviewer läuft auf einem festen Modell mit festem Effort, unabhängig vom
Modell des Haupt-Chats — so günstig wie möglich, ohne dass er mehr übersieht. Gleich
bleiben sein Auftrag, seine Werkzeuge (nur lesen), genau ein Lauf je Schritt und die
Nachprüfung jedes Befunds durch step-done.

**Lösungsskizze:**
- Vorab ein Vergleich an drei zurückgebauten Schritten (Shell-Skript, Skill-Text,
  Template) mit bekannten Funden: Fable, Opus und Sonnet auf `xhigh`, dazu `high` für
  das gewählte Modell und `max` für Sonnet bei knapper Lücke (Spezifikation AC-1,
  AC-2). Verglichen werden Treffer, Fehlalarme und Kosten je Lauf.
- Das Ergebnis kommt als `model` (Kurzname) und `effort` in den Kopfblock des
  Reviewers; step-done startet ihn ohne eigene Angabe.
- Die Zeile zu `model` und `effort` in `docs/skill-authoring.md` nachziehen: für den
  Reviewer entschieden, mit Grund; für Skills bleibt es bei F-046.
- Dokumentieren, wie ein Nutzer abweicht: Effort über `CLAUDE_CODE_EFFORT_LEVEL`, das
  Modell nur für alle Agenten zusammen (`CLAUDE_CODE_SUBAGENT_MODEL` mit
  `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1`).
- Die Messwerte als Ausgangsdaten in F-046 übernehmen; dort auch nachtragen, dass
  Cache-Lesen bei Sonnet 5.5 inzwischen halb so viel kostet wie bei Opus 5.5.
- Verworfen: das Modell abhängig vom Haupt-Chat wählen (nur bei Fable auf Opus wechseln) —
  eine Regel mehr im Skill, und das Ergebnis des Reviews hinge davon ab, womit gebaut
  wurde.

**Abhängigkeiten:** keine; die Messung fließt in F-046 ein.

**Noch zu analysieren:**
- Wer Sonnet im Haupt-Chat nutzt, bekommt mit Opus einen teureren Reviewer als bisher —
  bewusst so (stärkeres Modell prüft), aber in der Doku nennen.
- Wie viele Diffs und welche Arten (Skill-Text, Shell-Skript, Template) der Vergleich
  braucht, damit er etwas aussagt, ohne teuer zu werden.

## Spezifikation

Grundlage, geprüft am 2026-12-09 am Code und in der Doku von Claude Code (Subagents,
Model configuration, Umgebungsvariablen, CLI) und der Preisliste der API:
- `agents/reviewer.md` nennt weder `model` noch `effort`. step-done startet ihn ohne
  Angabe dazu, sagt das aber nicht ausdrücklich; compare-template sagt es für
  deviation-analyst. Validator und `docs/skill-authoring.md` § Plugin-Agents kennen
  beide Felder.
- Modell, Vorrang: Angabe beim Aufruf, dann `model` im Kopfblock, dann
  `CLAUDE_CODE_SUBAGENT_MODEL`, dann das Modell des Haupt-Chats.
  `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` setzt die Variable gegen Kopfblock und Aufruf
  durch, für alle Agenten.
- Effort, Vorrang: `CLAUDE_CODE_EFFORT_LEVEL`, dann Angabe beim Aufruf, dann `effort` im
  Kopfblock. Ohne Angabe übernimmt ein Agent den Effort des Chats nur auf demselben
  Modell; auf einem anderen gilt dessen Standard, bei Fable 5.2, Opus 5.5 und
  Sonnet 5.5 `medium`. Alle drei kennen `xhigh`.
- Die Doku nennt `model` und `effort` nicht unter den Feldern, die Plugin-Agents
  ignorieren; ausdrücklich bestätigt ist ihre Wirkung bei Plugin-Agents aber nicht.
- Preise je Million Tokens (Eingabe / Cache-Lesen / Ausgabe): Fable 5.2 8 / 0,20 / 40,
  Opus 5.5 4 / 0,20 / 20, Sonnet 5.5 2 / 0,10 / 10 USD. F-046 sagt noch, Cache-Lesen
  koste bei Opus 5.5 und Sonnet 5.5 gleich viel.

### Abnahmekriterien

- [ ] AC-1 — Gegeben drei zurückgebaute Schritte — F-092a (Shell-Skript), F-092c
  (Skill-Text), F-099c (Template) —, in denen die damals vom Reviewer gefundenen und
  bestätigten Fehler wieder stecken (zusammen 16), wenn der Reviewer jeden Fall auf
  `xhigh` prüft — zuerst Fable einmal je Fall als Maßstab, dann Opus und Sonnet je
  zweimal (15 Läufe) —, dann steht je Lauf fest: welche bekannten Funde er trifft,
  welche weiteren Befunde zutreffen und welche nicht (jeder am Code nachgeprüft), die
  Kosten (`total_cost_usd`, Tokens nach Cache-Schreiben, Cache-Lesen und Ausgabe),
  Werkzeugaufrufe und Dauer. Danach zwei Ergänzungen: Das nach AC-2 gewählte Modell
  prüft jeden Fall einmal auf `high`. Liegt Sonnet auf `xhigh` unter dem Maßstab,
  prüft Sonnet jeden Fall einmal auf `max`, bevor die Wahl auf Opus fällt (zusammen
  höchstens 21 Läufe).
- [ ] AC-2 — Gegeben die Messung aus AC-1, dann sind Modell und Effort nach der vorher
  festgelegten Regel gewählt: das günstigste Paar, dessen Treffer — bekannte Funde plus
  weitere zutreffende Befunde — im Mittel nicht unter denen des Maßstabs liegen
  (Fable auf `xhigh`, sonst EC-6); bei Gleichstand gewinnt das Paar mit weniger
  Fehlalarmen. Negativfall: Ein Paar, das im Mittel unter dem Maßstab liegt, wird nicht
  gewählt, auch wenn es billiger ist.
- [ ] AC-3 — Gegeben der Haupt-Chat läuft auf einem anderen Modell als dem gewählten,
  wenn der Reviewer wie in step-done gestartet wird, dann läuft er auf dem gewählten
  Modell mit dem gewählten Effort. Negativfall: step-done gibt beim Aufruf weder Modell
  noch Effort mit und sagt das in einem Satz wie compare-template.
- [ ] AC-4 — Gegeben ein Nutzer will beim Reviewer abweichen, dann sagt die README unter
  „Tägliche Nutzung“, wie: den Effort über `CLAUDE_CODE_EFFORT_LEVEL` (gilt dann für den
  ganzen Chat), das Modell nur über `CLAUDE_CODE_SUBAGENT_MODEL` mit
  `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` (gilt dann für alle Agenten). Sie nennt auch,
  dass der Reviewer teurer sein kann als der Chat, wenn der auf einem günstigeren
  Modell läuft.
- [ ] AC-5 — Gegeben die Entscheidung, dann nennt `docs/skill-authoring.md`
  § Plugin-Agents Modell und Effort des Reviewers mit Grund, statt auf F-106 zu
  verweisen; für Skills bleibt es bei F-046. F-046 führt die Messwerte unter
  Ausgangsdaten, die Aussage zum Cache-Lesen ist berichtigt.
- [ ] AC-6 — Gegeben die Änderung am Reviewer, dann bleiben sein Auftrag, seine Werkzeuge
  (`Read`, `Grep`, `Glob`), sein Antwortformat, genau ein Lauf je Schritt und die
  Nachprüfung jedes Befunds durch step-done gleich. Negativfall: Der Diff von
  `agents/reviewer.md` berührt nur den Kopfblock.

### Randfälle

- EC-1 — `claude -p --agent` lädt den Reviewer aus `--plugin-dir` nicht, oder die
  Kostenaufstellung je Modell zeigt ein anderes Modell als verlangt → messen über einen
  Haupt-Thread auf Haiku, der den Reviewer als Agenten startet; gezählt werden nur die
  Kosten des Reviewer-Modells.
- EC-2 — Nach den ersten Läufen ist absehbar, dass die Messung deutlich über 33 USD
  kostet → anhalten und fragen, bevor weiter gemessen wird.
- EC-3 — Ein Lauf bricht ab oder antwortet nicht im Format des Reviewers → einmal
  wiederholen; beide Läufe stehen in der Messung, gezählt wird der vollständige.
- EC-4 — Ein bekannter Fund wird von keinem Modell getroffen → am Rückbau prüfen, ob der
  Fehler wirklich drinsteckt; steckt er drin, bleibt er in der Tabelle und zählt für
  alle Modelle gleich.
- EC-5 — Ein Nutzer hat `CLAUDE_CODE_EFFORT_LEVEL` gesetzt → der Reviewer läuft mit
  diesem Wert statt mit dem Kopfblock; die README nennt das (AC-4).
- EC-6 — Ein Fable-Lauf bricht ab, weil das Fable-Kontingent des Nutzers erschöpft ist →
  nicht warten: Maßstab wird Opus auf `xhigh`, die Wahl fällt zwischen Opus und Sonnet.
  Fertige Fable-Läufe bleiben als Information in der Tabelle, zählen aber nicht als
  Maßstab. Ob Fable mehr fände, steht in F-046 als offen.
- EC-7 — Die Wahl fällt auf Fable, und das Kontingent reicht nicht für die
  `high`-Probe → sie entfällt, es bleibt `xhigh`; der Verlauf-Eintrag nennt das.

### Nicht-Ziele

- Kein Modell und kein Effort für Skills — das bleibt F-046.
- Keine Wahl abhängig vom Modell des Haupt-Chats (in der Erfassung verworfen).
- Auftrag, Antwortformat und Ablauf des Reviews ändern sich nicht; deviation-analyst
  bleibt, wie er ist.
- Kein Mess-Werkzeug im Repo: Die Rohdaten liegen in `private/`, das Rezept für
  Testläufe kommt mit F-046.

### Tests

- AC-1, AC-2: manuell — Messtabelle im Verlauf-Eintrag von F-106a, Rohdaten in
  `private/`.
- AC-3: Probe mit `claude -p --plugin-dir plugins/coding-kit` und Haupt-Chat auf Haiku,
  die den Reviewer ohne Modell- und Effort-Angabe an einem kleinen Diff startet; die
  Kostenaufstellung je Modell zeigt das gewählte Modell. Den Effort zeigt die Ausgabe
  nicht, er ist über die Doku belegt. Dazu step-done § Unabhängiges Review gelesen.
- AC-4, AC-5: manuell — README, `docs/skill-authoring.md` und F-046 gelesen.
- AC-6: `git diff` auf `agents/reviewer.md` zeigt nur den Kopfblock; `just check` grün
  (der Validator prüft Felder und Werkzeuge der Agenten) und die Versionsregel.

### Einbettung

Den Reviewer startet nur step-done. Berührt: `agents/reviewer.md` (Kopfblock), step-done
§ Unabhängiges Review Punkt 2 (ein Satz, über `/add-skill`), README § Tägliche Nutzung
(ein Absatz), `docs/skill-authoring.md` § Plugin-Agents, F-046 (Ausgangsdaten), CHANGELOG
und `plugin.json` (neue Version über 3.13.0). Kein Template-Inhalt: Die HOW-TO nennt den
Reviewer, aber kein Modell — kein Abschnitt `### Template`, das MANIFEST bleibt. Kein
ADR. Kein Widerspruch zu Zielen oder Nicht-Zielen. Folge-Nummern: keine.

### Offene Fragen

Keine.

### Entscheidungen

- 2026-12-09 — Vergleich an drei zurückgebauten Schritten statt an eingestreuten Fehlern
  oder an Diffs ohne Maßstab: Die damals bestätigten Funde zeigen echt, was ein
  Reviewer finden muss.
- 2026-12-09 — 15 Läufe auf `xhigh`: Fable einmal je Fall als Maßstab, Opus und Sonnet
  je zweimal, weil zwischen ihnen die Wahl wahrscheinlich fällt und ein einzelner Lauf
  streut. Fable läuft zuerst, damit ein knappes Kontingent früh auffällt (EC-6).
- 2026-12-09 — Dazu bis zu sechs Läufe zum Effort (AC-1): Der Effort bestimmt die Kosten
  mit, weil Denk-Tokens als Ausgabe zählen. `high` zeigt, ob weniger reicht; `max` bei
  Sonnet, ob es eine knappe Lücke zum Maßstab günstiger schließt als Opus. Budget
  zusammen etwa 15–33 USD.
- 2026-12-09 — Die Regel steht vor der Messung fest (AC-2), damit die Zahlen nicht
  nachträglich passend gedeutet werden.
- 2026-12-09 — Kurzname (`opus`, `sonnet`) statt voller Kennung: wie deviation-analyst,
  ohne Versionsstand im Text und ohne Pflege. Ein neues Modell kann Kosten und Verhalten
  ändern; F-046 misst später nach.
- 2026-12-09 — Geprüft werden nur `high`, `xhigh` und `max`: Der Standard `medium` liegt
  für ein Review zu niedrig, `low` erst recht.
- 2026-12-09 — Fable-Kontingent des Nutzers knapp, Warten auf das Aufladen geht nicht:
  deshalb Fable nur dreimal und mit Ausweichweg (EC-6, EC-7).

## Plan

**Größe:** M — wenige Dateien mit je ein bis drei Sätzen, aber offene Punkte im
Messaufbau (ob `claude -p --agent` mit `--plugin-dir` greift, Rückbau von 16 Funden),
und die Wahl gilt für jedes step-done in allen Projekten.

**Ansatz:** Modell und Effort stehen im Kopfblock des Reviewers — der Weg, den Claude
Code dafür vorsieht und den das Kit mit deviation-analyst schon nutzt; step-done startet
ihn ohne eigene Angabe. Verworfen: die Werte beim Aufruf in step-done mitgeben — die
Wahl stünde dann im Skill-Text statt am Agenten, und jeder weitere Aufrufer müsste sie
wiederholen. Keine neuen Frameworks, Dependencies, Endpunkte oder Config; das Kit setzt
keine Umgebungsvariable, es nennt sie nur in der README.

### F-106a — Modelle und Effort vergleichen

Erfüllt AC-1 und AC-2; Randfälle EC-1 bis EC-4, EC-6 und EC-7.
- **Fälle bauen:** je Fall ein Git-Worktree im Scratchpad auf dem Elternstand des
  Commits (F-092a, F-092c, F-099c). Die Änderungen des Commits ohne `features/` kommen
  als nicht committete Änderung hinein, dann werden die damals behobenen Fehler nach den
  Verlauf-Einträgen zurückgebaut. `git diff HEAD` im Worktree ist so der Diff, den
  step-done dem Reviewer gäbe, und die Feature-Datei steht auf dem Stand vor dem Schritt
  (ohne die Funde). Je Fall ein Rückbau-Patch und die Liste der bekannten Funde mit
  Stelle nach `private/f106/`; die Worktrees lassen sich daraus neu bauen.
- **Läufe:** `claude -p --agent coding-kit:reviewer --plugin-dir plugins/coding-kit
  --model … --effort … --output-format json`, Arbeitsordner ist der Worktree, Auftrag
  wie step-done ihn baut (F-Nummer und Substep, Diff, neue Dateien, als Maßstab die
  Vorlage im Worktree mit dem Hinweis auf die drei Abschnitte). Zuerst eine Probe auf
  Haiku mit kleinem Auftrag: Lädt `--agent` den Reviewer, zeigt die Kostenaufstellung
  das verlangte Modell, greift `claudeMdExcludes` im Worktree? Sonst EC-1.
- **Reihenfolge:** Fable einmal je Fall (EC-6), dann Opus und Sonnet je zweimal; nach
  den ersten Läufen die Kosten hochrechnen (EC-2).
- **Auswertung blind:** Die Antworten bekommen zufällige Namen; je Befund ein Treffer
  auf die Liste, sonst am Code im Worktree nachgeprüft (zutreffend oder unzutreffend);
  erst danach aufgedeckt. Dann die Ergänzungen (`high`, bei knapper Lücke Sonnet `max`)
  und die Wahl nach AC-2.
- **Ergebnis:** Tabelle je Lauf im Verlauf-Eintrag, Rohdaten in `private/f106/`. Am Kit
  ändert sich in diesem Schritt nichts.

### F-106b — Modell und Effort festlegen

Erfüllt AC-3 bis AC-6; Randfall EC-5.
- Über `/add-skill`: Kopfblock von `agents/reviewer.md` um `model` und `effort` nach
  F-106a; step-done § Unabhängiges Review Punkt 2: ohne Angabe zu Modell oder Effort
  starten, mit dem Satz wie in compare-template.
- README § Tägliche Nutzung: ein Absatz **Modell des Reviewers** (AC-4, EC-5).
- `docs/skill-authoring.md` § Plugin-Agents: der Reviewer mit Werten und Grund statt
  des Verweises auf F-106.
- F-046: Messwerte unter Ausgangsdaten, Cache-Lesen berichtigt, bei EC-6 die offene
  Fable-Frage — als Vorschau vor dem Schreiben.
- CHANGELOG: neue Version 3.14.0 „— unveröffentlicht“, `plugin.json` auf 3.14.0; kein
  `### Template`, das MANIFEST bleibt.
- Probe zu AC-3: `claude -p --plugin-dir plugins/coding-kit --model haiku` startet den
  Reviewer ohne Angabe an einem kleinen Diff; die Kostenaufstellung je Modell zeigt das
  gewählte Modell. Dazu `just check` und die Versionsregel.
