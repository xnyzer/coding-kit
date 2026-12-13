---
id: F-117
title: Geprüfte Releases per Tag für alle Module, Archive für Rust und Go
type: feature
status: DONE
size: L
created: 2026-12-12
done: 2026-12-13
depends-on:
superseded-by:
---

# F-117 — Geprüfte Releases per Tag für alle Module, Archive für Rust und Go

## Erfassung

**Problem:** Ein Rust-Programm, das andere nutzen sollen, braucht fertige Archive je
Betriebssystem, mit Prüfsummen und den Lizenzhinweisen seiner Abhängigkeiten. Das Template
bietet dafür nichts. Ein Downstream-Projekt hat Skripte, Rezepte und einen Release-Workflow
von Hand gebaut; das nächste fängt wieder bei null an.

**Ziel:** Als Nutzer möchte ich für ein Rust-Projekt einen geprüften Release-Weg aus dem
Template beziehen, damit ein Tag genügt, um Archive für alle Zielsysteme zu
veröffentlichen, ohne dass ich Skripte und Workflow selbst baue.

**Zuschnitt (2026-12-13):** Aus „Release-Pakete für Rust“ wird ein gemeinsamer Rahmen für
alle Module: Ein Tag wird geprüft und mit dem Text aus dem Changelog veröffentlicht. Rust
und Go hängen Archive je System an, die anderen Module veröffentlichen ohne Dateien.

**Ergänzung (2026-12-13):** Ein auf dem eigenen Rechner gebautes Programm enthält Pfade mit
dem Benutzernamen, in Go immer, in Rust über die Pakete. Der Regeltext warnt nur davor.
`just dist` soll sie entfernen.

**Lösungsskizze:**
- Ein Katalog-Fragment `release` bringt Regeltext und, als neue Fähigkeit von Fragmenten,
  eine eigene Workflow-Datei mit.
- `just release-check vX.Y.Z` prüft in jedem Modul Tag, Version und Changelog.
- `just dist` baut in rust und go Archiv, Prüfsumme und Lizenzhinweise.
- Veröffentlicht wird in einem Schritt: `gh release create` mit Dateien legt selbst einen
  Entwurf an, lädt hoch und veröffentlicht dann. Das passt zu unveränderlichen Releases
  (F-114).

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

## Spezifikation

**Begriffe:** Ein *Release* ist ein veröffentlichter Stand auf GitHub zu einem Tag
`vX.Y.Z`. Ein *Archiv* ist eine `.tar.gz` (Windows: `.zip`) mit dem fertigen Programm für ein
System. *Lizenzhinweise* sind die Lizenztexte aller Pakete, die im Programm stecken.

**Stories, nach Priorität:**

1. Als Maintainer pushe ich einen Tag und bekomme ein geprüftes Release mit dem Text aus
   meinem Changelog, egal welches Modul das Projekt hat.
2. Als Nutzer eines Rust- oder Go-Programms lade ich ein Archiv für mein System herunter
   und kann es ohne Toolchain starten.
3. Als Maintainer erfahre ich vor dem Tag, was am Release nicht stimmt, weil sich ein Tag
   danach nicht mehr verschieben lässt.

**Regeln und Beispiele:**

- R1 — Alles oder nichts. Beispiel: alle Systeme grün → Release mit allen Archiven.
  Gegenbeispiel: Windows scheitert → kein Release, auch kein Entwurf. Grund: In ein
  unveränderliches Release lässt sich nichts nachreichen.
- R2 — Ein Release braucht einen Text. Beispiel: `## [1.2.0] - 2026-12-13` mit Inhalt →
  gut. Gegenbeispiele: Abschnitt fehlt, ist leer oder hat kein Datum → abgelehnt.
- R3 — Tag und Projekt nennen dieselbe Version. Beispiel: `v1.2.0` und `1.2.0` in
  `Cargo.toml`, `package.json` oder `pyproject.toml`. Go und docs-only haben keine Version
  in einer Datei, dort zählt nur der Tag.
- R4 — Nur der letzte Job darf schreiben, und in ihm läuft kein Code aus dem Projekt oder
  aus fremden Paketen.
- R5 — Wer nicht veröffentlicht, merkt nichts. Gegenbeispiel: ein Projekt ohne das Fragment
  bekommt keinen Workflow.

**Abnahmekriterien:**

- [x] AC-1 — Gegeben ein Projekt mit beliebigem Modul, wenn `just release-check v1.2.0`
  läuft, dann endet es mit 0, wenn der Tag die Form `vX.Y.Z` hat, die Version des Projekts
  dazu passt und `CHANGELOG.md` einen datierten Abschnitt mit Inhalt hat. Negativfall:
  Passt etwas nicht, endet es mit einem Fehler, der nennt, was wo zu ändern ist. Es ändert
  nie eine Datei, und das Argument wird nie als Befehl ausgeführt.
  — belegt: Testgruppe `release` (Skript und Rezepte aller Module, 13 ungültige Tags,
  feindliche Argumente, unveränderte Dateien), 33 eingebaute Fehler alle erkannt;
  `just release-check` im echten Lauf in gerenderten Projekten aller fünf Module.
- [x] AC-2 — Gegeben das Fragment `release` im Projekt und Host `github`, wenn das Template
  gerendert wird, dann gibt es `.github/workflows/release.yml`, und actionlint ist grün.
  Negativfall: ohne das Fragment oder auf `azure` und `git` entsteht keine Datei; verlässt
  das Fragment das Projekt, bietet der Abgleich das Entfernen an. Der Validator meldet eine
  Workflow-Datei im Katalog ohne zugehöriges Fragment.
  — belegt: Testgruppe `render` (mit und ohne Fragment, Hosts github, git, azure, Abgleich
  beim Hinzukommen und Wegfallen); actionlint über beide gerenderten Fassungen; der
  Validator meldet eine Datei ohne Fragment.
- [x] AC-3 — Gegeben ein gepushter Tag `vX.Y.Z`, wenn der Workflow läuft, dann prüft er den
  Stand des Tags mit `just check` und `just release-check` und legt danach das Release mit
  dem Text des Changelog-Abschnitts an. Negativfall: Ist das Gate rot, die Prüfung
  gescheitert oder ein Bau fehlgeschlagen, entsteht weder Release noch Entwurf.
  — belegt: Echtprobe auf GitHub. Guter Tag: Release mit dem Text aus der `CHANGELOG.md`;
  falsche Version (zweimal) und ein auf Linux gescheiterter Bau: weder Release noch Entwurf.
- [x] AC-4 — Gegeben der Workflow, dann hat nur der Job zum Veröffentlichen
  `contents: write`; er checkt nichts aus und führt nur `gh` aus. Alle anderen Jobs lesen
  nur. Actions stehen mit Commit-SHA da wie in `ci.yml`, der Tag kommt als Umgebungsvariable
  an, nie als Text im Befehl, und der Workflow nutzt keinen Cache.
  — belegt: Testgruppe `render` liest Rechte, Auslöser, Action-Versionen, Cache und die Wege
  des Tags aus beiden Fassungen; 31 eingebaute Fehler alle erkannt.
- [x] AC-5 — Gegeben ein Rust-Projekt mit Programm, wenn `just dist` läuft, dann liegt in
  `dist/` ein Archiv für das System des Rechners mit Programm, README, Lizenzdateien,
  Changelog und Lizenzhinweisen sowie dessen SHA-256-Datei; mit Namen baut es die genannten
  Systeme (`just dist macos-arm64 macos-x64`). Gebaut wird mit dem Rust aus `mise.toml` und
  `--locked`. Negativfall: Bei veralteter `Cargo.lock` bricht es ab und
  ändert nichts. Ein Projekt ohne Programm (Bibliothek) bekommt keine Archive, sein Release
  erscheint trotzdem.
  — belegt: Testgruppe `dist`; echte Läufe auf macOS (beide Systeme) und in Linux-Containern
  (ARM, x86-64), auch mit Workspace, Bibliothek und veralteter `Cargo.lock`.
- [x] AC-6 — wie AC-5 für go, mit dem Go aus `mise.toml`; die Abhängigkeiten müssen zur
  `go.sum` passen, sonst bricht es ab.
  — belegt: Testgruppe `dist-go`; echte Läufe auf macOS (alle fünf Systeme) und in
  Linux-Containern (ARM, x86-64), auch mit Bibliothek, `vendor`-Ordner und geänderter `go.sum`.
- [x] AC-7 — Gegeben ein Archiv, dann enthalten seine Lizenzhinweise den Lizenztext jedes
  Pakets, das für dieses System im Programm steckt, und den der Standardbibliothek von Rust
  bzw. Go. Welche Lizenzen erlaubt sind, steht weiter nur in `license-policy.txt`.
  Negativfall: Ein Paket ohne erkennbare oder mit nicht erlaubter Lizenz bricht `just dist` ab.
  — belegt: Testgruppen `dist` und `dist-go`; in der Echtprobe fehlt in keinem der zehn Archive
  ein Paket, verglichen mit dem Abhängigkeitsbaum des Systems. Verbotene und fehlende
  Lizenzen brechen im echten Lauf ab.
- [x] AC-8 — Gegeben ein Tag in einem Rust- oder Go-Projekt, wenn der Workflow läuft, dann
  baut er fünf Archive: macOS (Apple Silicon, Intel), Linux (x86-64, ARM; ohne Bezug zu
  einer bestimmten Distribution) und Windows (x86-64). Vor dem Packen läuft auf jedem
  Rechner `just test`. Ein Projekt streicht ein System, indem es den Eintrag löscht; der
  nächste Abgleich lässt das so.
  — belegt: Echtprobe in beiden Sprachen; gestrichenes System im nachgestellten Abgleich.
- [x] AC-9 — Gegeben ein Projekt mit python, ts-node oder docs-only, wenn der Workflow
  läuft, dann erscheint das Release ohne Dateien, und es starten keine Jobs auf macOS oder
  Windows.
  — belegt: Echtprobe mit der Workflow-Datei, die python, ts-node und docs-only gleich
  bekommen: Release ohne Dateien, Jobs nur auf Linux.
- [x] AC-10 — Gegeben ein abgebrochener Lauf, wenn man den Workflow von Hand mit einem
  vorhandenen Tag startet, dann veröffentlicht er diesen Stand. Negativfall: Gibt es das
  Release schon, sagt er das und ändert nichts.
  — belegt: Echtprobe. Lauf abgebrochen, von Hand gestartet: Release mit fünf Archiven; bei
  vorhandenem Release endet der Lauf mit „exists already“ und ändert nichts.
- [x] AC-11 — Gegeben ein neues oder bestehendes Projekt, dann fragen define-requirements,
  choose-stack und update-conventions, ob es Versionen veröffentlicht; Ja bringt das
  Fragment, ein dauerhaftes Nein wird wie bei den anderen Eigenschaften vermerkt. Der
  Regeltext beschreibt: Aufbau der `CHANGELOG.md`, den Ablauf vor dem Tag, was nach einem
  gescheiterten Lauf zu tun ist, und wie Nutzer ein Archiv prüfen.
  — belegt: Testgruppe `detect` (Frage offen, mit Wortlaut), Katalogzeile; Regeltext gegen
  die Liste gelesen.
- [x] AC-12 — Gegeben zwei öffentliche Wegwerf-Repos (Rust, Go) mit Repo-Schutz, wenn dort
  ein Tag gepusht wird, dann erscheint ein unveränderliches Release mit fünf Archiven,
  `gh release verify` bestätigt es, und die Archive starten auf macOS (ARM) und in einem
  Linux-Container. Negativprobe: ein Tag mit falscher Version veröffentlicht nichts.
  — belegt: Echtprobe in zwei Repos mit Schutz; `gh release verify` bestätigt die Releases, die
  Programme starten auf macOS, unter Linux und auf Windows; falsche Version ohne Release.
- [x] AC-13 — Gegeben die Versionsregel, dann stehen Version 3.19.0 und ein
  CHANGELOG-Abschnitt mit `### Template`, der auch EC-7 erklärt. cargo-about steht in fester
  Version da, und das Renovate des Kits listet neue Versionen. `just check-all` ist grün.
  — belegt: `just check-all` (14.500 Prüfungen), `just version-rule --since origin/main`;
  Renovate findet im lokalen Lauf die neue Version von cargo-about.
- [x] AC-14 — Gegeben ein Rust- oder Go-Projekt, wenn `just dist` auf macOS, Linux oder
  Windows läuft, dann steht der Pfad des Home-Ordners in keinem Programm der Archive.
  Ausgenommen sind Pfade aus mitgebautem C-Code; das Fragment nennt die Grenze.
  — belegt: Programme beider Sprachen durchsucht, auf macOS, in Linux-Containern und aus der
  Echtprobe (Windows eingeschlossen): vorher Pfade in allen fünf Rust-Programmen, jetzt in
  keinem. Testgruppen `dist` und `dist-go`, 60 eingebaute Fehler alle erkannt.

**Randfälle:**

- EC-1 — Ein Lauf scheitert nach dem Push des Tags → der Tag bleibt, er lässt sich nicht
  verschieben. Lag es an GitHub: von Hand neu starten. Lag es am Code: nächste
  Patch-Version. Das Fragment verlangt deshalb `just release-check` vor dem Tag.
- EC-2 — Vorabversion wie `v1.2.0-rc.1` → kein Lauf, `release-check` lehnt sie ab.
- EC-3 — Workspace mit mehreren Programmen → ein Archiv je System mit allen Programmen;
  haben die Pakete des Workspace verschiedene Versionen, bricht die Prüfung ab und nennt sie.
- EC-4 — Eine Rust-Abhängigkeit enthält C-Code → der Linux-Bau kann einen eigenen Compiler
  brauchen (`musl-tools`). Das Fragment nennt den Schritt; die Echtprobe prüft ihn.
- EC-5 — macOS oder Windows warnt vor dem heruntergeladenen Programm, weil es nicht signiert
  ist → das Fragment sagt es und was in die README gehört.
- EC-6 — Ein Paket liefert keine Lizenzdatei mit → cargo-about setzt den Standardtext ein,
  ohne den Namen des Rechteinhabers. Das Fragment nennt die Grenze.
- EC-7 — Ein Projekt hat schon ein eigenes Rezept `dist` oder `release-check` oder eine
  eigene `release.yml` → ein doppeltes Rezept lehnt just ab, die Workflow-Datei zeigt der
  Abgleich als Unterschied. Der CHANGELOG sagt, welche Fassung weichen muss.
- EC-8 — `CHANGELOG.md` hat einen Abschnitt `[Unreleased]` → wird übergangen.
- EC-9 — Intel-Mac als Entwicklerrechner → für cargo-about gibt es dort kein fertiges
  Programm; `just dist` scheitert mit der Meldung von mise. Der Workflow ist nicht
  betroffen, er baut das Intel-Archiv auf Apple Silicon.
- EC-10 — Tag auf einem Commit außerhalb von `main` (etwa eine ältere Linie) → erlaubt, wenn
  die Prüfungen grün sind; „Latest“ bestimmt GitHub.
- EC-11 — Privates Repo → jeder Job kostet Minuten, macOS etwa das Zehnfache von Linux. Das
  Fragment sagt es.
- EC-12 — Ein Rust-Projekt setzt Compiler-Schalter unter `[build]` in `.cargo/config.toml`
  → Cargo übergeht sie in `just dist` jetzt auf jedem System, nicht nur für Windows.
  `MODULE.md` und CHANGELOG nennen den Platz, an dem sie wirken (`[target.'cfg(all())']`).

**Nicht-Ziele:**

- Veröffentlichen auf crates.io, PyPI, npm oder als Container-Image — eigene Aufgaben,
  sobald ein Projekt es braucht.
- Dateien an Releases von python und ts-node.
- Installer, Homebrew, Signieren und Beglaubigen für macOS und Windows.
- Vorabversionen, automatisches Hochzählen der Version, erzeugte Changelogs.
- Releases auf Azure, GitLab und Forgejo (→ F-053, F-054); `just release-check` und
  `just dist` laufen dort von Hand.
- Eigene Herkunftsnachweise (Attestations) und Stücklisten (SBOM): Für unveränderliche
  Releases stellt GitHub den Nachweis selbst aus.
- Der Release-Workflow des Kits bleibt, wie er ist.

**Tests:**

- AC-1: neue Testgruppe mit kleinen Projekten je Modul — passend, falsche Form, falsche
  Version, Abschnitt fehlt, leer, ohne Datum, feindliches Argument; per Sabotage bewiesen.
- AC-2, AC-9: Render-Tests mit und ohne Fragment, je Host und Modul; actionlint über die
  gerenderte Datei; Validator-Test für eine Datei ohne Fragment.
- AC-3, AC-10: Workflow-Datei gegen die Regeln geprüft (Abhängigkeiten der Jobs, Auslöser);
  das Verhalten belegt die Echtprobe.
- AC-4: Render-Test liest Rechte und Action-Versionen aus der Datei; per Sabotage bewiesen.
- AC-5 bis AC-7: Rezepte mit Stellvertretern für die Werkzeuge; dazu echte Läufe auf macOS
  und in Linux-Containern (ARM, x86-64), Inhalt der Archive ausgelesen, Prüfsumme
  nachgerechnet, veraltete Lock-Datei.
- AC-8, AC-12: Echtprobe auf GitHub in den Wegwerf-Repos, jeder Schritt nach außen einzeln
  freigegeben.
- AC-11: Testgruppe `detect` (offen, vorhanden, abgelehnt); Regeltext manuell gegen die Liste.
- AC-13: `just version-rule --since origin/main`, `just check-all`, Renovate lokal über eine
  Kopie des Repos.
- AC-14: echte Läufe auf macOS und in einem Linux-Container, die Programme nach dem Pfad des
  Home-Ordners durchsucht; Windows in der Echtprobe. Die Schalter prüft die Testgruppe
  `dist`, per Sabotage bewiesen.

**Einbettung:**

- Vertrag: MANIFEST § Standards fragments (neu: Workflow-Datei eines Fragments), § Module
  contract (Rezepte `release-check` und `dist`), § Core-managed files (Prüf-Skript);
  `template-sync.sh`, `scripts/validate.py`.
- Template: Katalog (`release.md`, Workflow-Datei, README), Prüf-Skript im Core, die
  justfiles von Core, rust, go, python und ts-node, `MODULE.md` von rust und go,
  `.gitignore`-Teile (`dist/`).
- Skill: choose-stack beschreibt den CI-Teil von Fragmenten und braucht einen Satz zur
  Workflow-Datei (über `/add-skill`). Die Frage nach der Eigenschaft kommt ohne
  Skill-Änderung aus dem Katalog.
- Kit: `renovate.json`, `docs/renovate-preset.md`, README, CHANGELOG, Tests.
- Bestehende Projekte: Jedes bekommt das Prüf-Skript und das Rezept und wird einmal nach der
  Eigenschaft gefragt. Ohne Ja ändert sich sonst nichts.
- F-076 (Monorepos): EC-3 gilt für einfache Workspaces; mehrere Programme mit eigenen
  Versionen bleiben dort.

**Offene Fragen:** keine blockierenden.

**Entscheidungen:**

- 2026-12-13 — Eigene Rezepte und eigener Workflow statt dist. Grund (im echten Lauf
  gesehen, dist 0.34.0): Der erzeugte Workflow macht `just check` rot und darf nicht von Hand
  geändert werden, er gibt jedem Job Schreibrechte, nimmt das Rust des GitHub-Rechners statt
  das des Projekts, und dist ändert eine veraltete `Cargo.lock` still, statt anzuhalten.
  Empfehlung und Wahl des Nutzers.
- 2026-12-13 — Der Workflow ist eine eigene Datei, die ein Fragment mitbringt; Jobs in der
  `ci.yml` hätten den Auslöser für Tags in jedes GitHub-Projekt gebracht. Empfehlung und Wahl
  des Nutzers.
- 2026-12-13 — `CHANGELOG.md` mit datiertem Abschnitt ist Pflicht. Empfehlung und Wahl des
  Nutzers.
- 2026-12-13 — Fünf Systeme ab Werk. Empfehlung und Wahl des Nutzers.
- 2026-12-13 — Empfehlung war, nur Rust zu bauen und andere Module bei Bedarf; entschieden
  alle Module sofort. Wahl des Nutzers, ohne genannten Grund.
- 2026-12-13 — Archive nur für rust und go; python und ts-node veröffentlichen ohne Dateien.
  Empfehlung und Wahl des Nutzers.
- 2026-12-13 — Echtprobe in zwei öffentlichen Wegwerf-Repos. Empfehlung und Wahl des Nutzers.
- 2026-12-13 — Signieren und Beglaubigen für macOS bleibt weg. Grund: Es braucht ein
  bezahltes Apple-Konto, lässt sich ohne dieses nicht echt prüfen und verlangt Secrets in
  jedem Projekt. Der Ablauf lässt Platz für einen eigenen Job zwischen Bauen und
  Veröffentlichen. Empfehlung und Wahl des Nutzers.
- 2026-12-13 — Dateien gehen über den Zwischenspeicher des Laufs an einen letzten Job, statt
  dass jeder Bau-Job in einen Entwurf hochlädt (so im Projekt). Grund: Nur ein Job braucht
  Schreibrechte, und ein gescheiterter Lauf hinterlässt keinen Entwurf.
- 2026-12-13 — Ausgelöst wird das Fragment durch eine Eigenschaft („veröffentlicht
  Versionen“), nicht durch eine Datei. Grund: Ein Projekt soll vor dem ersten Release gefragt
  werden, wenn es noch keine `CHANGELOG.md` gibt.
- 2026-12-13 — Lokale Pfade werden entfernt, statt nur davor zu warnen, und zwar in F-117d
  statt in einer eigenen Aufgabe. Grund: Das Go-Rezept entsteht dort ohnehin, und 3.19.0
  erscheint so nie mit der Lücke. Preis: EC-12. Empfehlung und Wahl des Nutzers.

**Alternativen (verworfen):**

- dist nur als Packer — funktioniert, bringt aber ein weiteres Werkzeug mit eigener Config,
  um zwei Befehle (packen, Prüfsumme) zu sparen.
- Linux-Programme gegen glibc bauen — liefen nicht auf Distributionen, die älter sind als der
  Bau-Rechner.
- Eine `about.toml` mit eigener Lizenzliste je Projekt — zwei Listen, die auseinanderlaufen.
  Im Probelauf ließ sich die Config aus `license-policy.txt` erzeugen.

## Plan

**Größe:** L — Vorlage für andere Projekte und eine Erweiterung des Vertrags; geschätzt 25
Dateien und 1200 Zeilen, Tests eingeschlossen. Windows und das Veröffentlichen lassen sich nur
auf GitHub prüfen.

**Ansatz:** Drei Teile mit klarer Aufgabe.

- **Core-Skript `scripts/release.sh`** mit drei Befehlen: `check` (Tag, Version, Changelog),
  `notes` (Text des Abschnitts) und `pack` (Ordner → Archiv mit README, Lizenzdateien,
  Changelog und SHA-256-Datei). Es weiß nichts über Sprachen. Was ein Modul besonders macht,
  steht in seinem justfile und wird dem Skript übergeben, so wie heute bei `license-check`.
- **Rezepte:** `release-check` in allen justfiles, `dist` nur in rust und go. Beide benutzen
  dieselben Namen für Systeme (`macos-arm64`, `macos-x64`, `linux-x64`, `linux-arm64`,
  `windows-x64`), das Modul übersetzt sie. So heißen Archive in beiden Sprachen gleich, und
  ein Workflow reicht für alle Module.
- **Fragment `release`** mit einer Workflow-Datei und drei Jobs: *check* (nur lesen: Gate,
  Prüfung, Text), *build* (nur lesen: Tests und `just dist` auf vier Rechnern; entfällt, wenn
  das justfile kein `dist` hat) und *publish* (darf schreiben: nur `gh`, kein Checkout).

Im Probelauf belegt: actionlint ist mit diesem Aufbau grün; `cargo build --bins` in einen
eigenen Ordner liefert genau die Programme, bei einer Bibliothek keine; Go baut alle fünf
Systeme von einem Rechner; die Lizenzhinweise entstehen in beiden Sprachen aus vorhandenen
Mitteln, bei Rust mit der erlaubten Liste aus `license-policy.txt`.

Verworfen:
- Je Modul ein eigener Workflow — drei fast gleiche Dateien, die auseinanderlaufen.
- Die Liste der Systeme im justfile statt im Workflow — dann müsste ein Job sie erst
  berechnen; als Text im Workflow ist sie lesbar und lässt sich kürzen.

### F-117a — Prüfung vor dem Tag, für alle Module

- `core/scripts/release.sh` mit `check` und `notes`; Zeile im MANIFEST (§ Core-managed files).
- Rezept `release-check` in den justfiles von Core, rust, go, python und ts-node: Das Modul
  nennt die Versionen seines Projekts (Cargo, uv, `package.json`), go und docs-only keine.
- MANIFEST § Module contract (Standard-Rezepte) und `scripts/validate.py`: `release-check`
  ist in jedem justfile Pflicht.
- Neue Testgruppe `release`: je Modul passend und unpassend, feindliches Argument, dash und
  bash; per Sabotage bewiesen.
- Version 3.19.0, CHANGELOG „— unveröffentlicht“ mit `### Template`.
- Erfüllt AC-1, EC-2, EC-3 und EC-8. Für sich nutzbar: Jedes Projekt kann vor einem Tag prüfen.

### F-117b — Fragment `release` mit eigenem Workflow

- Vertrag: Neben `<name>.md` darf `<name>.workflow.yml` liegen. Steht das Fragment im Projekt
  und ist der Host `github`, wird daraus `.github/workflows/<name>.yml`, verwaltet wie andere
  Template-Dateien. MANIFEST § Standards fragments, `template-sync.sh render`, Validator.
- `modules/standards/release.md` (Regeltext nach AC-11 und den Randfällen), Katalogzeile mit
  der Eigenschaft „veröffentlicht Versionen“ und `release.workflow.yml` mit den drei Jobs.
- Skill choose-stack: ein Satz zur Workflow-Datei, über `/add-skill`.
- `renovate.json` des Kits liest die Action-Versionen auch aus `*.workflow.yml`; ein Satz in
  `docs/renovate-preset.md`.
- Tests: `render` (mit und ohne Fragment, je Host; Rechte, Action-Versionen wie in `ci.yml`,
  kein Cache), `detect` (offen, vorhanden, abgelehnt), Abgleich beim Hinzukommen und
  Wegfallen; actionlint über die gerenderte Datei.
- Erfüllt AC-2, AC-4, AC-9 und AC-11, dazu AC-3 und AC-10 im Aufbau. Danach können Projekte
  mit python, ts-node und docs-only veröffentlichen.

### F-117c — Archive für Rust, mit Echtprobe

- `release.sh pack`; Rezept `dist` im Modul rust: Standardbibliothek des Zielsystems holen,
  mit `--locked` bauen, Lizenzhinweise mit cargo-about erzeugen (feste Version im justfile,
  wie cargo-fuzz; erlaubte Lizenzen aus `license-policy.txt`), die der Standardbibliothek aus
  der Toolchain dazulegen, packen.
- Vorlage für den Text der Lizenzhinweise als Datei des Moduls; `dist/` in `gitignore.part`;
  `MODULE.md`, `CODING-STANDARDS.part.md`; Renovate-Regel für cargo-about im Kit.
- Abschnitt „Archive“ im Fragment `release`: C-Code und `musl-tools` (EC-4), Warnung bei
  nicht signierten Programmen und was in die README gehört (EC-5), Pakete ohne Lizenzdatei
  (EC-6).
- Echte Läufe: macOS beide Systeme, Linux in Containern (ARM, x86-64), mit einem Paket, das
  C-Code enthält (EC-4).
- Echtprobe im ersten Wegwerf-Repo: guter Tag, Tag mit falscher Version, roter Bau, Start von
  Hand mit vorhandenem Release, dazu ein Tag mit der Fassung ohne Archive (AC-9). Anlegen,
  Schutz und jeder Push einzeln freigegeben.
- Erfüllt AC-5, AC-7, AC-8 und AC-12 für Rust, dazu AC-3 und AC-10 im echten Lauf.

### F-117d — Archive für Go, mit Echtprobe und Abschluss

- Rezept `dist` im Modul go: ohne C-Compiler bauen (`CGO_ENABLED=0`, abschaltbar),
  Lizenzhinweise mit dem vorhandenen go-licenses je System, Lizenz von Go dazu, packen.
- `MODULE.md`, Fragment des Moduls, Tests mit Stellvertretern.
- Lokale Pfade aus den Programmen entfernen (AC-14): go baut mit `-trimpath`, rust ersetzt
  den Home-Ordner durch `~`. Die Warnung im Fragment `release` und der Absatz zu
  Compiler-Schaltern in `MODULE.md` ziehen nach.
- Echtprobe im zweiten Wegwerf-Repo: guter Tag, Archive starten. Im ersten Repo ein weiterer
  Tag mit dem geänderten Rust-Rezept, wegen Windows.
- README des Kits, CHANGELOG mit dem Hinweis zu eigenen Rezepten und Workflows (EC-7),
  `just check-all`.
- Erfüllt AC-6, AC-7, AC-8, AC-12 für Go, AC-13 und AC-14.

**Erkennung:** entfällt für das Kit, das selbst kein neues Werkzeug bekommt.
**Neue Dependencies in Projekten:** cargo-about (MIT OR Apache-2.0) als Werkzeug, geholt nur
von `just dist`; die Actions `upload-artifact` und `download-artifact` von GitHub (MIT) im
Release-Workflow. **Neue Endpunkte, Config:** keine; der Workflow braucht kein eigenes Secret.

**Bekannte Grenze:** cargo-about ist auf die genaue Version festgelegt, aber ohne Prüfsumme,
weil es wie cargo-fuzz nicht in `mise.lock` steht. Dafür installiert es kein Projekt, das
nichts veröffentlicht. Der Job, in dem es läuft, hat keine Schreibrechte und keine Secrets.

## Verlauf

### F-117a — fertig 2026-12-13

**Umgesetzt:** `just release-check vX.Y.Z` gibt es in jedem Modul. Das Core-Skript
`scripts/release.sh` prüft die Form des Tags, den datierten Abschnitt in `CHANGELOG.md` und
die Versionen, die das Rezept ihm übergibt; `release.sh notes` gibt den Text des Abschnitts
aus. Es kennt keine Sprache: rust liest die Versionen aller Pakete mit `cargo tree`, python
mit `uv version`, ts-node aus der `package.json`, go und docs-only nennen keine. Changelog-
und Versionsfehler kommen zusammen, geändert wird nichts. Das Rezept gehört zum Standardsatz
im MANIFEST, der Validator verlangt es in jedem justfile. Neue Testgruppe `release`. Version
3.19.0.

**Entscheidungen:**
- `release-check` gehört nicht zu `just check`: Ein Projekt ohne Releases braucht keine
  `CHANGELOG.md`.
- Das Rezept steht hinter `bump-tools`, nicht am Ende der Datei. Im nachgestellten Abgleich
  gab das Ende bei docs-only, python und ts-node einen Konflikt, sobald ein Projekt dort
  eigene Rezepte hat.
- Codeblöcke und HTML-Kommentare zählen nicht als Überschriften; einer ohne Ende ist ein
  Fehler, statt den Text still abzuschneiden.

**Abweichung vom Plan:** keine.

**Funde:** Das unabhängige Review fand drei Punkte, alle nachgestellt und behoben:
abgeschnittener Text bei einer Überschrift im Codeblock, ein Kommentar als einziger Inhalt,
eine unklare Meldung bei fehlender Version in ts-node. EC-3 ist an einem echten Workspace mit
zwei Paketen geprüft.

### F-117b — fertig 2026-12-13

**Umgesetzt:** Das Katalog-Fragment `release` bringt Regeltext und auf GitHub den Workflow
`release.yml`. Ein Tag `vX.Y.Z` durchläuft erst das Gate und `just release-check`, dann
veröffentlicht ein eigener Job mit dem Text aus der `CHANGELOG.md`; nur dieser darf
schreiben, und er checkt nichts aus. Neu im Vertrag: Aus `<name>.workflow.yml` neben einem
Fragment wird `.github/workflows/<name>.yml`. Das Fragment hängt an der Eigenschaft „project
publishes numbered versions“. Renovate liest die neue Datei mit (im lokalen Lauf belegt).

**Entscheidungen:**
- Ob ein Projekt Archive baut, entscheidet der Render am Rezept `dist` des Moduls (Blöcke
  `archives` und `no-archives`), nicht der Workflow zur Laufzeit. Ein eigenes `dist` in einem
  anderen Modul löst so keine Bau-Jobs aus, und kein Job braucht eine Bedingung.
- Scheitert ein System, bauen die anderen weiter: Der Tag ist danach ohnehin verbraucht, und
  so zeigt ein Lauf alle Probleme.

**Abweichung vom Plan:** Der Bau-Job entfällt beim Rendern statt im Lauf. new-project und
`lock-check` kamen dazu. AC-9 wartet auf die Echtprobe, EC-4 bis EC-6 kommen mit den Archiven
in F-117c.

**Funde:** Das unabhängige Review fand vier Punkte; drei behoben (fehlender Workflow nach dem
Interview in new-project, Bau-Jobs durch ein eigenes `dist`, unbekannte Systeme in
`lock-check`, eine vorhandene Schwäche), der vierte steht im Plan von F-117c.

### F-117c — fertig 2026-12-13

**Umgesetzt:** `just dist [SYSTEM…]` baut im Modul rust je System ein Archiv mit allen
Programmen, README, Changelog, Lizenzdateien und Lizenzhinweisen, dazu die SHA-256-Datei.
Linux-Programme sind statisch (musl), Windows-Programme brauchen keine Laufzeitbibliothek von
Microsoft. Gepackt wird mit `release.sh pack`, ohne Benutzernamen und Attribute des Rechners.
`just notices` schreibt die Lizenztexte mit cargo-about; erlaubt ist, was die
`license-policy.txt` erlaubt, und jedes Paket des Programms muss im Ergebnis stehen. Das
Fragment `release` hat den Abschnitt „Archives“, nur für Module mit `dist`. Neue Testgruppe
`dist`. Echtprobe in einem Wegwerf-Repo mit Schutz: guter Tag, falsche Version, roter Bau,
abgebrochener Lauf, Start von Hand, Fassung ohne Archive. `gh release verify` bestätigt die
Releases; die Programme starten auf macOS, unter Linux und auf Windows.

**Entscheidungen:**
- Die Archive heißen nach Projekt und System, ohne Version: So bleibt ein Link auf das
  neueste Release gültig, und Go braucht keine Version in einer Datei.
- Eine `except`-Zeile der `license-policy.txt` gilt auch für die Hinweise, mit den Lizenzen,
  die das Paket nennt. Sonst wäre `just check` grün und `just dist` ohne Ausweg rot.
- Jeder Lauf baut von null, damit kein Programm eines früheren Standes ins Archiv gerät.

**Abweichung vom Plan:** `just notices` ist ein eigenes Rezept, weil `dist` sonst zu lang wäre.
Dazugekommen ist der Hinweis zu musl: Die C-Bibliothek steckt in jedem Linux-Programm, die
Lizenzdatei von Rust nennt sie nicht. Für Rust sind AC-7, AC-8 und AC-12 erfüllt, abgehakt
werden sie mit Go in F-117d.

**Funde:** Das unabhängige Review fand fünf Punkte, alle nachgestellt. Vier sind behoben,
darunter zwei Lücken in den Lizenzhinweisen: fremde Pakete mit `publish = false` und eigene
Lizenznamen (`LicenseRef-…`) fehlten still. Teils behoben: Bei einem Paket, das nur eine
Lizenzdatei hat, reicht die `except`-Zeile nicht, das sagt jetzt die Meldung. Das eigene Review
fand zwei (ZIP statt `.tar.gz` bei „windows“ im Projektnamen, ein verschluckter
Kopierfehler). Offen als Idee: Selbst gebaute Programme enthalten Pfade mit dem Benutzernamen;
der Regeltext warnt davor.

### F-117d — fertig 2026-12-13

**Umgesetzt:** `just dist [SYSTEM…]` im Modul go baut auf jedem Rechner alle fünf Systeme, ohne
C-Code, mit denselben Namen und demselben Packen wie rust. `just notices` sammelt die
Lizenztexte mit `scripts/notices.sh`: zuerst die Lizenzprüfung für das Zielsystem, dann alle
Lizenz- und Hinweisdateien der Module im Programm und die Lizenz von Go. Lokale Pfade bleiben
aus den Programmen heraus, in go mit `-trimpath`, in rust ersetzt `~` den Home-Ordner. README,
CHANGELOG, MANIFEST, Moduldoku und Fragment sind nachgezogen. Neue Testgruppe `dist-go`.
Echtprobe in zwei Wegwerf-Repos, am Ende mit der Endfassung.

**Entscheidungen:**
- Die Lizenzprüfung läuft in go je Zielsystem: Ein Windows-Programm kann Module enthalten, die
  das Gate auf macOS oder Linux nie sieht.
- Das Sammeln der Texte ist in go ein Skript statt eines Rezepts, weil just jede `{{` der
  Go-Vorlagen doppelt verlangt und der Text so kaum lesbar wäre.
- `just dist` hält in go an, wo Go ein Programm still wegließe: zwei mit demselben Namen oder
  eines aus C-Code. Cargo meldet gleiche Namen selbst als Warnung.
- `RUSTFLAGS` wirkt in `just dist` nicht, sonst fielen die eigenen Schalter weg.

**Abweichung vom Plan:** Die Lizenztexte kommen nicht aus go-licenses. Das Werkzeug kennt je
Paket nur eine Datei; eine zweite Lizenz und `NOTICE` fehlten. Es urteilt weiter über die
Erlaubnis.

**Funde:** Das unabhängige Review fand fünf Punkte, alle bestätigt und behoben: ein Programm aus
C-Code fehlte still, ein System ohne Programm beendete den ganzen Lauf, `RUSTFLAGS` hob die
Schalter auf, die empfohlene Suche nach dem Home-Pfad griff auf Windows nicht, und
kleingeschriebene Namen wie `Notice.txt` fehlten in den Hinweisen.
