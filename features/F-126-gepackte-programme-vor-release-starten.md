---
id: F-126
title: Gepackte Programme vor dem Veröffentlichen starten und prüfen
type: feature
status: BACKLOG
size:
created: 2026-12-17
done:
depends-on:
superseded-by:
---

# F-126 — Gepackte Programme vor dem Veröffentlichen starten und prüfen

## Erfassung

**Problem:** Der Release-Weg aus F-117 packt die Programme eines Projekts in Archive,
startet aber nie ein gepacktes Programm, bevor das Release erscheint. Ein Archiv, dem eine
Datei fehlt, ein Programm, das auf seinem System nicht startet, oder eines, das eine andere
Version als der Tag nennt, fällt erst nach dem Veröffentlichen auf. Releases sind
unveränderlich, der Fehler kostet eine Versionsnummer. Das Fragment `release` rät nur für
Go, ein Programm einmal von Hand zu starten.

**Ziel:** Als Nutzer möchte ich, dass `just dist` jedes Archiv entpackt und sein Programm
startet, bevor es veröffentlicht werden kann, damit ein kaputtes Archiv nie in ein Release
gelangt.

**Lösungsskizze:**
- Eine Startprüfung in `scripts/release.sh`, als eigener Befehl oder letzter Schritt von
  `pack`: das Archiv neben sich entpacken, die erwarteten Dateien prüfen (Programm,
  Lizenzdateien, Lizenzhinweise), das Programm mit `--version` starten, Exit-Code 0 und
  die Version in der Ausgabe verlangen.
- `just dist` in rust und go ruft sie für jedes Archiv, dessen System der Rechner starten
  kann; ein Archiv, das scheitert, wird samt Prüfsumme gelöscht. Ein Archiv für ein
  fremdes System wird gemeldet statt geprüft, in GitHub Actions als Warnung.
- Das Fragment `release` ersetzt den Satz „von Hand starten“ durch die Prüfung.
- Vorbild ist die Prüfung eines Downstream-Projekts mit eigenem Release-Weg. Dort nötig
  waren: Pfade relativ zum Ordner des Archivs, weil das `tar` von Windows die Pfade der
  Shell falsch liest; `tar.exe` aus dem System für `.zip`; ein Arbeitsordner, den ein
  `trap` wegräumt. Auf Apple Silicon startet auch das Intel-Programm, solange Rosetta
  antwortet.

**Abhängigkeiten:** keine; baut auf F-117 (Release-Weg, `just dist`).

**Noch zu analysieren:**
- Welche Programme gestartet werden, wenn ein Projekt mehrere hat, und was gilt, wenn ein
  Programm seine Version in anderer Form ausgibt.
- Ob ein Projekt ohne Programm, nur mit Bibliothek, die Prüfung still überspringt.
- Ob jeder Job der Build-Matrix seine Archive auf seinem System prüfen kann, sodass nur
  übersetzte Archive ungeprüft bleiben.
