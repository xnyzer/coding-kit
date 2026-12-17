---
id: F-121
title: Lock-Prüfung erkennt Tools aus Versionsdateien wie go.mod
type: fix
status: BACKLOG
size:
created: 2026-12-14
done:
depends-on:
superseded-by:
---

# F-121 — Lock-Prüfung erkennt Tools aus Versionsdateien wie go.mod

## Erfassung

**Problem:** Ein Projekt kann die Version eines Tools aus einer Versionsdatei beziehen statt
aus `[tools]` der `mise.toml`, etwa Go aus `go.mod`. mise schreibt es dann trotzdem in die
`mise.lock`. `lock-check` kennt diesen Weg nicht: Es meldet in jedem Lauf einen falschen
Alarm und übersieht dafür echte Lücken, an denen die CI scheitert.

**Ziel:**
- **Ist** (mit echtem mise nachgestellt):
  - Vollständiger Eintrag → `stale`. Das empfohlene `mise lock` ändert nichts, die Meldung
    kommt wieder.
  - Im Eintrag fehlt die Plattform der CI → ebenfalls nur `stale` statt `ci-gap`.
  - Das Tool fehlt ganz in der `mise.lock` → keine Zeile. `mise install --locked` bricht
    dann ab.
  - Im Abgleich eines Downstream-Projekts mit 3.23.0 bot der Skill bei `stale` an,
    `mise install && mise lock` auszuführen; die Meldung blieb. Sie kommt in jedem Abgleich
    wieder und legt nahe, den Eintrag zu entfernen — das bräche die CI.
- **Soll:** Ein Tool aus einer Versionsdatei wird geprüft wie eines aus `[tools]`:
  `complete`, `gaps`, `ci-gap` oder `unlocked`. `stale` heißt wieder nur, dass das Projekt
  das Tool nicht mehr nutzt.
- **Reproduzieren:** `mise.toml` mit `idiomatic_version_file_enable_tools = ["go"]` und ohne
  `go` in `[tools]`, dazu eine `go.mod` → `mise lock`, dann `lock-check`.

**Lösungsskizze:**
- `lock-check` liest die Einstellung `idiomatic_version_file_enable_tools` aus der
  `mise.toml` des Projekts. Ein dort genanntes Tool zählt als eingerichtet, wenn seine
  Versionsdatei da ist.
- Option: mise selbst fragen (`mise ls --current --json` nennt die Quelle). Das braucht ein
  eingerichtetes mise, und die Konfiguration des Projekts muss vertraut sein.
- `detect` liest die Tools bisher auch nur aus `[tools]`; prüfen, ob dort dasselbe gilt.

**Abhängigkeiten:** keine. Nah an F-084, das die Versionen aus denselben Dateien vergleicht
und auf dem Lesen der Versionsdateien aufbauen kann.

**Noch zu analysieren:**
- Welche Versionsdateien mise je Tool liest und in welcher Reihenfolge.
- Wie der Abgleich mit der Einstellung umgeht, wenn sie nur in der globalen Konfiguration
  des Rechners steht: Die CI kennt sie dann nicht.
- Ob Versionsdateien, die mise auch ohne die Einstellung liest (etwa `.tool-versions`),
  dasselbe brauchen.
