---
id: F-099
title: Rust als volles Stack-Modul aufnehmen
type: feature
status: BACKLOG
size:
created: 2026-12-01
done:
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
Lizenz-Parser entworfen. Die Unterlagen liegen in `private/rust-modul/`, nicht im Repo.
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
    Quellen und Verbote. Warnungen von Compiler, clippy, Cargo und rustdoc sind Fehler.
- Zuerst der Lizenz-Parser im Core, weil die heutige Prüfung die Lizenzangabe von
  `rustix` ablehnt, obwohl MIT als Alternative erlaubt ist:
  - Er wertet auch verschachtelte Klammern aus. `<Lizenz> WITH <Ausnahme>` gilt als ein
    Name und muss so in der Freigabeliste stehen. Das ersetzt die Regel aus F-058, nach
    der beides nur als ganzer freigegebener Text galt (Entscheidung des Nutzers,
    2026-12-01).
  - Namen aus mehreren Wörtern gehen weiter, auch in Ausdrücken
    (`MIT License OR Apache Software License`). Der Parser im Entwurf lehnt das ab.
  - Operatoren gelten auch in Kleinschreibung (aus F-078), anders als im Entwurf.
    Fehlerhafte Ausdrücke bleiben ein Fund.
  - Neu in der Freigabeliste: `Unicode-3.0` und `Apache-2.0 WITH LLVM-exception`.
- Die Lizenzprüfung des Moduls darf nicht fälschlich grün sein. Im Entwurf passiert das
  in den ersten beiden Fällen:
  - Scheitert das Auflisten der Abhängigkeiten, bricht sie ab, statt 0 Pakete zu melden.
    „0 geprüft“ trotz Abhängigkeiten ist ein Fehler (vgl. F-072).
  - Sie lässt nur die eigenen Pakete des Projekts aus, keine Bibliotheken aus lokalen
    Ordnern außerhalb.
  - Das gilt auch mit Windows-Pfaden. Dort prüft der Entwurf das eigene Paket mit, ohne
    festgelegte Lizenz wäre der Check rot (nur simuliert).
- Kein `ci.part.yml`, damit auf allen Hosts dieselbe Prüfung läuft (vgl. F-057).
  `MODULE.md` beschreibt Tests auf macOS und Windows als Option für einzelne Projekte.
- `just audit` sucht mit cargo-deny bekannte Sicherheitslücken. Es braucht Netz und
  gehört nicht zu `check`. Ob es auch in der CI läuft, klärt F-087.
- `deny.toml` ist `managed`. `Cargo.toml` ist `seed`, auch ihre Lint-Regeln kommen also
  nicht über den Abgleich; der Kommentar darin sagt nichts anderes.
- `MODULE.md` nennt die Lücke bei Macs mit Intel-Chip: Für sie gibt es cargo-deny nicht
  mehr als fertiges Binary, und `lock-check` meldet sie.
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
