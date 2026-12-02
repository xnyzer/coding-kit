---
id: F-102
title: E-Mail-Suche im Privacy-Lint auf langen Zeichenfolgen beschleunigen
type: fix
status: BACKLOG
size:
created: 2026-12-02
done:
depends-on: F-093
superseded-by:
---

# F-102 — E-Mail-Suche im Privacy-Lint auf langen Zeichenfolgen beschleunigen

## Erfassung

**Problem:** Der Privacy-Lint läuft vor jedem Commit. Enthält eine Zeile eine lange
Folge von Zeichen, die vor dem `@` einer E-Mail-Adresse stehen dürfen — Buchstaben,
Ziffern, `.`, `_`, `%`, `+` und `-`, etwa ein base64url-Block —, wächst seine Laufzeit
quadratisch mit der Länge dieser Folge. Ab einigen zehntausend Zeichen hängt der Commit
Sekunden bis Minuten. Die Funde bleiben richtig.

**Ziel:**
- **Ist:** Gemessen beim Bau von F-093b mit dem System-awk von macOS und mit mawk, mit
  und ohne `@` in der Zeile gleich: 5.000 Zeichen 0,09 s, 10.000 Zeichen 0,3 s, 20.000
  Zeichen 1,15 s, 300.000 Zeichen über vier Minuten. Ohne die E-Mail-Suche läuft
  dieselbe Datei in 0,04 statt 1,18 s. Ursache: `match()` mit dem Suchmuster aus F-069
  probiert jede Startstelle in der Folge durch.
- **Soll:** Die Laufzeit wächst höchstens linear mit der Länge einer Zeile, und die Funde
  bleiben genau dieselben. Der Validator des Kits ist seit F-093a schon linear.
- **Reproduzieren:** Eine Datei mit einer Zeile aus 20.000 Buchstaben ohne Leerzeichen →
  `sh scripts/privacy-lint.sh <datei>` braucht über eine Sekunde, mit 300.000 Buchstaben
  mehrere Minuten.

**Lösungsskizze:**
- Die Suche vom `@` aus aufbauen: die `@` einer Zeile mit `index()` finden, nach links
  über die erlaubten Zeichen gehen und rechts den Host prüfen, statt `match()` über den
  ganzen Rest der Zeile laufen zu lassen.
- Lint und Validator bleiben gleich, belegt über die gemeinsamen Fälle in
  `tests/privacy-cases.txt` und eine Zeitmessung mit System-awk und mawk, auf langen
  und auf normalen Zeilen.
- Verworfen:
  - Nur Zeilen ohne `@` überspringen: Hilft nicht, sobald irgendwo in der Zeile ein `@`
    steht.
  - Lange Zeilen abschneiden: Ein Leck dahinter ginge verloren.

**Abhängigkeiten:** F-093 (die E-Mail-Suche mit ganzer Adresse, auf der der Umbau
aufsetzt).

**Noch zu analysieren:**
- Ob die IP-Suche bei langen Ziffernfolgen dasselbe Problem hat; bei Buchstabenfolgen
  hat sie es nicht.
- Wie die Zeitmessung als Test läuft, ohne auf langsamen Rechnern zu scheitern.
