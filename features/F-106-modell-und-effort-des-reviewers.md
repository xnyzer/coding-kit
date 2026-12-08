---
id: F-106
title: Modell und Effort des unabhängigen Reviewers festlegen
type: change
status: BACKLOG
size:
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
- Vorab ein kleiner Vergleich: zwei bis drei echte Diffs aus der Historie, je einmal vom
  Reviewer mit Fable, Opus und Sonnet geprüft, alle auf `xhigh`. Verglichen werden die
  Befunde (welche treffen zu, welche fehlen) und die Kosten je Lauf.
- Ausgangspunkt: `model: opus` und `effort: xhigh` im Kopfblock des Reviewers. Findet
  Sonnet im Vergleich gleich viel, wird es Sonnet.
- Die Zeile zu `model` und `effort` in `docs/skill-authoring.md` nachziehen: für den
  Reviewer entschieden, mit Grund; für Skills bleibt es bei F-046.
- Dokumentieren, wie ein Nutzer abweicht: Effort über `CLAUDE_CODE_EFFORT_LEVEL`, das
  Modell nur für alle Subagenten zusammen (`CLAUDE_CODE_SUBAGENT_MODEL` mit Erzwingen).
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
