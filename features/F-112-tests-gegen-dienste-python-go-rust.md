---
id: F-112
title: Tests gegen echte Dienste in python, go und rust vom Gate trennen
type: feature
status: BACKLOG
size:
created: 2026-12-11
done:
depends-on: F-089
superseded-by:
---

# F-112 — Tests gegen echte Dienste in python, go und rust vom Gate trennen

## Erfassung

**Problem:** §10 der Kernregeln verlangt nach F-089 für jede Sprache, dass Tests gegen
echte Dienste (Datenbank, Queue) getrennt vom schnellen Gate laufen, mit eigenem
Namensmuster. Umgesetzt ist das nur im Modul ts-node (`just test-integration`).
Projekte mit python, go oder rust bauen die Trennung selbst, jedes anders, und weder
Skills noch CI können sich auf ein Rezept verlassen.

**Ziel:** Als Nutzer eines python-, go- oder rust-Projekts möchte ich Tests gegen echte
Dienste aus `just check` heraushalten und mit `just test-integration` starten, wie in
ts-node, damit das Gate ohne Infrastruktur läuft und jedes Modul dasselbe Rezept hat.

**Lösungsskizze:**
- `test-integration` in den Rezept-Vertrag im MANIFEST, mit Prüfung im Validator — als
  Pflicht für Module mit Tests oder optional wie `license-check` (offen).
- python: Tests gegen Dienste in `tests/integration/`; `just test` lässt den Ordner aus,
  `just test-integration` startet nur ihn.
- go: Build-Tag `integration` in den Testdateien; `go test ./...` lässt sie von selbst
  aus, `just test-integration` startet mit `-tags integration`.
- rust: offen — `#[ignore]` mit Grund und `cargo test -- --ignored`, oder ein
  Cargo-Feature. Rust nennt die Tests in `tests/` schon „integration tests“; sie brauchen
  keine Dienste.
- Die Fragmente der Sprachen oder Module nennen den Mechanismus; ts-node aus F-089 ist
  das Vorbild.

**Abhängigkeiten:** F-089 (§10 und das Vorbild in ts-node). Nah an F-087, das mit
`just audit` ebenfalls ein Rezept für alle Module einführt; F-073 prüft Pflicht-Rezepte
im Abgleich.

**Noch zu analysieren:**
- Pflicht oder optional im Vertrag, und eine gemeinsame Form mit `just audit` aus F-087.
- Der Mechanismus für Rust.
- Was `just test-integration` ohne solche Tests meldet; in ts-node endet es mit „No test
  files found“ und einem Fehler.
- Wie der Abgleich Bestandsprojekte behandelt, die schon eine eigene Trennung haben
  (Marker, Ordner, Tags).
