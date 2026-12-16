---
id: F-124
title: Plattformliste für die Lock-Datei des Kit-Repos setzen
type: change
status: BACKLOG
size:
created: 2026-12-16
done:
depends-on:
superseded-by:
---

# F-124 — Plattformliste für die Lock-Datei des Kit-Repos setzen

## Erfassung

**Problem:** Die `mise.toml` des Kit-Repos setzt keine `lockfile_platforms`, die der
Projekte aus dem Template schon. Deshalb meldet `template-sync.sh lock-check .` im Kit-Repo
`platforms missing` und prüft die Einträge der Tools in der `mise.lock` gar nicht erst —
auch nicht, ob die Plattform der CI abgedeckt ist. Der Befund steht bei jedem Lauf da und
wurde schon für einen neuen Fund gehalten.

**Ziel:** Das Kit-Repo legt die Plattformen seiner Lock-Datei fest wie ein Projekt aus dem
Template, und `lock-check` läuft dort vollständig durch. Gleich bleiben die Lock-Datei —
sie hat heute schon alle sieben Plattformen —, die Tools mit ihren Versionen und die CI.

**Lösungsskizze:**
- In `[settings]` der Kit-`mise.toml` `lockfile_platforms` mit derselben Liste wie in der
  `mise.toml` des Templates setzen.
- Danach `mise lock` und `lock-check`: Die Lock-Datei sollte unverändert bleiben, die
  Prüfung je Tool `complete` melden.

**Abhängigkeiten:** keine. Nimmt die Entscheidung „Kit-eigene `mise.toml` unverändert“ aus
F-031 zurück: Deren Begründung — die Lock-Datei ist vollständig, die Einstellung behebt
keinen Fehler — gilt weiter, aber `lock-check` (F-045) kam erst danach und läuft ohne die
Einstellung nicht vollständig.

**Noch zu analysieren:**
- Ob `mise lock` mit der Einstellung die Lock-Datei wirklich unverändert lässt; laut
  mise-Doku nimmt es die Liste plus die aktuelle Plattform, die darin schon steht.
- Ob die Versionsregel die `mise.toml` im Root wirklich nicht erfasst, sodass kein Release
  nötig ist.
