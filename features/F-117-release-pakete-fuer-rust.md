---
id: F-117
title: Release-Pakete für Rust-Projekte als Vorlage anbieten
type: feature
status: BACKLOG
size:
created: 2026-12-12
done:
depends-on:
superseded-by:
---

# F-117 — Release-Pakete für Rust-Projekte als Vorlage anbieten

## Erfassung

**Problem:** Ein Rust-Programm, das andere nutzen sollen, braucht fertige Archive je
Betriebssystem, mit Prüfsummen und den Lizenzhinweisen seiner Abhängigkeiten. Das Template
bietet dafür nichts. Ein Downstream-Projekt hat Skripte, Rezepte und einen Release-Workflow
von Hand gebaut; das nächste fängt wieder bei null an.

**Ziel:** Als Nutzer möchte ich für ein Rust-Projekt einen geprüften Release-Weg aus dem
Template beziehen, damit ein Tag genügt, um Archive für alle Zielsysteme zu
veröffentlichen, ohne dass ich Skripte und Workflow selbst baue.

**Lösungsskizze:**
- Option A, aus dem Projekt: ein Fragment `rust-release` (Signal `file:about.toml`) mit
  eigenen Skripten, Rezepten und einem Release-Workflow über vier Zielsysteme. Einmal
  vollständig gelaufen.
- Option B: das Werkzeug dist (früher cargo-dist, MIT OR Apache-2.0), das Archive,
  Prüfsummen und den Workflow selbst erzeugt. Das Template liefert dann nur Config und
  Regeln.
- Option C, kleinster Schritt: nur Regeltext, der dist empfiehlt, ohne Vorlage.
- Andere Richtung: Den sprachunabhängigen Teil (Changelog, Prüfung von Tag und Version,
  Entwurf, Veröffentlichen) bekommen alle Module, aus rust kommt nur der Bau. Vorbild ist
  der Release-Workflow des Kits (F-066).
- In jedem Fall erst ein Entwurf, dann die Dateien, dann veröffentlichen: Mit
  unveränderlichen Releases (F-114) lassen sich danach keine Dateien mehr ergänzen.

**Abhängigkeiten:** keine. Abgespalten aus F-104; dort stehen das Material und die
Rückmeldungen des Projekts. Setzt auf F-099 (Modul rust) und F-114 (Schutz für Tags und
Releases) auf. Berührt F-076 (Monorepos).

**Noch zu analysieren:**
- dist gegen eigene Skripte: Wie kommen die Lizenzhinweise ins Archiv, laufen Tests vor dem
  Bau, sind die Actions auf Commit-SHAs festgelegt, und verträgt sich der erzeugte
  Workflow mit Renovate und mise?
- Vertrag: Ein Fragment kann heute Regeltext und Jobs für `ci.yml` bringen, aber keine
  zweite Workflow-Datei, keine Skripte und keine Rezepte.
- Changelog: Das Template liefert Projekten keinen. Form, Ort und Prüfung sind offen.
- Lizenzhinweise: Für cargo-about gibt es fertige Programme; mise holt sie in Sekunden
  (`github:EmbarkStudios/cargo-about`). Das Projekt baute es noch aus dem Quelltext. Für
  Intel-Macs gibt es keines.
- Ob Herkunftsnachweise für die Archive (Attestations) dazugehören.
