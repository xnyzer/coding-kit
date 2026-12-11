---
id: F-114
title: Rulesets und unveränderliche Releases für GitHub-Repos einrichten
type: feature
status: BACKLOG
size:
created: 2026-12-11
done:
depends-on:
superseded-by:
---

# F-114 — Rulesets und unveränderliche Releases für GitHub-Repos einrichten

## Erfassung

**Problem:** Auf `github` richtet das Kit Merge-Methode, Branch-Aufräumen und Secret
Scanning ein, aber keinen Schutz für Refs und Releases. Jeder mit Schreibrecht — ein
Versehen oder ein gestohlener Token genügt — kann den Standard-Branch per Force-Push
überschreiben oder löschen, Release-Tags verschieben oder löschen und ein veröffentlichtes
Release austauschen. Bestandsprojekte bekommen keine Repo-Einstellungen nachgereicht, und
das Kit-Repo selbst hat weder Rulesets noch unveränderliche Releases.

**Ziel:** Als Maintainer eines Projekts auf `github` möchte ich, dass das Kit den
Standard-Branch und die Release-Tags per Ruleset schützt, unveränderliche Releases
einschaltet und in der `CONTRIBUTING.md` den Notfallweg nennt, damit weder ein Versehen
noch ein fremder Token die Historie oder ein veröffentlichtes Release unbemerkt ändert.

**Lösungsskizze:**
- Zwei Rulesets ohne Ausnahmen (`bypass_actors` leer): Standard-Branch (`~DEFAULT_BRANCH`)
  mit `deletion` und `non_fast_forward`; Tags `refs/tags/v*` mit `deletion` und `update`,
  Anlegen bleibt erlaubt. Dazu unveränderliche Releases
  (`PUT repos/{owner}/{repo}/immutable-releases`). So in einem Downstream-Projekt
  eingerichtet und mit Gegenproben belegt.
- Ort: new-project § 4c und go-public, das auf § 4c verweist. Auf GitHub Free bekommen
  nur öffentliche Repos Rulesets, ein privat angelegtes Projekt also erst mit go-public.
  Feature-Detection wie bei Secret Scanning: Was Plan oder Sichtbarkeit nicht hergeben,
  wird gemeldet, nicht als Fehler. Vorher den Ist-Stand lesen, danach zurücklesen
  (`enforcement: active`, `current_user_can_bypass: never`, `enabled: true`).
- MANIFEST § Hosts: Die `github`-Zeile nennt in „Repository settings“ die Rulesets und
  die unveränderlichen Releases.
- Template-`CONTRIBUTING.md`: kurzer, projektneutraler Abschnitt zum Schutz mit dem
  Notfallweg — Ruleset abschalten, handeln, wieder einschalten und prüfen; ein kaputtes
  Release mit der nächsten Patch-Version beheben. Option: ein eigener optionaler Block,
  der nur bleibt, wenn der Schutz eingerichtet ist.
- update-conventions: Bestandsprojekten auf `github` dasselbe als bestätigten Schritt
  anbieten, nach Abgleich mit den vorhandenen Rulesets.
- Dogfooding im Kit-Repo: Rulesets und unveränderliche Releases einschalten, den
  Notfallweg in die `CONTRIBUTING.md` des Kits und in den Release-Ablauf der `CLAUDE.md`;
  einmal Gegenproben mit einem Probe-Tag, ausgeführt vom Nutzer.
- Nicht Teil: Gegenproben in jedem Projekt (Zurücklesen genügt), ein Platzhalter für das
  Tag-Muster, Changelog-Prüfung im Release-Workflow und ein Abschnitt „Releases“ (gehören
  zu F-104), Container-Images per Digest pinnen (anderes Thema; das Template
  veröffentlicht keine Images).

**Abhängigkeiten:** keine. Berührt F-104 (Release-Workflow: erst Entwurf, dann
veröffentlichen — passt zu unveränderlichen Releases), F-063 (Fork-Projekte) sowie
F-053 und F-054 (GitLab und Forgejo haben eigene Schutzmechanismen).

**Noch zu analysieren:**
- Wie update-conventions ein „Nein“ festhält, damit es nicht in jedem Lauf fragt.
- Name des optionalen Blocks in der `CONTRIBUTING.md` und wer ihn setzt, wenn go-public
  den Schutz nachträglich möglich macht.
- Organisations-Repos, deren Besitzer die Einstellung erzwingt (`enforced_by_owner`), und
  Forks.
- Die genaue Antwort von GitHub bei einem privaten Repo ohne passenden Plan — für die
  Feature-Detection; am öffentlichen Kit-Repo nicht testbar.
- Der Release-Workflow des Kits startet bei jedem `v*`-Tag. Ein Probe-Tag ließe ihn rot
  laufen, ohne etwas zu veröffentlichen (das Skript lehnt alles außer `vX.Y.Z` ab):
  Auslöser vorher auf `v*.*.*` einengen oder die Probe anders wählen.
- Eigenheiten aus dem Projekt und der Recherche: Ein zurückgelesenes Tag-Ruleset nennt
  den Parameter der `update`-Regel nicht; die Abfrage der unveränderlichen Releases
  antwortet am Kit-Repo mit 200 und `"enabled": false`, nicht mit 404 wie in der Doku.
