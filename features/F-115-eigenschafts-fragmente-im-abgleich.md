---
id: F-115
title: Eigenschafts-Fragmente im Abgleich von update-conventions anbieten
type: feature
status: BACKLOG
size:
created: 2026-12-11
done:
depends-on:
superseded-by:
---

# F-115 — Eigenschafts-Fragmente im Abgleich von update-conventions anbieten

## Erfassung

**Problem:** update-conventions schlägt Katalog-Fragmente nur über Signale vor
(`detect`). Fragmente mit Eigenschafts-Trigger (`*characteristic:*`, heute
`audit-logging`, mit F-105 `cryptography`) erreichen Bestandsprojekte deshalb nie über
den Abgleich, sondern nur, wenn prep-step bei einer passenden Aufgabe darauf stößt oder
choose-stack ein Modul einbaut oder wechselt — bei gleichem Modul stoppt choose-stack.
F-017 hat update-conventions dabei nicht betrachtet.

**Ziel:** Als Maintainer eines Bestandsprojekts möchte ich, dass der Abgleich mich nach
den Eigenschaften noch nicht entschiedener Eigenschafts-Fragmente fragt, damit Regeln
wie `cryptography` mein Projekt erreichen, ohne dass ich den Katalog selbst verfolge.

**Lösungsskizze:**
- In der Erkennung von update-conventions je `*characteristic:*`-Zeile des Katalogs,
  deren Fragment nicht im Slot steht und für die keine Rules-Zeile `fragment:NAME`
  besteht, die Eigenschaft als Ja/Nein-Frage stellen, Default nein.
- Ja → Eintrag in `FRAGMENTS`, Anhängen wie bei Signal-Fragmenten samt Begleithandlung;
  dauerhaft nein → Rules-Zeile `fragment:NAME` mit Grund; diesmal nicht → nichts
  speichern.
- Option: nur Katalogzeilen fragen, die seit dem Stempel des Projekts neu sind — kleiner,
  erreicht aber ältere Eigenschafts-Fragmente wie `audit-logging` nie.
- Der Modus `status` meldet offene Eigenschafts-Fragmente nur.

**Abhängigkeiten:** keine. Berührt F-105 (Fragment `cryptography`, Satz in §8) und F-082
(Bedienung von update-conventions).

**Noch zu analysieren:**
- Wann gefragt wird: in jedem Lauf bis zur Entscheidung oder nur bei neuen
  Katalogzeilen; wie viele Fragen ein Lauf verträgt (F-082).
- Ob step-done oder compare-template offene Eigenschafts-Fragmente ebenfalls nennen.
