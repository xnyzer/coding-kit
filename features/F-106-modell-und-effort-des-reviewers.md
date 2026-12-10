---
id: F-106
title: Modell und Effort des unabhängigen Reviewers festlegen
type: change
status: DONE
size: M
created: 2026-12-08
done: 2026-12-10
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

- [x] AC-1 — Gegeben drei zurückgebaute Schritte — F-092a (Shell-Skript), F-092c
  (Skill-Text), F-099c (Template) —, in denen die damals vom Reviewer gefundenen und
  bestätigten Fehler wieder stecken (zusammen 16), wenn der Reviewer jeden Fall auf
  `xhigh` prüft — zuerst Fable einmal je Fall als Maßstab, dann Opus und Sonnet je
  zweimal (15 Läufe) —, dann steht je Lauf fest: welche bekannten Funde er trifft,
  welche weiteren Befunde zutreffen und welche nicht (jeder am Code nachgeprüft), die
  Kosten (`total_cost_usd`, Tokens nach Cache-Schreiben, Cache-Lesen und Ausgabe),
  Werkzeugaufrufe und Dauer. Danach zwei Ergänzungen: Das nach AC-2 gewählte Modell
  prüft jeden Fall einmal auf `high`. Liegt Sonnet auf `xhigh` unter dem Maßstab,
  prüft Sonnet jeden Fall einmal auf `max`, bevor die Wahl auf Opus fällt (zusammen
  höchstens 21 Läufe). — belegt: 21 Läufe (15 auf `xhigh`, Opus `high`, Sonnet `max`),
  Tabellen im Verlauf F-106a; je Lauf Tokens nach Art, Werkzeugaufrufe und Dauer lokal.
- [x] AC-2 — Gegeben die Messung aus AC-1, dann ist die vorher festgelegte Regel
  angewandt und ihr Ergebnis festgehalten: das günstigste Paar, dessen Treffer —
  bekannte Funde plus weitere zutreffende Befunde — im Mittel nicht unter denen des
  Maßstabs liegen (Fable auf `xhigh`, sonst EC-6); bei Gleichstand gewinnt das Paar mit
  weniger Fehlalarmen. Weicht die Wahl davon ab, steht sie als datierte Entscheidung mit
  Grund da. Negativfall: Ein Paar unter dem Maßstab gilt nach der Regel nicht als
  gleichwertig, auch wenn es billiger ist. (Angepasst 2026-12-09: Die Regel ergab
  Fable, gewählt ist Opus — Verlauf F-106a.) — belegt: Tabelle und Entscheidung im
  Verlauf F-106a.
- [x] AC-3 — Gegeben der Haupt-Chat läuft auf einem anderen Modell als dem gewählten,
  wenn der Reviewer wie in step-done gestartet wird, dann läuft er auf dem gewählten
  Modell mit dem gewählten Effort. Negativfall: step-done gibt beim Aufruf weder Modell
  noch Effort mit und sagt das in einem Satz wie compare-template. — belegt: Probe mit
  Haupt-Chat auf Haiku und dem Reviewer aus dem Arbeitsstand an einem kleinen Diff: Kosten
  nur bei Haiku und Opus, der Aufruf ohne Modell und Effort, das Protokoll des Subagenten
  zeigt `effort: xhigh`; step-done § Unabhängiges Review Punkt 2 gelesen.
- [x] AC-4 — Gegeben ein Nutzer will beim Reviewer abweichen, dann sagt die README unter
  „Tägliche Nutzung“, wie: den Effort über `CLAUDE_CODE_EFFORT_LEVEL` (gilt dann für den
  ganzen Chat), das Modell nur über `CLAUDE_CODE_SUBAGENT_MODEL` mit
  `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1` (gilt dann für alle Agenten). Sie nennt auch,
  dass der Reviewer teurer sein kann als der Chat, wenn der auf einem günstigeren
  Modell läuft. — belegt: README § Tägliche Nutzung, Absatz „Modell des Reviewers“
  gelesen.
- [x] AC-5 — Gegeben die Entscheidung, dann nennt `docs/skill-authoring.md`
  § Plugin-Agents Modell und Effort des Reviewers mit Grund, statt auf F-106 zu
  verweisen; für Skills bleibt es bei F-046. F-046 führt die Messwerte unter
  Ausgangsdaten, die Aussage zum Cache-Lesen ist berichtigt. — belegt:
  `docs/skill-authoring.md` § Plugin-Agents und F-046 (Ausgangsdaten Reviewer,
  Cache-Lesen) gelesen.
- [x] AC-6 — Gegeben die Änderung am Reviewer, dann bleiben sein Auftrag, seine Werkzeuge
  (`Read`, `Grep`, `Glob`), sein Antwortformat, genau ein Lauf je Schritt und die
  Nachprüfung jedes Befunds durch step-done gleich. Negativfall: Der Diff von
  `agents/reviewer.md` berührt nur den Kopfblock. — belegt: `git diff` auf
  `agents/reviewer.md` zeigt nur `model` und `effort` im Kopfblock; `just check` grün,
  Versionsregel mit `--staged` grün.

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

## Verlauf

### F-106a — fertig 2026-12-09

**Umgesetzt:**
- Drei Fälle als Git-Worktrees auf dem Elternstand ihres Commits, darin dessen
  Änderungen ohne `features/` und die damals behobenen Reviewer-Funde zurückgebaut:
  F-092a (Shell-Skript, A1–A3), F-092c (Skill-Text, B1–B7), F-099c (Template, C1–C6).
  In A und C sind die eigenen Tests grün, die Tests des damaligen Commits rot genau an
  den zurückgebauten Fehlern (A: 6 von 222, C: 51 von 1062); B am Text, Validator grün.
- Läufe headless: `claude -p --agent coding-kit:reviewer --plugin-dir … --model …
  --effort …`, Auftrag wie step-done ihn baut. Eine Probe auf Haiku zeigte: Agent
  geladen, Kosten nur beim verlangten Modell, kein Hook, keine Template-CLAUDE.md.
- Bewertung blind (zufällige Namen, Zuordnung erst danach aufgedeckt), jeder weitere
  Befund am Code nachgeprüft. Treffer sind bekannte Funde plus weitere zutreffende
  Befunde; Mittel je Fall, über die drei Fälle summiert:

  | Modell, Effort | Läufe je Fall | Treffer | bekannte (von 16) | Fehlalarme | USD |
  |---|---|---|---|---|---|
  | Fable 5.2 `xhigh` | 1 | 13 | 9 | 1 | 13,61 |
  | Opus 5.5 `xhigh` | 2 | 10,5 | 8,5 | 0 | 5,93 |
  | Opus 5.5 `high` | 1 | 7 | 5 | 0 | 3,04 |
  | Sonnet 5.5 `xhigh` | 2 | 8 | 5,5 | 0,5 | 3,63 |
  | Sonnet 5.5 `max` | 1 | 10 | 8 | 0 | 7,55 |

  USD je Durchgang aus drei Reviews, geschätzt von Claude Code. Je Review: Fable
  3,85–5,64, Opus `xhigh` 1,69–2,43, Opus `high` 0,89–1,20, Sonnet `xhigh` 1,09–1,44,
  Sonnet `max` 2,31–2,85 USD. Keiner fand C1–C4; B5 fand nur Sonnet `max`, A1 und C5
  nur Fable; B3 fanden Opus und Sonnet in jedem Lauf, Fable nicht.
- Rohdaten, Tabelle je Lauf und Bewertung je Antwort liegen lokal in `private/f106/`.
  Verbraucht zusammen 43,34 USD.

**Entscheidungen:**
- Die Regel (AC-2) ergab Fable `xhigh`; entschieden ist Opus `xhigh` (Nutzer): bei den
  bekannten Funden fast gleich (8,5 zu 9), Fables Vorsprung stammt aus einem Lauf mit
  vier weiteren Befunden, Opus kostet weniger als die Hälfte, und ein Reviewer auf Fable
  hinge am knappen Fable-Kontingent.
- Opus und Sonnet liefen trotz der Hochrechnung über dem Budget je zweimal (Nutzer).
- Die Schwellen für Opus `high` und Sonnet `max` standen vor ihren Läufen fest, gemessen
  am gewählten Opus `xhigh`: mindestens 10,5 Treffer und 8,5 bekannte, bei Sonnet `max`
  dazu unter 5,93 USD. Opus `high` kam auf 7 und 5, Sonnet `max` auf 10 und 8 bei
  7,55 USD — es bleibt Opus `xhigh`. Am Maßstab Fable lägen beide ebenso darunter.

**Abweichung vom Plan:**
- Hooks aus und die `claudeMdExcludes` des Repos über `--settings`: Der Stop-Hook hätte
  jeden Lauf in einem Kit-Projekt mit ungesicherten Änderungen einmal blockiert, was es
  im Subagenten von step-done nicht gibt, und `-p` ignoriert die Einstellungen eines
  Ordners, dem noch nicht vertraut wurde.
- Ohne `--max-budget-usd`: Die Grenze steht als Hinweis im Kontext des Modells und hätte
  die Messung verfälschen können.
- Budget überschritten: 43,34 statt 15–33 USD; ein Fable-Review kostete 3,85–5,64 USD
  statt der geschätzten 0,3–3, Sonnet `max` mehr als Opus `xhigh`.
- Sonnet `max` lief erst nach dem unabhängigen Review (Befund unten).
- AC-2 im Wortlaut angepasst (siehe dort).
- Grenzen des Rückbaus: In A blieben Kommentare der Korrektur von A2 stehen, A2 war so
  leichter zu finden — für alle Modelle gleich. In B blieb der Fund „beim Gegenlesen“
  behoben, er stammte nicht vom Reviewer. In C fand kein Modell C1–C4, die damals mit
  echtem Cargo nachgestellt wurden; der Fall trennt die Modelle kaum.
- Blind nur eingeschränkt: Die Fable-Antworten standen in Code-Zäunen und waren daran
  erkennbar. Gleiche Befunde mehrerer Modelle sind gleich bewertet; nur Fable betreffen
  die Urteile zu vier weiteren Befunden. Ohne sie hätte Fable 9 Treffer, und schon die
  Regel wählte Opus `xhigh` — die Wahl hängt an diesen Urteilen nicht.

**Funde:**
- Unabhängiges Review, sechs Befunde, alle am Material bestätigt:
  1. AC-2 — die Wahl liegt unter dem Maßstab und steht nicht in der Datei: AC-2
     angepasst, Entscheidung oben.
  2. AC-1 — Sonnet `max` war ausgelassen, obwohl die Wahl auf Opus fiel: nachgeholt.
  3. AC-1 — der Tabelle je Lauf fehlten Tokens nach Art und Werkzeugaufrufe, Opus
     `high` hatte keine Zeilen: Tabelle aus den Rohdaten neu erzeugt, Werkzeugaufrufe
     aus den Sitzungsprotokollen.
  4. Eine Kostenzahl falsch gerundet: behoben.
  5. Die Fable-Antworten waren an Code-Zäunen erkennbar: teils behoben — das Skript
     entfernt sie jetzt, die gelaufene Bewertung bleibt mit der Einschränkung oben.
  6. Die Einstellungsdatei der Läufe stand auf einer Zeile: lesbar formatiert.
- Acht Fehler im heutigen Kit, von den Modellen gefunden und am Code bestätigt — für
  eine neue Aufgabe über `/coding-kit:add-feature` (eigene Freigabe):
  - compare-template und deviation-analyst: Die gerenderte `CLAUDE.md` in `soll/` kann
    als Anweisung geladen werden. Altlasten, die Git ignoriert, sind nicht als `ignored`
    markiert, der Agent läse sie. `proposal` auch für `same`-Einträge trägt übergebene
    Vorschläge neu ein. `since` zählt Funde ohne Eintrag stets als `new`. Der Hinweis
    „in einer Zeile vor dem Bericht“ landet im Bericht. Der Hunk-Kopf nutzt `+a -d` mit
    umgekehrter Richtung, und viele Zustände sind dem Agenten nicht erklärt.
  - Modul rust: MODULE.md und CHANGELOG sagen, `just check` „fehle“ auf Intel-Macs
    cargo-deny; es bricht dort ab.
  - `tests/template-sync/compare.sh`: Der Kopf nennt unbenutzte Helfer, `registry`
    fehlt.

### F-106b — fertig 2026-12-10

**Umgesetzt:**
- `agents/reviewer.md`: `model: opus` und `effort: xhigh` im Kopfblock, sonst
  unverändert.
- step-done § Unabhängiges Review Punkt 2: Der Reviewer startet ohne Angabe zu Modell
  oder Effort — der Satz wie in compare-template.
- README § Tägliche Nutzung: Absatz „Modell des Reviewers“ — Opus auf `xhigh` und warum,
  teurer bei einem günstigeren Chat-Modell, Abweichen über `CLAUDE_CODE_EFFORT_LEVEL`
  bzw. `CLAUDE_CODE_SUBAGENT_MODEL` mit `CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1`. Die Zeile
  von step-done in der Skill-Tabelle nennt Modell und Effort. In der Einleitung sagt ein
  Absatz, dass das Kit auf Claude Code mit Claude-Modellen aufbaut und einzelne Agenten
  ihr Modell über Kurznamen festlegen (Beispiele: Reviewer, deviation-analyst).
- `docs/skill-authoring.md` § Plugin-Agents: der Reviewer mit Werten und Grund; F-046:
  Ausgangsdaten des Reviewers und Cache-Lesen berichtigt.
- Version 3.14.0, CHANGELOG ohne `### Template` — Template-Inhalt bleibt.
- Probe zu AC-3 in einem kleinen Wegwerf-Repo: Der Reviewer lief auf Opus mit `xhigh`,
  fand beide eingebauten Fehler (Subtraktion statt Summe, fehlende Prüfung der
  Argumente) und kostete 0,15 USD.

**Entscheidungen:** keine neuen.

**Abweichung vom Plan:**
- Der Effort lässt sich doch ablesen: Das Protokoll des Subagenten nennt ihn. Die
  Spezifikation (Tests zu AC-3) nahm das Gegenteil an.
- Die Zeile von step-done in der README-Skilltabelle kam dazu (Checkliste von
  `/add-skill`).
- Der Absatz zu Claude Code und Claude-Modellen in der README-Einleitung kam dazu
  (Nutzerwunsch): Mit Modell-Kurznamen in Agenten hängt das Kit ausdrücklich an
  Claude-Modellen. Allgemein formuliert, die Agenten nur als Beispiele.
- Die Probe lief in einem Wegwerf-Repo statt in einer Arbeitskopie aus F-106a — billiger
  und mit bekanntem Ergebnis.

**Funde:**
- Unabhängiges Review, zwei Befunde, beide am Text bestätigt und behoben:
  1. `docs/skill-authoring.md` und CHANGELOG: „Sonnet … fanden deutlich weniger“ galt
     nur für Sonnet auf `xhigh`; Sonnet auf `max` lag knapp darunter und schied wegen der
     Kosten aus. Beide Stellen nennen das jetzt getrennt.
  2. README: „kostet das Review mehr als der Chat“ ging über die Messung hinaus; jetzt
     „teurer, als es auf dessen Modell wäre“.
- Keine neuen Aufgaben; die Funde aus F-106a stehen in F-108.
