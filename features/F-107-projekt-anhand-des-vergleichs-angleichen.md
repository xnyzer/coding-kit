---
id: F-107
title: Projekt anhand des Template-Vergleichs gezielt angleichen
type: feature
status: BACKLOG
size:
created: 2026-12-08
done:
depends-on: F-092
superseded-by:
---

# F-107 — Projekt anhand des Template-Vergleichs gezielt angleichen

## Erfassung

**Problem:** Der Vergleich aus F-092 zeigt jede Abweichung vom aktuellen Template, aber
nichts hilft, sie zu schließen. Der Abgleich bietet nur an, was das Template seit der
Basis geändert hat: Was ein früherer Lauf behalten oder dauerhaft abgelehnt hat, eine
`keep`-Datei, eine abgewählte Zone, Altlasten und projekteigene Dateien kommen nicht
wieder. Wer angleichen will, sucht jede Stelle im Bericht und ändert sie von Hand.

**Ziel:** Als Nutzer möchte ich Abweichungen aus dem Vergleich auswählen und ans Template
angleichen lassen — mit Diff und Bestätigung je Stelle wie im Abgleich —, damit ein
Projekt Schritt für Schritt näher ans Template rückt, ohne dass Projektinhalt still
verloren geht.

**Lösungsskizze:**
- Zwei Wege, offen bis prep-step:
  - eine Angleich-Runde in update-conventions (eigenes Argument oder in `revise`): Sie
    liest `comparison.md`, zeigt die Abweichungen nach Kategorie, und der Nutzer wählt;
  - update-conventions nutzt den Vergleich als Arbeitsliste und bietet behaltene und
    zurückgestellte Abweichungen in jedem Lauf von selbst wieder an.
- Je gewählte Stelle die Mechanik des Abgleichs: das Ergebnis aus dem Skript (ganze Datei
  oder einzelne Hunks aus dem Render), Diff Projekt → Ergebnis, `result-check` für
  verlorene Zeilen, Bestätigung, danach Snapshot und Registry nachziehen (Zeile austragen
  oder ändern). Zonen über `zones` mit Namen, Altlasten wie A2 Schritt 8.
- Kleinerer erster Schritt: nur ganze Dateien und Zonen angleichen, keine einzelnen Hunks.
- Teilweise vorhanden: Die Migration kann eine ältere Basis wählen, damit früher
  abgelehnte Template-Änderungen wieder angeboten werden (update-conventions A3
  Schritt 3). Das deckt nur abgelehnte Änderungen ab, nicht `keep`-Dateien, abgewählte
  Zonen oder Altlasten.
- Nichts im Projekt ändert sich ohne Bestätigung. Eine Abweichung der Kategorie „offen"
  bleibt offen, bis der Nutzer einen Grund nennt oder angleicht.

**Abhängigkeiten:** F-092 (der Vergleich als Grundlage). Berührt update-conventions wie
F-082; die Rückstellung und Teilung von Zonen kommt mit F-075.

**Noch zu analysieren:**
- Arbeitsliste im normalen Lauf oder eigene Runde (offene Frage aus F-092).
- Ob einzelne Hunks aus dem Render ins Projekt kommen können — die Umkehrung von
  `defer` — oder ob ganze Dateien und Zonen reichen.
- Wie der Bericht nach dem Angleichen aktuell bleibt: ein neuer Vergleich am Ende oder
  Einträge als erledigt markieren.
- Erst spezifizieren, wenn F-092 an echten Projekten gelaufen ist.
