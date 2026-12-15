---
id: F-122
title: Dependabot-Versionsupdates als Alternative zu Renovate
type: feature
status: BACKLOG
size:
created: 2026-12-15
done:
depends-on: F-074
superseded-by:
---

# F-122 — Dependabot-Versionsupdates als Alternative zu Renovate

## Erfassung

**Problem:** Nach F-074 heißt die Stufe „Alle Updates“ Renovate, und Renovate läuft auf
GitHub als App eines Drittanbieters mit Schreibrecht am Code. Wer das nicht will, aber
trotzdem alle Updates als Pull Requests möchte, hat keinen unterstützten Weg. Dependabot
kann das eingebaut, braucht aber je Projekt eine `dependabot.yml` mit den Paketmanagern
des Stacks.

**Ziel:** Als Nutzer möchte ich für ein GitHub-Projekt in der Stufe „Alle Updates“
Dependabot statt Renovate wählen können, damit ich alle Updates als Pull Requests bekomme,
ohne einer fremden App Schreibrecht zu geben.

**Lösungsskizze:**
- Die Wahl zwischen Renovate und Dependabot in der Stufe `all`, gespeichert in den
  Antworten neben `DEPENDENCY_UPDATES`; nie beide zugleich.
- Je Stack-Modul eine Vorlage für `.github/dependabot.yml` mit seinen Paketmanagern und
  GitHub Actions; der Renderer legt sie statt `renovate.json` an.
- `detect` erkennt eine vorhandene `.github/dependabot.yml` und bietet die Entscheidung an.
- Die Tools in `mise.lock` hebt bei Dependabot nur `just bump-tools` an, sofern Dependabot
  mise nicht kennt.
- Das Prüfskript aus F-074 erkennt, ob die Dependabot-Versionsupdates laufen.

**Abhängigkeiten:** F-074 (Stufen, Prüfskript).

**Noch zu analysieren:**
- Ob Dependabot `mise` als Paketmanager kennt.
- Woran das Prüfskript laufende Versionsupdates erkennt (PRs von `dependabot[bot]`, die
  Läufe „Dependabot Updates“).
- Gruppierung und Zeitplan, damit nicht für jedes Paket ein eigener PR entsteht.
- Ob es neben der Wahl in den Antworten noch den `skip`-Weg für `renovate.json` braucht.
