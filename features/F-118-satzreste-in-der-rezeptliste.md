---
id: F-118
title: Satzreste in der Rezeptliste von Core und Modulen beheben
type: fix
status: BACKLOG
size:
created: 2026-12-12
done:
depends-on:
superseded-by:
---

# F-118 — Satzreste in der Rezeptliste von Core und Modulen beheben

## Erfassung

**Problem:** `just --list` zeigt je Rezept nur die letzte Kommentarzeile darüber. Im
justfile des Core und der Module go, python und ts-node steht dort bei `bump-tools` und
`license-check` ein Satzrest, etwa „lines becomes one line.“ Wer die Liste liest, erfährt
nicht, was das Rezept tut.

**Ziel:** Ist: `just --list` in einem Projekt mit einem dieser justfiles zeigt Satzreste.
Soll: Jede Zeile der Liste sagt, was das Rezept tut. Am Verhalten der Rezepte ändert sich
nichts.

**Lösungsskizze:**
- Je Rezept die Zusammenfassung in die letzte Kommentarzeile, die Einzelheiten davor, wie
  im Modul rust seit F-104a; dazu derselbe Hinweis am Anfang der Datei.

**Abhängigkeiten:** keine. Vorbild ist F-104 (Modul rust).

**Noch zu analysieren:** ob eine Prüfung im Validator lohnt, damit kein neuer Satzrest
entsteht.
