---
id: F-101
title: Doppelt gestarteten Skript-Testlauf in der CI beheben
type: fix
status: DONE
size: S
created: 2026-12-02
done: 2026-12-02
depends-on:
superseded-by:
---

# F-101 — Doppelt gestarteten Skript-Testlauf in der CI beheben

## Erfassung

**Problem:** Seit dem Push von 3.10.0 ist die CI auf `main` rot. Der parallele Testlauf
(`tests/template-sync/run.sh`, F-098) führt dort den Job „install/bash“ zweimal
gleichzeitig aus. Beide Prozesse arbeiten im selben Ordner `job-2`, löschen sich
gegenseitig Dateien und überschreiben das Ergebnis, sodass die Zusammenfassung zu wenige
Fehler zählt. Solange `main` rot ist, fällt ein echter Fehler in der CI nicht auf.

**Ziel:**
- **Ist:** Auf `ubuntu-latest` meldet `just check-all` für denselben Commit zweimal
  hintereinander zwei Fortschrittszeilen „install/bash … — 2 of 60“ und 35 bzw. 16
  Fehler der Gruppe install, im Log „File exists“ und „Directory nonexistent“. Der Lauf
  für den Commit davor war grün.
- **Soll:** Jeder Job läuft genau einmal, und die CI ist grün. Liefe ein Job doch
  zweimal, meldet der Testlauf das, statt still ein Ergebnis zu überschreiben.
- **Reproduzieren:** im Container `ubuntu:26.04` mit drei Jobs gleichzeitig in jedem
  Lauf (Gruppe install 3 von 3, Gruppe release-notes 20 von 20). Auf dem Mac und unter
  `ubuntu:24.04` nie.

**Lösungsskizze:**
- Ursache (belegt 2026-12-02): `mkdir` unter Ubuntu 26.04 ist die Rust-Implementierung
  uutils (auf `ubuntu-latest` ebenso) und bei gleichzeitigen Aufrufen nicht atomar.
  Starten drei Aufrufe für denselben Ordner, melden in 289 von 300 Runden mehrere Erfolg
  (GNU `mkdir` unter `ubuntu:24.04`: 0 von 300). Die Lanes beanspruchen Jobs per
  `mkdir`: Lane 2 und 3 scheitern zugleich an Job 1 und bekommen dann beide Job 2
  (install/bash). Der CI-Log trägt die Meldungen, die nur uutils so schreibt
  („mkdir: …: File exists“, „mkdir: No such file or directory“).
- Die Shell legt eine Sperrdatei mit `set -C` (noclobber) selbst exklusiv an. Das
  gelingt genau einmal: unter dash und bash, Ubuntu 26.04 und macOS je 300 von 300
  Runden. Damit hängt die Sperre an keinem externen Programm.
- Wächter: Auch das Ende eines Jobs wird so vermerkt. Wird ein Job ein zweites Mal
  fertig, nennt die Fortschrittszeile das, und die Zusammenfassung zählt einen Fehler.
- Verworfen: die CI mit `TEST_JOBS=1` fahren oder F-098 zurückbauen (verdeckt die
  Ursache).

**Abhängigkeiten:** keine; betrifft den Testlauf aus F-098 (`DONE`).

## Spezifikation

### Abnahmekriterien

- [x] AC-1 — Gegeben ein System mit uutils-`mkdir` (Container `ubuntu:26.04`, drei Jobs
  gleichzeitig), wenn der Testlauf startet, dann läuft jeder Job genau einmal: je Job
  eine Fortschrittszeile, so viele Zeilen wie Jobs. Belegt in 10 Läufen der Gruppe
  install und einem vollen Lauf (60 Jobs, 0 Fehler).
  — belegt: im Container `ubuntu:26.04` als normaler Benutzer 10 Läufe der Gruppe install
  mit je 3 Zeilen für 3 verschiedene Jobs und 0 Fehlern, ein voller Lauf mit 60 Zeilen
  für 60 Jobs, 6114 Checks, 0 Fehlern; Check „runner: every job runs once“ dort grün, mit
  der alten `mkdir`-Sperre scheitert er in allen drei Jobs; `just check` auf dem Mac grün
- [x] AC-2 — Gegeben ein Job, der zweimal fertig wird, wenn der Lauf endet, dann nennt
  die zweite Fortschrittszeile „ran more than once“, die Zusammenfassung hat die
  Fehlerzeile `FAIL [GROUP/SHELL] the job ran more than once`, und der Exit-Code ist
  nicht 0. Ein Lauf ohne doppelten Job meldet nichts davon.
  — belegt: im Container `ubuntu:26.04` eine Kopie mit der alten `mkdir`-Sperre, 5 Läufe
  der Gruppe release-notes: jeder mit Exit 1, „ran more than once“ und
  `FAIL [release-notes/…] the job ran more than once`, teils lief jeder Job dreimal; der
  volle Lauf mit dem Fix zeigt beides nicht
- [x] AC-3 — Gegeben der Fix auf `main`, wenn die CI läuft, dann ist sie grün, mit 60
  Fortschrittszeilen und jedem Job einmal.
  — belegt: CI-Lauf 46900753623 zu `21d738f` (Image `ubuntu-26.04`): grün, 60
  Fortschrittszeilen für 60 verschiedene Jobs, keine „ran more than once“, 6114 Checks,
  0 Fehler

### Randfälle

- EC-1 — Alle Lanes erreichen beim Start gleichzeitig die Sperre von Job 1 → genau eine
  bekommt ihn, die anderen gehen zum nächsten Job weiter.
- EC-2 — Git Bash unter Windows → dieselbe Sperre, kein eigener Pfad. Belegt beim
  nächsten Testlauf unter Windows; nicht Teil der Abnahme.

### Nicht-Ziele

- Den Fehler in uutils `mkdir` umgehen oder upstream melden — der Testlauf braucht
  `mkdir` als Sperre nicht mehr.
- `runs-on` der CI auf eine feste Ubuntu-Version setzen.

### Tests

- AC-1: neuer Check in der Gruppe `runner`: In einem verschachtelten Lauf `TEST_JOBS=3
  run.sh release-notes` hat jeder Job genau eine Fortschrittszeile — so viele Zeilen und
  verschiedene Jobs, wie die Zeilen als Gesamtzahl nennen. Den Exit-Code fragt er nicht
  ab: Ein Fehler in release-notes gehört zu dieser Gruppe. Ohne Fix gibt es unter uutils
  in 20 von 20 Runden zusätzliche Zeilen, der Check greift also in der CI. Dazu manuell
  im Container `ubuntu:26.04`: 10 Läufe der Gruppe install und ein voller Lauf.
- AC-2: manuell im Container `ubuntu:26.04`: eine Arbeitskopie, deren Sperre wieder
  `mkdir` nutzt. Ihr Lauf muss mit der Fehlerzeile scheitern. Der normale Lauf (AC-1)
  zeigt sie nicht.
- AC-3: der CI-Lauf nach dem Push auf `main` (Push nur nach Freigabe); Fortschrittszeilen
  im Log zählen.

### Einbettung

- Geändert werden nur `tests/template-sync/run.sh` und `tests/template-sync/runner.sh`.
  `tests/` ist kein Plugin-Inhalt (`scripts/version-rule.py`): keine neue Version, kein
  CHANGELOG-Eintrag.
- Die Skripte des Kits und des Templates nutzen `mkdir` nirgends als Sperre (geprüft);
  Projekte sind nicht betroffen.
- Seit F-098 lief install/bash in 5 von 10 CI-Läufen doppelt; 4 davon waren falsch grün,
  weil das zweite Ergebnis das erste überschrieb. Einen echten Fehler im heutigen Stand
  verdeckte das nicht: Der volle Lauf ist auf dem Mac und unter `ubuntu:24.04` grün.
- Warum install/bash: Job 2 ist der erste, um den zwei Lanes zugleich konkurrieren. Im
  Container lief auch install/dash bis zu dreimal — jeder Job kann es treffen, wenn
  Lanes gleichzeitig dieselbe Sperre erreichen.
- F-098 nahm an, dass `mkdir` genau einmal gelingt. F-098 bleibt `DONE` und unverändert;
  die Korrektur steht hier. Keine Folge-Nummer.

### Offene Fragen

Keine.

### Entscheidungen

- 2026-12-02 — Sperre per noclobber-Datei statt `mkdir`: Die Shell legt die Datei selbst
  exklusiv an, ohne externes Programm. Verworfen: GNU-`mkdir` erzwingen (`gnumkdir`
  gibt es nur auf Ubuntu); Jobs fest auf Lanes verteilen (verliert die Lastverteilung aus
  F-098); die PID-Diagnose der ersten Skizze (die Ursache ist ohne sie belegt).
- 2026-12-02 — Der Wächter (AC-2) kommt trotz atomarer Sperre: Vier CI-Läufe waren
  falsch grün. Läuft ein Job doppelt, soll der Lauf rot werden, statt ein Ergebnis still
  zu überschreiben.

## Plan

- **Größe:** S — zwei Dateien, unter 60 Zeilen; die Ursache ist belegt, die Lösung liegt
  auf der Hand; eine Stelle (der Testlauf).
- **Ansatz:**
  - `run.sh`: Hilfsfunktion `claim FILE` legt FILE in einer Subshell mit `set -C` an und
    scheitert, wenn es FILE schon gibt; ein Kommentar sagt, warum nicht `mkdir`. Die
    Lane beansprucht Jobs damit (`claim/N` wird eine Datei) und vermerkt das Ende mit
    `claim done/N`. Scheitert das, legt sie `twice/N` an und meldet „ran more than
    once“. Die Zusammenfassung zählt je `twice/N` eine Fehlerzeile. Die Kommentare zu
    `claim/` und `done/` ziehen nach.
  - `runner.sh`: Check „runner: every job runs once“ (verschachtelter Lauf
    release-notes mit `TEST_JOBS=3`).
  - Prüfen: `just check` auf dem Mac; AC-1 und AC-2 im Container `ubuntu:26.04`
    (Skripte im Scratchpad); AC-3 nach Commit und Push, beides nur nach Freigabe.
- **Erkennung:** keine neuen Frameworks, Dependencies oder Werkzeuge.

## Verlauf

### F-101 — fertig 2026-12-02

- **Umgesetzt:** `tests/template-sync/run.sh` vergibt Jobs über die Hilfsfunktion
  `claim`: Sie legt eine Datei in einer Subshell mit `set -C` an und gelingt nur, wenn es
  die Datei noch nicht gibt. Die Lane beansprucht damit `claim/N` und nach dem Job
  `done/N`. Scheitert das zweite, legt sie `twice/N` an; die Fortschrittszeile sagt „ran
  more than once“, die Zusammenfassung zählt die Fehlerzeile. `tests/template-sync/runner.sh`
  hat den Check „runner: every job runs once“: ein verschachtelter Lauf der Gruppe
  release-notes mit drei Jobs gleichzeitig.
- **Entscheidungen:** Der neue Check zählt die Jobs aus der Fortschrittszeile statt fest
  drei, weil die Zahl von den installierten Shells und awk-Varianten abhängt, und fragt
  den Exit-Code nicht ab, weil ein Fehler in release-notes zu dieser Gruppe gehört. Ein
  doppelter Job fällt über die zusätzliche Zeile auf.
- **Abweichung vom Plan:** Der Abschnitt Tests verlangte zu AC-1 „endet mit 0 und genau
  drei Fortschrittszeilen“; an die Entscheidung oben angeglichen (Befund des
  unabhängigen Reviews).
- **Funde:** AC-3 steht aus — Beleg mit dem ersten CI-Lauf nach dem Push. EC-2 (Git
  Bash unter Windows) ist ungeprüft, nicht Teil der Abnahme.
- **Abschluss:** AC-3 ist mit dem ersten CI-Lauf nach dem Push belegt; F-101 ist `DONE`.
