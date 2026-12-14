---
id: F-120
title: Weitere Lizenzdateien eines Go-Pakets im Lizenz-Gate beachten
type: fix
status: BACKLOG
size:
created: 2026-12-14
done:
depends-on:
superseded-by:
---

# F-120 — Weitere Lizenzdateien eines Go-Pakets im Lizenz-Gate beachten

## Erfassung

**Problem:** Das Lizenz-Gate im Modul go beurteilt je Paket nur eine Lizenzdatei, weil
`go-licenses` nur eine meldet. Eine zweite daneben bemerkt niemand. So kann eine Lizenz
durchrutschen, die das Projekt nicht erlaubt, etwa die GPL.

**Ziel:**
- **Ist:**
  - Eine Bibliothek mit `LICENSE` (MIT) und `LICENSE-GPL` besteht das Gate, ohne Hinweis.
  - Stehen beide Texte in einer Datei, erkennt das Gate die GPL und ist rot.
  - `just notices` nimmt beide Dateien ins Archiv auf, beurteilt die zweite aber nicht.
- **Soll:** Das Gate nennt jede weitere Lizenzdatei eines verwendeten Pakets und ist rot,
  bis das Projekt sie mit Grund bestätigt hat.
- **Reproduzieren:** Go-Projekt mit einer Abhängigkeit, die zwei Lizenzdateien im
  Hauptordner hat → `just license-check`.

**Lösungsskizze:**
- Das Gate sucht neben der gemeldeten Datei nach weiteren Lizenzdateien, ohne neues
  Werkzeug; `scripts/notices.sh` sammelt sie schon heute ein.
- Eine Bestätigung je Paket in `license-policy.txt`, mit Grund. Ob beide Lizenzen gelten
  oder eine wählbar ist, entscheidet ein Mensch, denn das kann kein Werkzeug erkennen.
- Der CHANGELOG sagt, dass Projekte mit verbreiteten Bibliotheken wie `gopkg.in/yaml.v2`
  nach dem Abgleich einmal rot werden können, und was dann einzutragen ist.
- Verworfen: die zweite Datei automatisch einordnen (weiteres Werkzeug, beantwortet die
  Frage „beide oder eine“ nicht), nur hinweisen (wird überlesen), nur dokumentieren.

**Abhängigkeiten:** keine. F-077 ändert dieselbe Datei `license-policy.txt` und kommt
deshalb danach.

**Noch zu analysieren:**
- Form der Bestätigung: eigene Zeile oder Erweiterung von `except`, und ob sie je Version
  gilt. Ändert sich eine bestätigte Datei, sollte das auffallen.
- Lizenzdateien in Unterordnern und in Ordnern wie `licenses/`.
- Welche Dateinamen zählen; `NOTICE` ist keine Lizenz.
- Wie viele Projekte es trifft: In einer Stichprobe hatten 7 von 113 Go-Modulen mehr als
  eine Lizenzdatei im Hauptordner. Ihr Inhalt ist nicht geprüft.
- ts-node, python und rust lesen die Lizenz aus den Paketangaben und sind nicht betroffen.
