---
id: F-099
title: Rust als volles Stack-Modul aufnehmen
type: feature
status: DONE
size: L
created: 2026-12-01
done: 2026-12-01
depends-on: F-058
superseded-by:
---

# F-099 — Rust als volles Stack-Modul aufnehmen

## Erfassung

**Problem:** Das Template hat kein Modul für Rust. Ein Rust-Projekt startet deshalb als
`docs-only`, mit selbst gebauten Checks und ohne Lizenzprüfung. Verbesserungen an
Rezepten und Configs für Rust kann es nicht über den Abgleich holen. Das nächste neue
Projekt ist in Rust.

**Ziel:** Als Nutzer möchte ich ein Rust-Projekt mit `/coding-kit:new-project` aufsetzen,
damit Toolchain, `just check`, Lizenzprüfung und Rust-Regeln von Anfang an stehen und
Änderungen am Modul über den Abgleich ankommen.

**Grundlage:** Ein Downstream-Projekt hat Modul, Sprachfragment und einen neuen
Lizenz-Parser entworfen. Die Unterlagen dazu sind nicht Teil des Repos.
- **Geprüft** in einer Wegwerf-Kopie des Kits: Rendern, Validator und Erkennung klappen,
  im Probeprojekt sind `just setup` und `just check` grün.
- **Nicht nachgestellt:** die Gegenproben (etwa `unwrap()`) und der Test mit echten
  Abhängigkeiten aus dem Entwurf.
- **Noch nirgends getestet:** die CI-Jobs und ein echter Lauf unter Windows.

**Lösungsskizze:**
- Volles Modul `rust` und Sprachfragment `rust-lang`:
  - Die Rust-Version für Entwicklung und CI kommt nur aus `mise.toml`, ohne
    `rust-toolchain.toml`. `rust-version` in `Cargo.toml` zieht mit.
  - `just check` prüft Format, clippy, Rust-Doku, Tests, Lizenzen sowie mit cargo-deny
    Quellen und Verbote. Lint-Warnungen von Compiler, clippy, Cargo und rustdoc sind
    Fehler, ebenso Warnungen zur `Cargo.toml`.
  - clippy nutzt die Gruppe `pedantic` ohne sieben Regeln, die vor allem stören.
- Zuerst der Lizenz-Parser im Core, weil die heutige Prüfung die Lizenzangabe von
  `rustix` ablehnt, obwohl MIT als Alternative erlaubt ist:
  - Er wertet bis zu 20 verschachtelte Klammerebenen aus. `<Lizenz> WITH <Ausnahme>` gilt
    als ein Name und muss so in der Freigabeliste stehen. Das ersetzt die Regel aus
    F-058, nach der beides nur als ganzer freigegebener Text galt (Entscheidung des
    Nutzers, 2026-12-01).
  - Namen aus mehreren Wörtern gehen weiter, auch in Ausdrücken
    (`MIT License OR Apache Software License`). Der Parser im Entwurf lehnt das ab.
  - Operatoren gelten ganz groß oder ganz klein geschrieben (aus F-078), anders als im
    Entwurf. Fehlerhafte Ausdrücke, gemischte Schreibweisen wie `And` und mehr als 20
    Klammerebenen bleiben ein Fund.
  - Neu in der Freigabeliste: `Unicode-3.0` und `Apache-2.0 WITH LLVM-exception`.
- Die Lizenzprüfung des Moduls darf nicht fälschlich grün sein. Im Entwurf passiert das
  in den ersten drei Fällen:
  - Scheitert das Auflisten der Abhängigkeiten oder bleibt es ganz leer, bricht sie ab,
    statt 0 Pakete zu melden (vgl. F-072).
  - Sie lässt nur die eigenen Pakete des Projekts aus, keine Bibliotheken aus lokalen
    Ordnern außerhalb. Die eigenen Pakete listet `cargo tree --depth 0` im selben Format
    wie die ganze Liste.
  - Sie prüft auch optionale Abhängigkeiten, die erst ein Cargo-Feature einschaltet
    (`--all-features`).
  - Das gilt auch mit Windows-Pfaden. Dort prüft der Entwurf das eigene Paket mit, ohne
    festgelegte Lizenz wäre der Check rot (nur simuliert).
- Kein `ci.part.yml`, damit auf allen Hosts dieselbe Prüfung läuft (vgl. F-057).
  `MODULE.md` beschreibt Tests auf macOS und Windows als Option für einzelne Projekte.
- `just audit` sucht mit cargo-deny bekannte Sicherheitslücken. Es braucht Netz und
  gehört nicht zu `check`. Ob es auch in der CI läuft, klärt F-087.
- `deny.toml` ist `managed`. `Cargo.toml` ist `seed`, auch ihre Lint-Regeln kommen also
  nicht über den Abgleich; der Kommentar darin sagt nichts anderes.
- Für Macs mit Intel-Chip gibt es cargo-deny nicht mehr als fertiges Binary, und
  `lock-check` meldet die Lücke. Sie steht in `MODULE.md` und im CHANGELOG unter
  „Known limitation“, wo `choose-stack` nach Erklärungen sucht.
- `MODULE.md` bekommt den Abschnitt `## Prerequisites` mit den Build-Werkzeugen je
  Betriebssystem. `new-project` und `choose-stack` zeigen ihn vor der Installation, und
  das Fragment `rust` nennt die Werkzeuge im Projekt.
- Der Render maskiert `"` und `\` der Beschreibung in `.toml`-, `.json`- und
  `.py`-Dateien. Der Fehler besteht schon bei Python und ts-node.
- Was mitziehen muss:
  - Kit-Tests: Drei Prüfungen nutzen `rust` als Beispiel für eine unbekannte Sprache,
    eine erwartet die alte Klammer-Regel. Dazu kommen eigene Tests für Rust.
  - Der Validator kennt Rust als Modul mit Lizenzprüfung. Ohne den Eintrag blieb er im
    Probelauf grün.
  - `choose-license` gleicht auch `Cargo.toml` an. Bei „TBD“ entfällt dort das Feld
    `license`.
  - Einrückung für `.rs` in der `.editorconfig`, README und MANIFEST. In
    `modules/README.md` stimmt der Satz nicht mehr, dass Module nie den Core ändern.
- Verworfen:
  - Ohne Modul starten: Das Projekt müsste später umstellen.
  - Nur das Sprachfragment: Dann fehlen die automatischen Prüfungen.
  - Ganze Lizenztexte statt Parser freigeben: Jede neue Schreibweise bräuchte eine Zeile.
  - Parser als eigene Nummer: Das Modul braucht ihn.
  - Tests auf macOS und Windows als Standard: Sie liefen nur auf GitHub und können in
    privaten Repos Minuten kosten. Die Cache-Action im Entwurf steht unter LGPL-3.0; ob
    die Lizenzregel auch für CI-Actions gilt, ist nicht festgelegt.

**Nicht-Ziele:** Monorepos (→ F-076) und Doppellizenzen für Projekte (→ F-100).

**Abhängigkeiten:** F-058 (fertig: Lizenzregel und Prüfskript). Aus F-078 kommt der Punkt
zur Kleinschreibung. F-072 und F-087 hängen inhaltlich daran, blockieren aber nicht.

**Noch zu analysieren (Websuche):**
- Welche Build-Werkzeuge Rust je Betriebssystem braucht, vor allem unter Windows mit Git
  Bash, und wo das Kit darauf hinweist.
- Wie streng die Lint-Regeln als Standard sein sollen (etwa `pedantic` und die
  Doku-Pflicht). Sie sind noch in keinem echten Projekt erprobt.
- Wie die Prüfung nur Laufzeit-Abhängigkeiten auflistet und die eigenen Pakete sicher
  erkennt (`cargo tree`, `cargo metadata` oder beides).
- Was SPDX zur Schreibweise der Operatoren sagt, und wie Namen mit „or“ ganz bleiben
  (etwa „… v2 or later“).
- Wie CodeQL Rust ohne Build prüft, und wie Renovate die Rust-Version in `mise.toml` und
  `Cargo.toml` anhebt.
- Ob jeder Projektname als Cargo-Paketname gültig ist, und wie Anführungszeichen und
  Backslashes aus der Beschreibung in `Cargo.toml` maskiert werden.
- Welche übrigen Punkte aus der Rechercheliste und welche ungeprüften Ideen aus den
  Unterlagen nötig sind oder eigene Aufgaben werden (etwa ein Build-Cache in der
  Core-CI).

## Spezifikation

Grundlage sind der Code-Stand vom 2026-12-01, eine Recherche in den offiziellen Dokus und
Versuche in Wegwerf-Projekten:
- **Parser:** Ein Prototyp bestand 40 Testfälle mit dash und bash (System-awk) und mit
  dash und mawk. Von den bestehenden Lizenz-Tests fällt nur der zur alten Klammer-Regel
  um.
- **Modul:** Mit den geplanten Lint-Regeln ist `just check` im Probeprojekt grün. Das
  gilt auch mit echten Abhängigkeiten, wenn Cargo nach `just setup` nicht mehr ins Netz
  darf. Die Beispiele aus R4 verhielten sich wie beschrieben; die Rot-Beispiele liefen
  bis auf die fehlende Doku noch mit den Lint-Regeln des Entwurfs.
- **Werkzeuge:** Renovate kann laut Quellcode die Rust-Version in `mise.toml` lesen.
  `rust-version` in `Cargo.toml` hebt es laut Doku nicht an. CodeQL unterstützt Rust ohne
  Build.

### Stories (nach Priorität)

1. Als Nutzer lege ich ein Rust-Projekt an, und Toolchain, Checks und Regeln stehen
   sofort.
2. Als Nutzer verlasse ich mich darauf, dass die Lizenzprüfung nie grün ist, obwohl eine
   verbotene Lizenz dabei ist oder nichts geprüft wurde.
3. Als Nutzer erfahre ich vor der Installation, welche Build-Werkzeuge mein Rechner
   braucht.
4. Als Nutzer bekomme ich das Modul oder die Sprachregeln vorgeschlagen, wenn ein
   bestehendes Projekt Rust nutzt.
5. Als Nutzer kann ich in der Projektbeschreibung Anführungszeichen und Backslashes
   verwenden, egal mit welchem Modul.

### Regeln mit Beispielen

**R1 — Lizenzangaben.** Die Prüfung vergleicht zuerst den ganzen Text und dann die mit
„; “ getrennten Listen aus Python. Ein freigegebener Name darf auch in einem Paar Klammern
stehen. Alles andere liest sie als Ausdruck: `AND` bindet stärker als `OR`, und Klammern
dürfen verschachtelt sein. Ein Name ist alles zwischen Operatoren und Klammern; mehrere
Leerzeichen zählen wie eines. `WITH` gehört zum Namen und verbindet dort genau eine Lizenz
mit einer Ausnahme. Operatoren sind ganz groß oder ganz klein geschrieben (SPDX 3.0.1).
Enthält eine Angabe ein großes `AND` oder `OR`, gehören „and“ und „or“ zu den Namen.
Fehlt ein Name, passen die Klammern nicht oder steht ein `WITH` falsch, ist die ganze
Angabe ein Fund, auch neben einer erlaubten Alternative. Nur ein ganz freigegebener Name
darf „with“ auch mehrmals enthalten.
- Erlaubt:
  - `(MIT OR Apache-2.0) AND Unicode-3.0`
  - `Apache-2.0 WITH LLVM-exception OR Apache-2.0 OR MIT`
  - `MIT License OR Apache Software License`
  - `MIT and ISC`
  - `MIT or GPL-3.0-only`
- Fund:
  - `(MIT OR Apache-2.0) AND GPL-3.0-only`
  - `GPL-2.0-only WITH Classpath-exception-2.0`
  - `MIT WITH LLVM-exception` (so nicht freigegeben)
  - `GNU General Public License v2 or later (GPLv2+)`
  - `MIT And ISC`, `MIT OR`, `(MIT` und `MIT Apache-2.0`
  - `MIT OR WITH LLVM-exception` und `MIT OR Apache-2.0 WITH`, obwohl MIT erlaubt ist

**R2 — Was geprüft wird.** Geprüft werden alle Laufzeit-Abhängigkeiten, für alle
Plattformen und mit allen Cargo-Features.
- Geprüft: Pakete aus crates.io, Bibliotheken aus lokalen Ordnern außerhalb des Projekts
  und optionale Abhängigkeiten, die erst ein Feature einschaltet.
- Nicht geprüft: die eigenen Pakete (im Workspace alle), Dev- und Build-Abhängigkeiten
  sowie Makro-Pakete (proc-macro) samt ihren Abhängigkeiten. Sie werden nicht
  ausgeliefert.

**R3 — Nie fälschlich grün.** Die Prüfung ruft `cargo tree` zweimal auf: für die eigenen
Pakete und für alle Laufzeit-Abhängigkeiten. Aus der zweiten Liste fallen nur Einträge
weg, die genau so auch in der ersten stehen.
- Rot: Einer der Aufrufe scheitert oder liefert eine leere Liste, oder eine Lizenzangabe
  enthält einen Zeilenumbruch. Tabulatoren gehören zur Angabe.
- Grün mit 0 geprüften Paketen: Beide Aufrufe klappen, und das Projekt hat keine
  Laufzeit-Abhängigkeiten.

**R4 — Lint-Regeln.** Jede Lint-Warnung von Compiler, clippy, Cargo und rustdoc ist ein
Fehler, ebenso jede Warnung, die `cargo fetch` zur `Cargo.toml` ausgibt.
`pedantic` ist an, nur diese sieben Regeln daraus sind aus: `assert_is_empty`,
`if_not_else`, `implicit_hasher`, `map_unwrap_or`, `match_same_arms`,
`must_use_candidate` und `similar_names`.
- Rot:
  - `unwrap()`, `println!` ohne Kennzeichnung und `#[allow]` ohne Grund
  - `unsafe` und verlustbehaftete Umwandlungen (`u64 as u8`)
  - eine ungenutzte Abhängigkeit, ein kaputter Doku-Link und eine öffentliche
    Schnittstelle ohne Doku
  - ein Tippfehler in der `Cargo.toml`, etwa `[lint.clippy]` statt `[lints.clippy]`
- Grün:
  - `expect("…")` mit Begründung, `#[expect(…, reason = "…")]` und `unwrap()` in Tests
  - Code, den nur eine der sieben abgeschalteten Regeln meldet, etwa
    `.map(…).unwrap_or(…)`

**R5 — Beschreibung.** In `.toml`-, `.json`- und `.py`-Dateien setzt der Render vor jedes
`"` und jeden `\` der Beschreibung einen Backslash. Gelesen ergibt das wieder den
eingegebenen Text.
- `Ein "schnelles" Werkzeug für C:\temp` bleibt in allen vier betroffenen Dateien gleich.
- In README und CLAUDE.md steht der Text unverändert.

### Abnahmekriterien

- [x] AC-1 — Gegeben die Freigabeliste der Vorlage, wenn `license-check.sh` die erlaubten
  Beispiele aus R1 prüft, dann ist es grün. Negativ: Jedes Fund-Beispiel aus R1 ist rot
  und wird mit Paket und Lizenz gemeldet. Das gilt auch für mehr als 20 Klammerebenen,
  ohne Absturz. — belegt: Skript-Tests
  in `license.sh` („passes: …“, „is a finding: …“ und 20, 21 und 5.000 Klammerebenen);
  jeder Fund endet mit Exit-Code 1 und nennt Paket und Lizenz.
- [x] AC-2 — Gegeben Angaben, die bisher erlaubt sind (einzelne Namen, „; “-Listen, Namen
  aus mehreren Wörtern in Ausdrücken, ganz freigegebene Texte und begründete Ausnahmen),
  wenn die neue Prüfung läuft, dann bleiben sie erlaubt. Negativ: GPL, AGPL und LGPL
  bleiben ohne erlaubte Alternative und ohne Ausnahme ein Fund. `license-policy.txt` und
  der Kopf des Skripts beschreiben die neuen Regeln. — belegt: Skript-Tests in `license.sh`;
  Vergleich der alten und der neuen Prüfung mit 30.000 zufälligen Angaben (siehe
  Verlauf F-099a); Regeltext und Skriptkopf gelesen.
- [x] AC-3 — Gegeben Antworten mit `MODULE=rust`, wenn man für `github`, `azure` und `git`
  rendert, dann enthält das Projekt Rust und cargo-deny in `mise.toml`, alle
  Standard-Rezepte und `license-check`, eine gültige `Cargo.toml` sowie die Fragmente
  `rust` und `rust-lang`. Öffentliche GitHub-Projekte bekommen CodeQL für `rust`.
  Negativ: Es gibt keinen zusätzlichen CI-Job, keine `rust-toolchain.toml` und keine
  offenen Platzhalter. Auf `azure` ist die Pipeline gleich wie bei `docs-only`. — belegt: Skript-Tests in
  `render.sh` für alle drei Hosts; der Validator liest `Cargo.toml.tmpl` mit einem
  TOML-Parser, und im Probeprojekt liest Cargo die gerenderte `Cargo.toml`.
- [x] AC-4 — Gegeben ein gerendertes Rust-Projekt, wenn man `mise lock --bump`,
  `mise install --locked`, `just setup`, `just check`, `just build`, `just dev` und
  `just audit` ausführt, dann läuft alles grün. `just check` ist nach `just setup` auch
  dann grün, wenn Cargo nicht ins Netz darf. Negativ: Falsch formatierter Code macht
  `just check` rot. — belegt: Durchlauf F-099e auf dem Mac: alle Rezepte grün,
  `just check` komplett neu gebaut mit `CARGO_NET_OFFLINE=true` und 26 Abhängigkeiten
  grün, mit falsch formatiertem Code rot.
- [x] AC-5 — Gegeben dieses Projekt, wenn Code die Rot-Beispiele aus R4 enthält, dann
  meldet `just check` jeweils die passende Regel. Negativ: Die Grün-Beispiele aus R4
  bleiben grün. — belegt: Durchlauf F-099e, jedes Beispiel einzeln mit
  `just check`: alle neun Rot-Beispiele mit der passenden Regel (fehlende Doku im
  Programm und in einer Bibliothek), die Grün-Beispiele und das unveränderte Projekt
  grün; je ein Beispiel zu den sieben abgeschalteten Regeln wie ausgeliefert grün und
  mit eingeschalteter Regel rot.
- [x] AC-6 — Gegeben dieses Projekt, wenn eine GPL-Bibliothek aus einem Ordner außerhalb
  des Projekts kommt oder erst über ein Cargo-Feature dazukommt, dann macht die
  Lizenzprüfung `just check` rot und nennt Paket und Lizenz. Eine Ausnahme mit Grund lässt
  genau dieses Paket durch. Negativ: Nur als Dev-Abhängigkeit bleibt sie grün. Eigene
  Pakete werden nicht geprüft: weder in einem einzelnen Paket noch im Workspace und auch
  nicht ohne festgelegte Lizenz. — belegt: Durchlauf F-099e, zehn Fälle mit
  `just check`, auch mit einem Workspace, einem eigenen Paket unter GPL und einem ohne
  Lizenz.
- [x] AC-7 — Gegeben das Rezept `license-check`, wenn einer der beiden Aufrufe von
  `cargo tree` scheitert oder eine leere Liste liefert, dann ist das Rezept rot. Negativ:
  Ein Projekt ohne Laufzeit-Abhängigkeiten ist mit 0 geprüften Paketen grün. Mit
  Laufzeit-Abhängigkeiten wird mindestens ein Paket geprüft. — belegt: Skript-Tests in
  `license.sh` („rust gate: …“); Durchlauf F-099e mit echtem Cargo: veraltete
  `Cargo.lock`, fehlende Bibliothek und kaputte `Cargo.toml` brechen ab, ohne ein
  Ergebnis zu melden.
- [x] AC-8 — Gegeben eine nachgestellte Ausgabe von `cargo tree` mit Windows-Pfaden, wenn
  `license-check` läuft, dann fällt das eigene Paket weg. Negativ: Eine GPL-Bibliothek aus
  einem anderen Windows-Ordner ist ein Fund. — belegt: Skript-Tests in `license.sh` mit einem nachgestellten
  `cargo` („rust gate: … Windows …“).
- [x] AC-9 — Gegeben ein Projekt mit `Cargo.toml` oder `rust` in `mise.toml`, wenn
  `detect` läuft, dann sind Modul `rust` und Fragment `rust-lang` ohne Rust-Modul
  `missing` und mit ihm `covered`. Negativ: `rust` ist nicht mehr `unknown`, ein anderes
  unbekanntes Tool schon. Ein frisches Rust-Projekt erkennt nur sein eigenes Modul. — belegt: Skript-Tests in
  `detect.sh` („rust: …“ und „fresh rust: …“); das unbekannte Tool im Test ist jetzt
  `ruby`.
- [x] AC-10 — Gegeben die Skills, wenn man sie liest, dann zeigen `new-project` und
  `choose-stack` den Abschnitt `## Prerequisites` aus `MODULE.md`, bevor sie die Toolchain
  installieren. Für Rust nennt er die Build-Werkzeuge für macOS, Linux und Windows; sie
  stehen auch im Fragment `rust`. `choose-license` gleicht die `Cargo.toml` an, bei „TBD“
  fehlt dort das Feld `license`. Negativ: Ohne den Abschnitt zeigen die Skills keinen
  Hinweis. — belegt: Skill-Texte
  und `MODULE.md` gelesen; in beiden Skills steht der Plan vor `mise install`, nur Rust
  hat den Abschnitt, und seine Werkzeuge stehen auch im Fragment; Validator grün. Kein
  eigener Skill-Lauf (siehe Tests).
- [x] AC-11 — Gegeben eine Beschreibung mit `"` und `\`, auch am Ende, wenn man die Module
  rust, python und ts-node rendert, dann ergeben `Cargo.toml`, `pyproject.toml`,
  `package.json` und `__init__.py` beim Lesen genau den eingegebenen Text. Negativ: README
  und CLAUDE.md enthalten ihn unverändert. Ohne diese Zeichen ist der Render der
  bestehenden Module bei diesen Dateien Byte für Byte gleich wie vorher. — belegt:
  Skript-Tests in `render.sh` („escaping: …“); Durchlauf F-099e: 13 Beschreibungen mit
  echten Parsern und Cargo richtig gelesen; `pyproject.toml`, `__init__.py` und
  `package.json` ohne diese Zeichen Byte für Byte wie in 3.9.0.
- [x] AC-12 — Gegeben das Kit, wenn `just check-all` läuft, dann ist es grün, und der
  Validator meldet eine fehlende Lizenzprüfung auch bei Rust. Der CHANGELOG hat
  `### Template` mit den Folgen für bestehende Projekte und `### Known limitation` für
  Macs mit Intel-Chip. `MODULE.md` nennt diese Lücke und sagt, dass das Modul unter
  Windows noch nicht getestet ist. README, MANIFEST und `modules/README.md` sind
  angepasst. Negativ: Ohne Lizenzprüfung im Rust-`justfile` schlägt der Validator an. — belegt:
  `just check-all` und Versionsregel grün; Gegenprobe des Validators ohne den Aufruf und
  mit einem Rezept, das nichts prüft; CHANGELOG, `MODULE.md`, README, MANIFEST und
  `modules/README.md` geprüft.

### Randfälle

**Daten**
- EC-1 — Eine Crate hat nur `license-file` → Fund „no license“; das Projekt trägt eine
  Ausnahme mit Grund ein.
- EC-2 — Eine Crate nutzt die alte Schreibweise `MIT/Apache-2.0` → zählt im Rust-Rezept als
  `OR`.
- EC-3 — Zwei Versionen einer Crate haben verschiedene Lizenzen → beide werden geprüft.
- EC-4 — Der Projektname beginnt mit einer Ziffer → Cargo bricht mit einer klaren Meldung
  ab; `MODULE.md` nennt die Grenze.

**Zustände**
- EC-5 — Es gibt nur Dev-, Build- oder Makro-Abhängigkeiten → 0 geprüft und grün.
- EC-6 — Workspace mit mehreren Paketen → Alle eigenen Pakete fallen weg, ihre
  Abhängigkeiten werden geprüft. Volle Unterstützung kommt mit F-076.
- EC-7 — `Cargo.lock` fehlt → `just setup` legt sie an. Ist sie veraltet, brechen die
  Rezepte ab, statt sie still zu ändern.
- EC-8 — Renovate hebt nur die Rust-Version in `mise.toml` an → `rust-version` bleibt
  zurück, bis sie jemand anpasst; `MODULE.md` sagt, dass beide zusammengehören.

**Fehler**
- EC-9 — Der Linker fehlt → Rust bricht ab. Welche Werkzeuge fehlen, steht unter
  `## Prerequisites` und im Fragment `rust`.
- EC-10 — Kein Netz → `just check` läuft nach `just setup` trotzdem, `just audit` braucht
  Netz.
- EC-11 — Mac mit Intel-Chip → `lock-check` meldet für cargo-deny `gaps`, und der Skill
  findet die Erklärung unter „Known limitation“.

**Sicherheit**
- EC-12 — Lizenztexte sind fremde Eingaben → Sie werden nur verglichen, nie ausgeführt.
  Mehr als 20 Klammerebenen sind ein Fund, kein Absturz.

**Migration**
- EC-13 — Bestehende Projekte mit go, python oder ts-node → Skript und Regeltext kommen
  über den Abgleich, eigene `allow`- und `except`-Zeilen bleiben.
- EC-14 — Ein Projekt hat eine selbst gebaute Rust-Toolchain → Modul und Fragment werden
  jetzt vorgeschlagen. Eine alte Rules-Zeile `tool:rust` verhindert das nicht;
  `### Template` nennt stattdessen `module:rust` und `fragment:rust-lang`.
- EC-15 — Eine frühere Beschreibung hat eine Datei schon kaputt gemacht → Der Abgleich
  repariert sie nicht, weil sie `seed` ist; `### Template` nennt die betroffenen Dateien.
- EC-16 — Eine neue Rust-Version bringt neue Warnungen → `just check` ist rot, bis sie
  behoben sind. Das gehört zum Update.

### Nicht-Ziele

- Ein echter Test unter Windows, auch nicht als eigene Aufgabe.
- Zusätzliche CI-Jobs, Build-Cache in der Core-CI und Sicherheitsprüfung in `check` oder
  der CI (→ F-087).
- „0 geprüft“ in den anderen Modulen (→ F-072), Monorepos (→ F-076) und Doppellizenzen
  (→ F-100).
- `rust-version` automatisch anheben oder mit mise abgleichen (→ F-084).
- Eine Prüfung des Linkers in `just setup`.
- Bereits kaputte Dateien in bestehenden Projekten reparieren.
- Weitere Werkzeuge aus dem Entwurf (nextest, insta, proptest, cargo-fuzz und
  cargo-llvm-cov): `MODULE.md` nennt sie nur als Option.
- Die übrigen ungeprüften Ideen aus den Unterlagen, etwa die Wartezeit für neue Crates.

### Tests

- AC-1, AC-2 → Skript-Tests in `license.sh` mit dash und bash sowie mit System-awk und
  mawk; der Test zur alten Klammer-Regel wird umgestellt. Den Regeltext prüfe ich beim
  Lesen.
- AC-3 → Skript-Tests in `render.sh` für alle drei Hosts; die `Cargo.toml` wird zusätzlich
  mit einem TOML-Parser gelesen.
- AC-4, AC-5 → manuell: Durchlauf in einem Probeprojekt auf dem Mac, jede Gegenprobe
  einzeln und mit der gemeldeten Regel. Ohne Netz heißt: `CARGO_NET_OFFLINE=true`.
- AC-6 → manuell im selben Probeprojekt, mit kleinen lokalen GPL-Bibliotheken und einem
  Workspace.
- AC-7, AC-8 → Skript-Tests: Das Rezept aus dem gerenderten `justfile` läuft mit einem
  nachgestellten `cargo`, das je Fall scheitert, nichts liefert oder Windows-Pfade
  ausgibt. Dazu ein echter Lauf von AC-7 im Probeprojekt.
- AC-9 → Skript-Tests in `detect.sh`. Das Beispiel für ein unbekanntes Tool wechselt von
  `rust` zu einem anderen, und Rust kommt zum Test der frischen Projekte dazu.
- AC-10 → Check: Skill-Texte und `MODULE.md` lesen, dazu der Validator. Einen eigenen
  Skill-Lauf gibt es nicht, der erste ist das neue Rust-Projekt.
- AC-11 → Skript-Tests in `render.sh` prüfen die maskierten Werte. Dazu ein Durchlauf mit
  echten TOML-, JSON- und Python-Parsern und ein Vergleich mit dem bisherigen Render.
- AC-12 → Check: `just check-all`, `just version-rule` und eine Gegenprobe des Validators
  ohne Lizenzprüfung im Rust-`justfile`.

### Einbettung

- **Core:** `license-check.sh`, `license-policy.txt`, `.editorconfig` (Einrückung für
  `.rs`) und die Skill-Übersicht in `HOW-TO-CODE-WITH-CLAUDE.md`.
- **Module und Katalog:** neues Modul `rust`, Fragment `rust-lang` und beide Übersichten;
  die `MODULE.md` von python nennt „TBD“ jetzt auch für `choose-stack`.
- **MANIFEST:** CodeQL-Sprache `rust`, Sprachfragment `rust-lang`, optionaler Abschnitt
  `## Prerequisites` in `MODULE.md` und die Regel für die Beschreibung.
- **Skripte und Tests:** Platzhalter in `template-sync.sh`, im Validator Rust in der
  Lizenzliste und die Syntax von `.tmpl`-Quellen, dazu die genannten Skript-Tests.
- **Skills** (über `/add-skill`): `choose-license`, `new-project` und `choose-stack`.
- **Doku und Version:** README, CHANGELOG und eine neue Plugin-Version. Sie ist
  voraussichtlich 3.10.0, weil eine neue Funktion dazukommt.
- **Bestehende Projekte:** Nur der Parser, sein Regeltext, die Einrückung, die
  Skill-Übersicht und die neuen Erkennungssignale kommen dort an. Die Dateien mit der
  Beschreibung sind `seed` und bleiben, wie sie sind. Für Projekte ohne Rust ist kein
  Schritt nötig.
- **Rückweg:** Ein Projekt kann per `choose-stack` das Modul wechseln. Den alten Parser
  bekommt es nur über eine Abweichung zurück.
- **Andere Features:** F-087 kann auf `just audit` aufbauen, F-100 ändert danach
  `choose-license`. Neue Aufgaben entstehen nicht.
- **Ziele:** Das Modul dient dem Ziel, Projekte mit einem Befehl aufzusetzen, und
  widerspricht keinem Nicht-Ziel. Das Kit hat keine ADRs.

### Offene Fragen

Keine.

### Entscheidungen

- 2026-12-01 — `pedantic` bleibt an, aber ohne bekannte Störer. Grundlage sind die 14
  Regeln, die uv und ruff beide abschalten; elf davon gehören zu `pedantic`. Sieben sind
  aus (R4). An bleiben `missing_errors_doc` und `missing_panics_doc` (Doku-Pflicht),
  `too_many_lines` (Funktionslänge) und `collapsible_else_if` (weniger Verschachtelung).
  Verworfen: nur eine Regel abschalten wie im Entwurf (mehr Ausnahmen im Code) und ganz
  ohne `pedantic` (verlustbehaftete Umwandlungen fallen nicht auf). Entscheidung des
  Nutzers nach Empfehlung; die Auswahl ergibt sich aus der Einzelprüfung.
- 2026-12-01 — Kein echter Test unter Windows. Empfehlung war ein Test vor dem Release;
  entschieden: ohne Test, weil die Windows-Arbeit für den Nutzer abgeschlossen ist. Es
  bleibt beim Test mit nachgestellten Windows-Pfaden und dem Hinweis in `MODULE.md`.
- 2026-12-01 — Die Skills zeigen `## Prerequisites` vor der Installation, und das
  Fragment `rust` nennt die Werkzeuge im Projekt. Verworfen: zusätzlich eine Prüfung in
  `just setup` (Pflege für drei Betriebssysteme, kaum früher) und nur ein Hinweis in Modul
  und Fragment (kommt zu spät). Entscheidung des Nutzers nach Empfehlung.
- 2026-12-01 — Der Fehler mit der Beschreibung wird hier für alle Module behoben, weil er
  schon bei Python und ts-node besteht und sonst eine weitere kaputte Datei dazukäme.
  Verworfen: eine eigene Nummer und ein Verbot dieser Zeichen (bestehende Projekte ließen
  sich nicht mehr abgleichen). Entscheidung des Nutzers nach Empfehlung.
- 2026-12-01 — Der Parser ersetzt die Regel aus F-058 zu `WITH` und verschachtelten
  Klammern (vom Nutzer mit der Aufnahme freigegeben). Gemischte Schreibweisen wie `And`
  bleiben ein Fund, wie in SPDX 3.0.1.
- 2026-12-01 — Die eigenen Pakete kommen aus `cargo tree --depth 0` statt aus
  `cargo metadata`, weil beide Listen so dasselbe Format haben und kein JSON zu lesen ist.
  `--all-features` ist Pflicht: Ohne die Option fiel im Versuch eine optionale
  GPL-Bibliothek nicht auf.
- 2026-12-01 — Höchstens 20 Klammerebenen: Der Prototyp stürzte im Versuch mit 5.000
  Ebenen ab, ohne das Paket zu nennen.

## Plan

**Größe:** L. Das Modul ist eine Vorlage für andere Projekte, der Parser betrifft auch
alle Go-, Python- und ts-node-Projekte, und es sind mehr als 15 Dateien. Einen Spike
braucht es nicht, weil die Versuche für die Spezifikation die wichtigsten Unsicherheiten
geklärt haben.

**Ansatz:** Zuerst kommen die beiden Änderungen, die allen Modulen nützen, dann das
Rust-Modul, danach Skills und Doku und am Ende der Durchlauf. Jeder Teilschritt läuft für
sich, hat einen eigenen Commit und endet mit grünem `just check`. Alle teilen sich die
unveröffentlichte Version 3.10.0. Die Commits bleiben bis zum Release lokal; der Release
gehört nicht zu F-099. Der Entwurf aus den Unterlagen ist die Vorlage, jede Datei wird
gegen die Spezifikation geprüft und nicht ungesehen kopiert.

Verworfen:
- Erst das Modul, dann der Parser: Projekte mit üblichen Crates wären dazwischen rot.
- Alles in einem Schritt: Fehler und Review ließen sich schlechter eingrenzen.
- Muster im Text (reguläre Ausdrücke) statt eines Parsers: Verschachtelte Klammern lassen
  sich so nicht zuverlässig auswerten.
- Lizenzen mit cargo-deny prüfen: Neben `license-policy.txt` gäbe es eine zweite Liste.

### F-099a — Lizenz-Parser im Core

- `license-check.sh` bekommt nach R1 einen kleinen Parser auf Basis des Prototyps. Er
  besteht aus kurzen Funktionen für `OR`, `AND` und einzelne Namen und zählt die
  Klammerebenen. Ganze Texte und „; “-Listen prüft das Skript wie bisher zuerst.
- `license-policy.txt` beschreibt die neuen Regeln und gibt `Unicode-3.0` und
  `Apache-2.0 WITH LLVM-exception` frei.
- Tests: alle Beispiele aus R1, die übrigen Fälle des Prototyps und 20, 21 und 5.000
  Klammerebenen. Der Test zur alten Klammer-Regel erwartet jetzt, dass die Angabe erlaubt
  ist.
- Version 3.10.0 und CHANGELOG mit `### Template`.
- Erfüllt AC-1 und AC-2.

### F-099b — Beschreibung im Render maskieren

- Beim Füllen der Platzhalter setzt `template-sync.sh` in `.toml`-, `.json`- und
  `.py`-Zielen einen Backslash vor jedes `"` und jeden `\`. Es zählt der Zielname ohne
  `.tmpl`.
- Das Skript geht dabei Zeichen für Zeichen vor, weil awk-Varianten Backslashes beim
  Ersetzen unterschiedlich behandeln. Dieselbe Funktion füllt auch Dateipfade und die
  globalen Kit-Regeln; dort wird nichts maskiert.
- Das MANIFEST beschreibt die Regel, der CHANGELOG nennt die Dateien, die in bestehenden
  Projekten schon kaputt sein können.
- Tests: python und ts-node mit `"` und `\`, auch am Ende der Beschreibung; README und
  CLAUDE.md bleiben unverändert. Ohne diese Zeichen bleiben die betroffenen Dateien Byte
  für Byte gleich.
- Erfüllt AC-11 für python und ts-node.

### F-099c — Rust-Modul und Sprachfragment

- Modul `rust` und Fragment `rust-lang` aus dem Entwurf, angepasst an die Spezifikation:
  - ohne `ci.part.yml`, `deny.toml` als `managed`, Lint-Auswahl nach R4
  - ein `license-check`, das nach R2 und R3 auflistet und bei jedem Fehler abbricht
  - `MODULE.md` mit `## Prerequisites`, den Grenzen bei Intel-Macs, Windows und
    Paketnamen und dem Hinweis zu `rust-version`. Die übrigen Werkzeuge und die Tests auf
    macOS und Windows nennt sie nur als Option.
- Dazu gehören beide Übersichten, das MANIFEST (auch `## Prerequisites` als optionaler
  Abschnitt), die Einrückung für `.rs` und Rust in der Lizenzliste des Validators.
- Tests:
  - Render für alle drei Hosts, samt gültiger `Cargo.toml` und maskierter Beschreibung
  - Erkennung, mit einem anderen Beispiel für ein unbekanntes Tool
  - das Rezept `license-check` mit einem nachgestellten `cargo`, also ohne installiertes
    Rust: Fehler bei beiden Aufrufen, leere Listen, keine Abhängigkeiten und Windows-Pfade
- CHANGELOG: Folgen für bestehende Rust-Projekte unter `### Template` und die
  Intel-Mac-Lücke unter `### Known limitation`.
- Erfüllt AC-3, AC-8, AC-9 und die Skript-Tests von AC-7 und AC-11.

### F-099d — Skills und Doku

- Über `/add-skill`:
  - `new-project` und `choose-stack` zeigen `## Prerequisites`, bevor sie die Toolchain
    installieren. Ohne den Abschnitt zeigen sie nichts.
  - `choose-license` gleicht die `Cargo.toml` an, bei „TBD“ fehlt dort `license`.
- README mit Rust bei der Lizenzprüfung; CHANGELOG ergänzt.
- Erfüllt AC-10.

### F-099e — Durchlauf

- In einem frischen Probeprojekt auf dem Mac:
  - alle Rezepte und `just check` ohne Netz für Cargo (AC-4)
  - jede Gegenprobe aus R4 einzeln (AC-5)
  - GPL-Bibliotheken aus einem lokalen Ordner, hinter einem Feature und nur für Tests,
    dazu eine Ausnahme, ein Workspace und ein Projekt ohne Lizenz (AC-6)
  - ein echter Fehlschlag von `cargo tree` (AC-7)
- Die Beschreibung mit echten Parsern für TOML, JSON und Python lesen und mit dem
  bisherigen Render vergleichen (AC-11).
- `just check-all`, `just version-rule` und die Gegenprobe des Validators (AC-12).
- Fehler aus dem Durchlauf werden hier behoben. Danach wird nach Rückfrage die lokale
  Kopie der Unterlagen gelöscht; das Original bleibt.
- Erfüllt AC-4, AC-5, AC-6 und AC-12 und schließt AC-7 und AC-11 ab.

**Erkennung (Schritt 2a):** entfällt fürs Kit selbst. Rust und cargo-deny kommen nur ins
Rust-Modul des Templates.

**Neue Abhängigkeiten:** keine im Kit. Rust-Projekte bekommen Rust und cargo-deny über
mise; für beide nennt GitHub Apache-2.0. Neue Endpunkte und Konfiguration, die der Nutzer
setzen muss, gibt es nicht.

## Verlauf

### F-099a — fertig 2026-12-01

**Umgesetzt:**

- `license-check.sh` liest zusammengesetzte Lizenzangaben mit einem kleinen Parser Wort
  für Wort (`expression` und die Funktionen danach). Ganze Texte, „; “-Listen und
  freigegebene Namen in Klammern prüft `passes` vorher. Ab der 21. Klammerebene gibt es
  einen Fund statt eines Absturzes.
- `license-policy.txt` beschreibt die Regeln und erlaubt zusätzlich `Unicode-3.0` und
  `Apache-2.0 WITH LLVM-exception`. Im Versuch ließ sie sich ohne Konflikt mit eigenen
  `allow`- und `except`-Zeilen zusammenführen.
- 53 neue Prüfungen je Durchgang in `license.sh`; der Test zur alten Klammer-Regel
  erwartet jetzt, dass die Angabe erlaubt ist. Version 3.10.0, CHANGELOG mit
  `### Template`.
- Belege über die Tests hinaus:
  - Bei 30.000 zufälligen Angaben stimmt der Parser mit einem Python-Gegenstück überein,
    System-awk und mawk liefern dasselbe. Von den bisher erlaubten Angaben sind nur
    fehlerhafte jetzt ein Fund.
  - Bei 42 echten Rust-Paketen meldet die neue Prüfung mit der neuen Lizenzregel nur die
    beiden absichtlich eingebauten GPL-Bibliotheken. Die alte meldete mit der alten
    Lizenzregel 19 Pakete.

**Entscheidungen:**

- Je Angabe gilt eine Schreibweise für `AND` und `OR`. Grund: Freigegebene Namen mit
  „and“ oder „or“ bleiben so auch in Ausdrücken mit großen Operatoren erlaubt (AC-2).
  SPDX erlaubt gemischte Angaben wie `MIT AND ISC or Zlib`. Hier sind sie ein Fund, außer
  der Ausdruck enthält auch so eine erlaubte Alternative oder der ganze Text ist
  freigegeben. Verworfen: an jeder Stelle nach dem längsten freigegebenen Namen suchen
  (mehr Code für einen seltenen Fall).
- Ein falsch stehendes `WITH` macht die ganze Angabe zum Fund, auch neben einer erlaubten
  Alternative (Befund aus dem Review).
- Mehrere Leerzeichen zählen wie eines, und ein freigegebener Name darf in einem Paar
  Klammern stehen. Grund: Beides war bisher in Ausdrücken bzw. mit äußeren Klammern
  erlaubt (AC-2).

**Abweichung vom Plan:** keine. R1 ist um diese Regeln und um Beispiele zu `WITH` ergänzt.

**Funde:**

- Unabhängiges Review mit vier Befunden, alle bestätigt und behoben:
  - Ein falsches `WITH` neben einer erlaubten Alternative war erlaubt, etwa
    `MIT OR WITH LLVM-exception` (die alte Prüfung lehnte das ab). Das erste
    Python-Gegenstück hatte denselben Fehler. Es prüft `WITH` jetzt nach der
    SPDX-Grammatik.
  - Die Regel zur gemischten Schreibweise fehlte im Text der Lizenzregel und in R1.
  - Freigegebene Namen mit mehreren Leerzeichen gingen in Ausdrücken nicht mehr.
  - Der Skriptkopf und die Lizenzregel nannten freigegebene Namen in Klammern nicht.
- Beim Nachprüfen berichtigt: Der CHANGELOG versprach, dass jede fehlerhafte Angabe ein
  Fund ist. Ein fehlender Operator lässt sich aber nicht von einem längeren Namen
  unterscheiden, `MIT OR Apache-2.0 ISC` bleibt also wegen MIT erlaubt.

### F-099b — fertig 2026-12-01

**Umgesetzt:**

- `finalize` in `template-sync.sh` bekommt beim Schreiben einer Datei jetzt ihren
  Zielnamen. Endet er auf `.toml`, `.json` oder `.py`, setzt die Funktion in den Werten
  der Platzhalter einen Backslash vor jedes `"` und jeden `\`. Für Pfade und die globalen
  Kit-Regeln bekommt sie keinen Zielnamen und maskiert deshalb nichts.
- MANIFEST § Placeholders beschreibt die Regel und wo Platzhalter in solchen Dateien
  stehen dürfen. Der CHANGELOG nennt die Dateien, die in bestehenden Projekten schon
  falsch sein können.
- 14 neue Prüfungen je Durchgang in `render.sh`: die maskierten Werte, unveränderte
  README und CLAUDE.md sowie `pyproject.toml`, `__init__.py` und `package.json` ohne
  diese Zeichen Byte für Byte.
- Belege für AC-11 (python und ts-node) über die Tests hinaus:
  - Bei 12 schwierigen Beschreibungen waren mit dem alten Skript 30 von 36 Werten
    verändert oder nicht lesbar. Mit dem neuen lesen die Parser für TOML, JSON und Python
    alle 36 richtig, mit System-awk und mawk.
  - Mit einer normalen Beschreibung sind alle 317 Dateien der Module docs-only, go,
    python und ts-node Byte für Byte wie vorher (privat und öffentlich gerendert).
  - ruff akzeptiert `__init__.py` mit acht Beschreibungen beim Formatieren und Prüfen,
    Biome die `package.json` mit einer schwierigen Beschreibung.

**Entscheidungen:**

- Maskiert werden die Werte aller Platzhalter in diesen Dateien, nicht nur die
  Beschreibung. Grund: Die übrigen Werte dort enthalten normalerweise keines der Zeichen,
  und so braucht das Skript keine Sonderregel nur für die Beschreibung.

**Abweichung vom Plan:** keine.

**Funde:**

- Vorhandener Fehler in python und ts-node behoben und mit Tests belegt, wie in der
  Spezifikation entschieden.
- Unabhängiges Review mit einem Befund, bestätigt und behoben: Für normale Beschreibungen
  fehlte der geplante Vergleich Byte für Byte, geprüft war nur eine Zeile in
  `package.json`. Der neue Test schlug bei zwei absichtlich eingebauten Fehlern an, jeweils
  bei allen drei Dateien.

### F-099c — fertig 2026-12-01

**Umgesetzt:**

- Modul `rust` mit allen Standard-Rezepten, `license-check`, `manifest-check` und
  `audit`, dazu die Lint-Auswahl aus R4, eine `deny.toml` (managed) und eine `MODULE.md`
  mit `## Prerequisites` und den Grenzen bei Windows, Intel-Macs, Workspaces und
  Paketnamen. Es gibt kein `ci.part.yml`.
- `license-check` vergleicht zwei Listen von `cargo tree` und lässt genau die eigenen
  Pakete weg. Jede Zeile der vollen Liste endet mit einer Marke: Fehlt sie, steckt ein
  Zeilenumbruch in einer Lizenzangabe, und die Prüfung bricht ab. Vor `sort` steht keine
  Pipe, weil sie einen Fehler von `awk` verdecken würde.
- `manifest-check` (Teil von `lint`) macht Warnungen zur `Cargo.toml` zu Fehlern.
- Sprachfragment `rust-lang`, aus dem Entwurf übernommen und an vier Stellen an das Modul
  angepasst: `unwrap()` in Tests, Doku-Beispiele nur in Bibliotheken, Miri außerhalb von
  `just check` und `deny` statt `forbid`, wo ein ADR `unsafe` erlaubt (mit echtem Rust
  geprüft).
- Eingebunden in MANIFEST (auch `## Prerequisites`), beide Übersichten, Erkennung,
  `.editorconfig` und CHANGELOG mit `### Template` und `### Known limitation`. Der
  Validator verlangt die Lizenzprüfung auch bei Rust und prüft die Syntax von
  `.tmpl`-Quellen.
- 111 neue Prüfungen je Durchgang in `render.sh`, `license.sh` und `detect.sh`. Die
  Rezepte `license-check` und `manifest-check` laufen darin mit einem nachgestellten
  `cargo`, das auch mitten in der Ausgabe scheitern kann.
- Belege über die Tests hinaus:
  - Mit dem Rezept `license-check` aus dem Entwurf schlugen vor dem Review 13 Prüfungen
    je Durchgang fehl. Der Validator fand eine fehlende Lizenzprüfung und eine kaputte
    `Cargo.toml.tmpl`.
  - In echten Projekten ist `just check` grün, auch mit echten Abhängigkeiten und nach
    `just setup` ohne Netz für Cargo. `license-check` findet GPL-Bibliotheken aus einem
    fremden Ordner und hinter einem Feature, aber keine, die nur für Tests da ist. Eine
    Ausnahme lässt genau ein Paket durch, eine veraltete `Cargo.lock` führt zum Abbruch.

**Entscheidungen:**

- `check` ruft `just lint` und `just test` auf, statt ihre Befehle zu wiederholen. So
  laufen sie nicht auseinander.
- Aus dem Entwurf nicht übernommen: das Rezept `doc` (kein vorgesehenes Rezept) und
  `clippy::all` (ist schon aktiv; der Eintrag hätte Fehler zu Warnungen herabgestuft).
- Der Validator prüft die `Cargo.toml.tmpl`, weil die Shell-Tests keinen TOML-Parser
  haben.
- `cargo fmt` läuft ohne `--all`. Vom Projektordner aus erfasst es alle eigenen Pakete,
  aber keine Bibliotheken außerhalb.
- `manifest-check` nutzt `cargo fetch`, weil `cargo metadata` und `cargo tree` Warnungen
  zur `Cargo.toml` nicht ausgeben.

**Abweichung vom Plan:** `manifest-check` ist dazugekommen (Befund 4 aus dem Review). R3
und R4 sind entsprechend genauer.

**Funde:**

- Unabhängiges Review mit sechs Befunden, alle bestätigt und behoben. Befunde 1 bis 5 mit
  echtem Cargo nachgestellt, Befund 6 am Text geprüft. Danach die Korrekturen 1 bis 5 mit
  echtem Cargo geprüft und sechs alte Fehler einzeln wieder eingebaut: Die Tests fanden
  alle.
  1. Ein Tabulator in einer Lizenzangabe schnitt den Rest ab: `MIT<Tab>AND GPL-3.0-only`
     galt als MIT und war fälschlich erlaubt. Ein Zeilenumbruch wurde als weiteres Paket
     gelesen.
  2. `cargo deny` prüfte ohne `--workspace` nicht alle Mitglieder eines Workspaces.
  3. `cargo fmt --all` bezog Bibliotheken außerhalb des Projekts ein.
  4. Warnungen zur `Cargo.toml` waren kein Fehler: Mit `[lint.clippy]` statt
     `[lints.clippy]` war `just lint` trotz `unwrap()` grün. `manifest-check` behebt das,
     und die Texte nennen jetzt genau, welche Warnungen Fehler sind.
  5. `RUSTDOCFLAGS` war neben `CARGO_BUILD_WARNINGS=deny` doppelt und ist entfernt.
  6. Die Köpfe von `license.sh` und `run.sh` nannten die getesteten Rezepte nicht, und der
     CHANGELOG ordnete den Test der falschen Gruppe zu.

### F-099d — fertig 2026-12-01

**Umgesetzt:**

- `choose-stack` (Modus B) und `new-project` zeigen `## Prerequisites` aus der
  `MODULE.md` des gewählten Moduls im Plan, zuerst den Punkt für das Betriebssystem des
  Rechners. Die Regel steht in `choose-stack` § Voraussetzungen der Toolchain,
  `new-project` (Schritt 3) verweist darauf. Kein Skill installiert diese Werkzeuge
  selbst, und ohne den Abschnitt zeigen sie nichts.
- `choose-license` setzt das Feld `license` auch in der `Cargo.toml`, ergänzt es in jeder
  Paket-Datei, wenn es fehlt, und entfernt es bei „TBD“. `new-project` nennt die
  `Cargo.toml` bei „TBD“ ebenfalls.
- README, CHANGELOG und die Skill-Übersicht in `HOW-TO-CODE-WITH-CLAUDE.md` sind
  angepasst.

**Entscheidungen:**

- Die Voraussetzungen stehen im Plan, nicht erst direkt vor der Installation. So kann der
  Nutzer fehlende Werkzeuge installieren, bevor er zustimmt.

**Abweichung vom Plan:** Die Skill-Übersicht im Template ist dazugekommen, weil
`/add-skill` sie im selben Commit verlangt. Auch `choose-stack` behandelt jetzt „TBD“,
und die `MODULE.md` von python und rust nennt das (Befund 1 aus dem Review).

**Funde:**

- Unabhängiges Review mit zwei Befunden, beide bestätigt und behoben:
  1. Vorhandener Fehler: Rüstete ein Projekt mit „TBD“ ein Modul nach, schrieb
     `choose-stack` `license = "TBD"` in die neue `pyproject.toml` oder `Cargo.toml`. Bei
     Python brach `uv sync` damit ab, `cargo check` lief bei Rust trotzdem. Jetzt entfernt
     der Skill das Feld. Die Wirkung ist mit echten Werkzeugen geprüft: Ohne das Feld
     laufen `uv sync` (Python) und `just check` (Rust). Einen automatischen Test gibt es
     nicht, weil es eine Anweisung im Skill-Text ist.
  2. `choose-license` ließ offen, ob ein nach „TBD“ fehlendes Feld später wieder ergänzt
     wird. Jetzt steht das ausdrücklich da, auch für `pyproject.toml` und `package.json`.

### F-099e — fertig 2026-12-01

**Umgesetzt:** Durchlauf auf dem Mac mit echten Werkzeugen in frisch gerenderten
Projekten. Er fand keine Fehler und änderte keinen Code.

- **AC-4:** Alle Rezepte laufen, dazu `mise lock --bump` und `mise install --locked`. Ein
  echter Commit kommt durch den Pre-Commit-Hook mit seinen vier Jobs. `lock-check`
  meldet nur die Intel-Mac-Lücke, und die Erkennung findet nur das eigene Modul und sein
  Fragment.
- **AC-5:** Jedes Beispiel aus R4 lief einzeln. Die sieben abgeschalteten Regeln sind in
  beide Richtungen geprüft, damit jedes Beispiel nachweislich zu seiner Regel passt.
- **AC-6:** GPL-Bibliotheken aus einem fremden Ordner, hinter einem Feature und nur in
  einem Workspace-Mitglied sind Funde. Nur für Tests genutzte Bibliotheken und eigene
  Pakete sind es nicht. Eine Ausnahme mit Grund gilt für genau ein Paket, ohne Grund ist
  sie ein Fehler.
- **AC-7:** Ohne Abhängigkeiten ist die Prüfung mit 0 Paketen grün, mit einer zählt sie 1.
- **AC-11:** 143 Werte aus 13 Beschreibungen und drei Modulen sind richtig, README und
  CLAUDE.md eingeschlossen.
- **Update von 3.9.0 (EC-13):** Beim Abgleich der managed Dateien von go, python und
  ts-node ändern sich je vier, ohne Konflikt. Eigene Zeilen in `license-policy.txt`
  bleiben, die neuen kommen dazu.

**Entscheidungen:**

- Die lokale Kopie der Unterlagen wird nach dem Abschluss gelöscht, das Original bleibt
  (Entscheidung des Nutzers).

**Abweichung vom Plan:** Der Durchlauf prüft zusätzlich einen Commit mit dem
Pre-Commit-Hook und das Update von 3.9.0.

**Funde:** keine aus dem Durchlauf. Das unabhängige Review der Verbuchung hatte vier
Befunde, alle bestätigt und behoben:

1. Der Verlauf nannte nicht, was mit der lokalen Kopie der Unterlagen geschieht.
2. Die Zahlen im Beleg zu AC-5 passten nicht zu den Beispielen in R4.
3. Die Einbettung nannte die Skill-Übersicht nicht. Zwei weitere veraltete Stellen
   (`MODULE.md` von python, Syntaxprüfung im Validator) sind mitbehoben.
4. Aus einem Pre-Commit-Hook mit vier Jobs waren „vier Git-Hooks“ geworden.

**Nicht getestet:** Windows (so entschieden), die CI auf GitHub und ein Lauf der
geänderten Skills. Deren erster echter Lauf ist das neue Rust-Projekt.
