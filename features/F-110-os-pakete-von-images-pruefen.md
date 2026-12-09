---
id: F-110
title: OS-Pakete von Container-Images auf bekannte Lücken prüfen
type: feature
status: BACKLOG
size:
created: 2026-12-09
done:
depends-on:
superseded-by:
---

# F-110 — OS-Pakete von Container-Images auf bekannte Lücken prüfen

## Erfassung

**Problem:** Die Prüfungen auf bekannte Lücken sehen nur die Abhängigkeiten der Sprache
(Dependabot, govulncheck …), nicht die Pakete des Betriebssystems im ausgelieferten
Container-Image. Das Fragment `docker` baut das Image in der CI nur als Rauchtest; eine
Lücke in einem Paket des Basis-Images bleibt unbemerkt.

**Ziel:** Als Nutzer eines Projekts mit Container-Image möchte ich, dass die OS-Pakete
des gebauten und des veröffentlichten Images auf bekannte Lücken mit verfügbarem Fix
geprüft werden, damit ich das Basis-Image anhebe, bevor jemand die Lücke ausnutzt.

**Lösungsskizze:**
- Im Downstream-Projekt belegt, als Ausgangspunkt:
  - Grype über mise (Backend aqua, Lockfile für alle Plattformen), ein Rezept
    `just scan-image <image> [platform]` und ein Skript `scripts/scan-image.sh`.
  - Nur OS-Pakete: Das Programm im Image ist per `--exclude` ausgenommen, seine
    Abhängigkeiten prüfen die Sprach-Werkzeuge.
  - `--only-fixed`, dann die Treffer zählen (Template-Ausgabe von Grype) statt
    `--fail-on`: Grype ordnet einen noch nicht vergebenen Schweregrad unter
    `negligible` ein, `--fail-on negligible` ließe solche Fixes durch.
  - Ein Scan ohne gelesene OS-Pakete scheitert, und jeder Lauf nennt die gelesenen
    Pakete — ein Scanner, der still nichts liest, bliebe sonst grün.
  - CI: im Job, der das Image baut und lädt, ein Scan des geladenen Images; wöchentlich
    das neueste veröffentlichte Release aus der Registry, je Plattform.
  - Gegenproben: Ein altes Debian-slim-Image scheitert, ein Image ohne OS-Pakete
    scheitert, ohne `--exclude` erscheint das Programm im Bericht; ein distroless-Image
    (Debian) liefert seine Pakete.
  - Grenzen: Die Datenbank braucht entpackt mehrere GB; `registry:` braucht keinen
    Docker-Daemon, `docker:` ein geladenes Image; private Registries mit Anmeldung und
    andere Hosts als GitHub sind nicht abgedeckt.
- Vorschläge, nicht belegt: als Heimat das Fragment `docker` (CI-Teil baut, lädt und
  scannt; eine Regelzeile in `docker.md`; Begleithandlung für `mise.toml` und justfile)
  oder ein eigenes Fragment; ein Ausschluss nach Pakettyp statt eines festen Pfads; die
  Datenbank in der CI cachen; den wöchentlichen Scan nur mit veröffentlichtem Image.
- Neue Werkzeuge nur mit permissiver Lizenz (kein GPL, AGPL oder LGPL; MPL ist erlaubt;
  Ausnahmen begründet in `license-policy.txt`).

**Abhängigkeiten:** keine. Berührt dasselbe Fragment wie F-088; die Wahl des Scanners
hängt mit F-087 zusammen.

**Noch zu analysieren:**
- Grype, Trivy oder osv-scanner: Stand, Lizenz, Optionen, Sicherheitsvorfälle — und ob
  ein Werkzeug auch F-087 abdeckt.
- Wie laut die Prüfung wird: Die CI ist bei jedem neuen Fix im Basis-Image rot, bis das
  Image angehoben ist. Braucht es eine Ausnahmeliste mit Grund?
- Hosts: Die Registry von GitHub ist vorausgesetzt — was gilt auf Azure DevOps und
  `git`?
- Für welche Projekte: jedes mit Dockerfile oder nur mit veröffentlichtem Image?
