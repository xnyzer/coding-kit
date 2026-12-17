---
id: F-128
title: Bekannte Lock-Lücken eines Moduls im Vergleich kennzeichnen
type: change
status: BACKLOG
size:
created: 2026-12-17
done:
depends-on:
superseded-by:
---

# F-128 — Bekannte Lock-Lücken eines Moduls im Vergleich kennzeichnen

## Erfassung

**Problem:** `lock-check` meldet in jedem Projekt mit dem Modul rust für `cargo-deny` eine
Lücke bei `macos-x64`: cargo-deny bietet für Intel-Macs kein Binary, und mise installiert
es nur so. Das Kit kennt die Grenze — `MODULE.md` des Moduls, „Known limitation“ im
CHANGELOG, update-conventions wertet sie als nicht blockierend —, der Vergleich
(`compare`) aber nicht. Er führt sie als Vertrags-Fund, und der Agent ordnet sie als
Lücke im Template ein, weil nichts sie als bekannt ausweist. So wurde daraus im ersten
Vergleich eines Downstream-Projekts ein Vorschlag ans Kit; jedes weitere Projekt mit dem
Modul bekäme denselben.

**Ziel:** Eine Lock-Lücke, die das Kit als bekannte Grenze eines Moduls führt, erkennen
`lock-check` und `compare` als solche: kein Fund, der nach Handlung aussieht, und kein
Vorschlag ans Kit. Gleich bleiben muss, dass jede andere Lücke weiter gemeldet wird, auch
eine an einer Plattform der CI.

**Lösungsskizze:**
- Option A: eine maschinenlesbare Liste bekannter Lücken je Modul (Tool und Plattform),
  etwa eine Zeile in `MODULE.md` neben `Signals:` und `Not covered:`. `lock-check` meldet
  sie mit eigenem Zustand (etwa `known-gap`), und `compare` lässt sie aus seinen Funden
  wie ein vollständiges Tool.
- Option B: cargo-deny über ein Backend pinnen, das für jede Plattform der Lock-Liste
  einen Weg einträgt, sodass die Lücke verschwindet — falls es eines gibt, ohne dass jeder
  Rechner cargo-deny lange selbst baut.
- Kommt eine Zeile in `MODULE.md` oder ein Zustand von `lock-check` dazu: MANIFEST
  (§ Module contract) im selben Commit, CHANGELOG mit `### Template`.

**Abhängigkeiten:** keine; berührt `lock-check` wie F-121, deshalb danach.

**Noch zu analysieren:**
- Ob eine bekannte Lücke einmal im Kopfblock des Berichts sichtbar bleiben soll, damit die
  Grenze nicht vergessen wird.
- Ob `--previous` den Fund ab dem zweiten Vergleich als unverändert übernimmt, sodass je
  Projekt nur der erste Bericht betroffen ist.
