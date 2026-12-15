---
id: F-123
title: Regel für erzeugte Dateien, die von Abhängigkeiten abhängen
type: change
status: BACKLOG
size:
created: 2026-12-15
done:
depends-on:
superseded-by:
---

# F-123 — Regel für erzeugte Dateien, die von Abhängigkeiten abhängen

## Erfassung

**Problem:** Committet ein Projekt eine erzeugte Datei, die vom Stand der Abhängigkeiten
abhängt — etwa die Lizenzen fremder Pakete —, und prüft `just check`, ob sie aktuell ist,
wird jeder Update-PR eines Bots rot: Er hebt die Abhängigkeit an, erzeugt die Datei aber
nicht neu. Rote PRs werden nicht automatisch gemergt, und die Updates stauen sich. Das Kit
hat dafür keine Regel.

**Ziel:** Die Vorlage `CODING-STANDARDS.md` legt fest, wie Projekte mit solchen Dateien
umgehen, sodass Bot-PRs nicht an ihnen scheitern. Gleich bleiben die Module des Templates:
Sie sind heute nicht betroffen, denn die Lizenzhinweise der Release-Pakete entstehen erst
beim Release und werden nicht geprüft.

**Lösungsskizze:**
- Regel: Solche Dateien beim Build oder Release erzeugen und nicht committen. Muss eine
  im Repo liegen, prüft `check` sie nicht, oder die CI erzeugt sie auf Bot-Branches neu.
- Renovate selbst kann sie nicht neu erzeugen: Die kostenlose App führt keine eigenen
  Befehle aus (`postUpgradeTasks`).
- Die Regel kommt über den Abgleich in alle Projekte.

**Abhängigkeiten:** keine. Hängt mit F-074 zusammen (laufende Bot-PRs).

**Noch zu analysieren:**
- Mit welchen Rechten die CI auf Branches von Renovate und Dependabot läuft — ob sie dort
  zurückschreiben darf.
- Wo die Regel in `CODING-STANDARDS.md` hingehört.
