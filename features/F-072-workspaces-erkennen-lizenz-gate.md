---
id: F-072
title: Workspaces erkennen und das Lizenz-Gate dort absichern
type: fix
status: DONE
size: M
created: 2026-11-22
done: 2026-12-14
depends-on:
superseded-by:
---

# F-072 — Workspaces erkennen und das Lizenz-Gate dort absichern

## Erfassung

**Problem:** Drei von fünf migrierten Projekten waren pnpm-Workspaces, aber das Kit kennt
keinen Workspace. `detect` meldet `module ts-node covered`, und das Lizenz-Rezept prüft im
Root eines Workspaces 0 Pakete und ist grün. In einem Projekt waren es mit `-r` 379
Pakete, zwei davon fielen durch.

**Ziel:**
- **Ist:**
  - `pnpm licenses list --prod --json` ohne `-r` liefert im Workspace-Root `{}`.
  - Kein Rezept bemerkt, dass nichts geprüft wurde.
  - Der Abgleich gerät ohne Hinweis in die Lücke des Moduls.
- **Soll:**
  - Das Lizenz-Gate prüft alle Pakete eines Workspaces.
  - Ein Gate, das 0 Pakete prüft, obwohl es Abhängigkeiten gibt, ist rot.
  - `detect` sagt, dass das Modul einen Workspace noch nicht abdeckt.
- **Reproduzieren:** pnpm-Workspace mit Abhängigkeiten nur in den Paketen →
  `just license-check`.

**Lösungsskizze:**
- Die Lizenz-Rezepte von ts-node, python und go fragen alle Pakete des Workspaces ab; in
  einem Einzelpaket bleibt das Ergebnis gleich.
- „0 geprüft bei vorhandenen Abhängigkeiten“ ist in diesen drei Modulen ein Fehler; rust
  prüft das schon.
- `detect` erkennt Workspaces von pnpm, npm, uv und Go und meldet sie. MODULE.md nennt die
  Grenze.
- Den Workspace-Vertrag selbst liefert F-076.

**Abhängigkeiten:** keine.

## Spezifikation

Grundlage sind echte Workspaces im Scratchpad (2026-12-14), mit den Werkzeug-Versionen der
Vorlage:
- **pnpm:** Bis 12.6 listete `pnpm licenses list` im Workspace alle Pakete, seit 12.7 und
  in neueren 11er-Versionen nur noch das Paket im aktuellen Ordner. Das Gate ist also
  durch ein Update still blind geworden. Mit `-r` listet es alle Pakete, im Einzelpaket
  dasselbe wie ohne.
- **uv:** derselbe Fehler. Im Root eines Workspaces prüft das Gate 0 Pakete und ist grün.
  Hat der Root keinen Abschnitt `[project]`, ist es rot, weil es die eigenen Pakete
  beurteilt.
- **go:** Das Gate fragt nur den Root-Ordner ab und erwartet einen einzigen Modulnamen. Mit
  `go.work` ist es auf dem Mac rot mit einer unverständlichen awk-Meldung. Unter Linux
  (mawk, gawk) ist es grün, sobald das Root-Modul eine erlaubte Lizenz hat, obwohl die
  übrigen Module ungeprüft bleiben.
- **rust:** kein Fehler. Das Gate prüft alle Pakete und scheitert an einer leeren Liste.

### Abnahmekriterien

- [x] AC-1 — Gegeben ein pnpm-Workspace, in dem nur die Pakete Abhängigkeiten haben, wenn
  `just license-check` läuft, dann prüft es die Laufzeit-Abhängigkeiten aller Pakete, aber
  nicht die eigenen Pakete. Eine nicht erlaubte Lizenz in einem Paket macht es rot, mit
  Namen. Negativ: In einem Einzelpaket ist die Liste dieselbe wie vorher, auch wenn in
  einem Unterordner eine fremde `package.json` liegt. — belegt: Skript-Tests in
  `license.sh` („ts-node gate: …“); echte Projekte mit pnpm 12.21, 11.29 und 11.21 (siehe
  Verlauf F-072a).
- [x] AC-2 — Gegeben ein uv-Workspace, mit oder ohne `[project]` im Root, wenn
  `just license-check` läuft, dann gilt dasselbe wie in AC-1, Extras eingeschlossen.
  Negativ: In einem Einzelpaket ist die Liste dieselbe wie vorher. — belegt: Skript-Tests
  in `license.sh` („python gate: …“); echte uv-Projekte mit und ohne `[project]` im Root.
- [x] AC-3 — Gegeben ein Go-Workspace (`go.work`), mit oder ohne Modul im Root, wenn
  `just license-check` läuft, dann gilt dasselbe wie in AC-1, und das Ergebnis ist mit
  awk (macOS), mawk und gawk gleich. Negativ: In einem einzelnen Modul ist die Liste
  dieselbe wie vorher. — belegt: Skript-Tests in `license.sh` („go gate: …“); echte
  Go-Projekte mit awk (macOS), mawk und gawk.
- [x] AC-4 — Gegeben ein Projekt mit Laufzeit-Abhängigkeiten, wenn das Lizenz-Werkzeug eine
  leere Liste liefert, dann ist `just license-check` in ts-node, python und go rot und sagt,
  dass nichts geprüft wurde, obwohl es Abhängigkeiten gibt. Negativ: Ohne Abhängigkeiten,
  oder wenn die Pakete nur voneinander abhängen, bleibt es grün mit 0 geprüften Paketen. —
  belegt: Skript-Tests in `license.sh` („… an empty list despite dependencies fails“, „… no
  dependencies pass“, „… packages that only need each other pass“); echte Projekte, in
  denen das Werkzeug absichtlich nichts auflistet.
- [x] AC-5 — Gegeben ein Projekt mit `packages` in `pnpm-workspace.yaml`, `workspaces` in
  `package.json`, `[tool.uv.workspace]` in `pyproject.toml` oder einer `go.work`, wenn
  `detect` läuft, dann meldet es eine Zeile `workspace <modul> uncovered` mit dem Fundort.
  Mit `--changed` meldet es nur einen neuen Workspace, mit Signalen als Argument einen
  geplanten. Negativ: Keine Zeile gibt es bei einer `pnpm-workspace.yaml`, die nur
  Einstellungen enthält, bei einem Cargo-Workspace und für ein Modul, das das Projekt
  abgelehnt hat. — belegt: Skript-Tests in `detect.sh` („workspace: …“, „fresh …: no
  workspace“); Läufe an sieben echten Projekten (siehe Verlauf F-072b).
- [x] AC-6 — Gegeben ein Workspace-Projekt, wenn `compare` läuft, dann steht die Zeile nur
  in der Ausgabe von `detect`. Negativ: Sie wird kein Fund, also auch kein Vorschlag ans
  Kit. — belegt: Skript-Tests in `compare.sh` („compare: the workspace line stands in
  contract/“, „compare: a workspace is no finding“).
- [x] AC-7 — Gegeben die Skills `update-conventions`, `choose-stack`, `prep-step` und
  `step-done`, wenn man sie liest, dann nennen sie den Hinweis und was er heißt: Das
  Lizenz-Gate prüft alle Pakete, die übrigen Rezepte nur das Paket im Root. Negativ:
  Keiner fragt deshalb etwas, schreibt eine Registry-Zeile oder startet einen Vorschlag. —
  belegt: die vier Skills gegen das Kriterium gelesen, dazu `status` in
  `update-conventions`; die Bedingung für das Lizenz-Gate ist genauer als im Kriterium
  (siehe Verlauf F-072b).
- [x] AC-8 — Gegeben die `MODULE.md` von ts-node, python und go und das MANIFEST, wenn man
  sie liest, dann nennen sie die Grenze, das neue Signal und die Pflicht des Lizenz-Gates,
  einen Workspace ganz zu prüfen. Negativ: `just check` ist rot, wenn ein Modul dort ein
  unbekanntes Signal angibt. — belegt: `just check`; 13 falsche Angaben in einer Kopie,
  alle rot.

### Randfälle

- EC-1 — Auch der Root hat Abhängigkeiten (heute würde nur dieser Teil geprüft) → alle
  Pakete werden geprüft.
- EC-2 — Alle Abhängigkeiten gelten nur für ein anderes System, etwa Windows → 0 geprüft,
  grün. Die Sicherung aus AC-4 schlägt nicht an.
- EC-3 — Ein Paket bindet ein anderes aus dem Workspace über eine normale Versionsangabe
  ein → es zählt als eigenes Paket, nicht als Abhängigkeit.
- EC-4 — Ein pnpm-Workspace mit einer Lock-Datei je Paket → alle Pakete werden geprüft. Die
  Sicherung sieht nur die Lock-Datei im Root und schlägt hier nie an.
- EC-5 — `go.work` nennt das Modul im Root nicht → das Gate prüft nur die Module des
  Workspaces. `just check` ist trotzdem rot, weil schon `go vet` scheitert.
- EC-6 — Ein neues pnpm-Paket steht noch nicht in der Lock-Datei → pnpm nennt es nicht, das
  Gate kann es nicht sehen. In der CI scheitert dann schon `pnpm install`.

### Nicht-Ziele

- Bauen, Testen und Linten über alle Pakete → F-076.
- Maven und Gradle: Das Modul java ist noch ein Stub ohne Rezepte und Signale, es gäbe
  nichts zu melden → mit seinem Ausbau oder F-076.
- Die zweite Lizenzdatei eines Go-Pakets → eigene F-Nummer, nach F-072 vorgeschlagen.
- Für jede einzelne Abhängigkeit nachweisen, dass sie geprüft wurde. Die Sicherung erkennt
  nur „gar nichts geprüft“.

### Tests

- AC-1 bis AC-4, EC-1 bis EC-3 → Skript-Tests in `license.sh`: die Rezepte der drei Module
  mit nachgestellten Werkzeugen, wie es sie für rust schon gibt. Dazu je Sprache ein echter
  Workspace und ein Einzelpaket, Listen vor und nach der Änderung verglichen; go unter
  macOS und mit mawk und gawk.
- AC-5 → Skript-Tests in `detect.sh`, je Datei ein Treffer und die Negativfälle.
- AC-6 → Skript-Test in `compare.sh`.
- AC-7 → manuell: die vier Skills gegen das Kriterium lesen; `just check`.
- AC-8 → `just check`; Gegenprobe mit einem falschen Signal in einer `MODULE.md`.
- EC-4 bis EC-6 → manuell im echten Workspace.

### Einbettung

- **Berührt:** die Lizenz-Rezepte von drei Modulen, `detect` mit MANIFEST und Validator,
  `compare`, vier Skills. `scripts/license-check.sh` und das Modul rust bleiben, wie sie
  sind.
- **Wirkung auf Projekte:** In einem Einzelpaket ändert sich nichts. In einem Workspace kann
  das Gate nach dem Abgleich rot werden, weil es zum ersten Mal alles prüft. Das ist
  gewollt; der CHANGELOG sagt, was dann zu tun ist (Lizenz erlauben oder Ausnahme mit Grund).
- **Projekte mit eigenem Lizenz-Rezept** (`keep`): Sie behalten es. Der CHANGELOG nennt die
  Option, damit sie es vergleichen können.
- **F-076** baut auf dem Signal auf. Deckt ein Modul Workspaces ab, entfällt seine Angabe,
  und der Hinweis verschwindet von selbst.
- **Folge-F-Nummer:** zweite Lizenzdatei eines Go-Pakets beurteilen.

### Offene Fragen

Keine.

### Entscheidungen

- 2026-12-14 — python und go gleich mit beheben, nicht nur pnpm: Der Fehler ist in beiden
  belegt, und in go ist er unter Linux genauso still.
- 2026-12-14 — Der Workspace-Hinweis ist nur ein Hinweis, nicht ablehnbar: Er braucht keine
  Registry-Zeile, die nach F-076 wieder wegmüsste.
- 2026-12-14 — Im vollständigen Vergleich ist er kein Fund: Das Kit kennt die Lücke
  (F-076), und jedes Workspace-Projekt würde sonst denselben Vorschlag erzeugen.
- 2026-12-14 — Die zweite Lizenzdatei in Go bekommt eine eigene Nummer: Sie hat mit
  Workspaces nichts zu tun, und offen ist, was bei einer nicht erkennbaren Lizenz gilt.
- 2026-12-14 — „0 geprüft“ statt eines Abgleichs je Abhängigkeit: Der genaue Abgleich
  meldet auch Fehler, die keine sind (Aliase, ersetzte Pakete, andere Systeme). Den
  eigentlichen Fehler beheben die richtigen Optionen.

## Plan

**Größe:** M — rund 18 Dateien und 400 Zeilen, Tests eingeschlossen. Das liegt knapp über
der Grenze, aber etwa die Hälfte der Dateien bekommt nur ein bis drei Sätze. Die Lösung ist
in allen drei Sprachen erprobt, und für ein Einzelpaket ändert sich nichts.

**Ansatz:** Jedes Rezept fragt sein Werkzeug ausdrücklich nach allen Paketen, statt sich auf
dessen Voreinstellung zu verlassen: Genau die hat pnpm geändert. Die Sicherung holt sich „es
gibt Abhängigkeiten“ aus einer zweiten Quelle, nicht vom Lizenz-Werkzeug selbst. Für die
Erkennung bekommt `detect` ein neues Signal `workspace:`. Ein Modul gibt in seiner
`MODULE.md` selbst an, welche Workspaces es nicht abdeckt; im Skript steht kein Modulname.

Verworfen:
- Die Sicherung zentral in `license-check.sh`: Das Skript sieht nur die fertige Liste und
  kann nicht wissen, ob sie leer sein darf.
- Modulnamen fest im Skript: weniger Code, aber F-076 müsste das Skript ändern statt nur
  die Angabe des Moduls.

Beide Substeps kommen in die Version 3.20.0.

### F-072a — Das Lizenz-Gate prüft den ganzen Workspace

Zuerst die Tests, die rot sein müssen, dann die Rezepte.

- **ts-node:** `pnpm licenses list` mit `-r`. Die Sicherung liest die Lock-Datei: Hat ein
  Paket eine Laufzeit-Abhängigkeit, die nicht auf ein anderes Paket des Workspaces zeigt,
  darf die Liste nicht leer sein. Optionale Abhängigkeiten zählen dabei nicht. Fehlt die
  Lock-Datei, ist das Gate rot.
- **python:** `uv export` mit `--all-packages` und `--no-emit-workspace`. Die Sicherung
  vergleicht mit dieser Exportliste; Einträge, die nur für bestimmte Systeme gelten, zählen
  nicht.
- **go:** Das Gate fragt jedes Modul aus `go list -m` ab statt nur den Root-Ordner und nimmt
  alle diese Module von der Prüfung aus. Der Filter liest sie aus einer Datei, damit jedes
  awk gleich rechnet. Die Sicherung fragt `go list -deps` nach fremden Modulen.
- **rust:** keine Änderung, die Sicherung gibt es dort schon.
- MANIFEST § Module contract: Das Lizenz-Gate prüft alle Pakete eines Workspaces und ist
  rot, wenn es trotz Abhängigkeiten nichts prüft. Die Beschreibung des Rezepts in den drei
  `MODULE.md` zieht nach.
- Tests in `license.sh` mit nachgestellten Werkzeugen; Gegenprobe durch eingebaute Fehler.
- Echte Läufe im Scratchpad: je Sprache Workspace und Einzelpaket, Listen vorher und nachher
  verglichen, go zusätzlich mit mawk und gawk.
- `plugin.json` und CHANGELOG 3.20.0 mit Abschnitt `### Template`: was sich ändert, warum
  ein Workspace jetzt rot werden kann und was dann zu tun ist, und welche Option ein
  Projekt mit eigenem Rezept braucht.
- Erfüllt AC-1 bis AC-4; EC-1 bis EC-6.

### F-072b — Workspaces erkennen und melden

- `template-sync.sh detect`: Signal `workspace:` mit den Werten `pnpm`, `npm`, `uv` und
  `go`, gelesen aus den Dateien in AC-5. Je Modul, das einen gefundenen Workspace nicht
  abdeckt und nicht abgelehnt ist, eine Zeile `workspace <modul> uncovered <Signal
  (Fundort)>`.
- `MODULE.md` von ts-node, python und go: eine Zeile `**Not covered:**` mit den Signalen
  und ein Satz zur Grenze.
- `compare`: Die Zeile bleibt in der Ausgabe von `detect` und wird kein Fund, wie die
  Eigenschafts-Zeilen.
- MANIFEST § Detection und Validator: das Signal, die Zeile und ihr Zustand; `just check`
  prüft die Angaben der Module wie die `Signals:`-Zeile.
- Skills über `/add-skill`: `update-conventions` und `step-done` melden den Hinweis,
  `choose-stack` nennt ihn vor der Wahl des Moduls, `prep-step` bei einem geplanten
  Workspace. Keiner fragt deshalb etwas oder schreibt eine Zeile.
- Tests in `detect.sh` und `compare.sh`; Gegenprobe mit einem falschen Signal in einer
  `MODULE.md`.
- CHANGELOG 3.20.0 ergänzen.
- Erfüllt AC-5 bis AC-8.

**Erkennung:** entfällt — keine neuen Frameworks, Dependencies, Sprachen oder Toolchains.
**Neue Endpunkte, Config, Dependencies:** keine.

## Verlauf

### F-072a — fertig 2026-12-14

**Umgesetzt:**
- **ts-node:** `pnpm licenses list` läuft im Workspace mit `--recursive`. Das Rezept liest
  aus `pnpm-lock.yaml`, welche Pakete dem Projekt selbst gehören und ob es
  Laufzeit-Abhängigkeiten gibt.
- **python:** `uv export` mit `--all-packages` und `--no-emit-workspace`. Die Sicherung
  vergleicht mit dieser Exportliste.
- **go:** Das Gate übergibt `go-licenses` den Ordner jedes Moduls aus `go list -m` und nimmt
  diese Module von der Prüfung aus. Die Sicherung fragt `go list -deps`.
- MANIFEST § Module contract, die drei `MODULE.md`, Version 3.20.0 mit CHANGELOG.
- Tests in `tests/template-sync/license.sh` mit nachgestellten Werkzeugen. Gegenprobe: 32
  eingebaute Fehler, alle erkannt.
- In echten Projekten sind die Listen für ein Einzelpaket in allen drei Sprachen dieselben
  wie mit 3.19.0.

**Entscheidungen:**
- go bekommt Ordner statt Modulpfade: Ein Pfadmuster trifft auch Abhängigkeiten, deren Pfad
  unter dem eigenen liegt, und machte ein grünes Projekt rot.
- `--recursive` nur, wenn es eine `pnpm-workspace.yaml` gibt: Ältere 11er-Versionen von pnpm
  scheitern sonst in einem Einzelpaket mit einer fremden `package.json` im Unterordner.
- Ein eigenes Paket, das pnpm als Kopie einbindet, wird nicht beurteilt. Ein fremder Ordner
  außerhalb des Workspaces und ein veröffentlichtes Paket gleichen Namens werden es.

**Abweichung vom Plan:** Das Rezept für ts-node ist länger als geplant. Es liest die
Lock-Datei immer, nicht nur für die Sicherung, weil pnpm Kopien eigener Pakete wie fremde
auflistet. Das zeigte erst das unabhängige Review.

**Funde:**
- Unabhängiges Review: drei Befunde, alle zu pnpm, alle nachgestellt und behoben
  (Kopien eigener Pakete, Abhängigkeiten nur für ein anderes System, Einzelpaket mit älterem
  pnpm 11).
- Vorhandener Fehler, behoben: Scheiterte pnpm, war das Gate rot ohne Grund, weil pnpm
  seinen Fehler mit `--json` in die Standardausgabe schreibt.
- pnpm 11.21 kann einen Workspace mit einer Lock-Datei je Paket (EC-4) nicht auflisten. Das
  Gate ist dort rot mit der Meldung von pnpm; 11.29 und 12.21 können es.
- Unter Windows nicht getestet.

### F-072b — fertig 2026-12-14

**Umgesetzt:**
- `template-sync.sh detect` liest das Signal `workspace:` mit `pnpm`, `npm`, `uv` und `go`
  und gibt je Modul, das den Workspace nicht abdeckt, eine Zeile `workspace <modul>
  uncovered` mit allen Fundorten aus. Die Dateien stehen im MANIFEST § Detection.
- `MODULE.md` von ts-node, python und go: Die Zeile `Not covered:` nennt die Signale, der
  Text dahinter, wann das Lizenz-Gate trotzdem alle Pakete prüft.
- `compare` führt die Zeile nicht als Fund.
- `update-conventions`, `choose-stack`, `prep-step` und `step-done` melden den Hinweis, ohne
  etwas zu fragen oder zu schreiben; `HOW-TO-CODE-WITH-CLAUDE.md` nennt ihn.
- Der Validator prüft die Arten der Workspaces überall, wo ein Signal stehen kann, und
  gleicht sie zwischen MANIFEST und Skript ab.
- Tests in `detect.sh` und `compare.sh`; Gegenprobe: 19 eingebaute Fehler, alle erkannt.

**Entscheidungen:**
- Die Bedingung für das Lizenz-Gate steht nur in der `MODULE.md`, die Skills lesen sie dort:
  Sie hängt von Modul, Art und Ort ab und wäre in vier Skills viermal zu pflegen.
- Bei Workspaces nennt `detect` jeden Fundort statt „erster und +N“, weil vom Ort abhängt,
  was abgedeckt ist.
- Die Zeile kommt auch für ein Modul, das das Projekt nicht hat, damit `choose-stack` sie vor
  der Wahl zeigen kann.

**Abweichung vom Plan:** Der Hinweis sagt nicht pauschal „Das Lizenz-Gate prüft alle
Pakete“. Das gilt nur, wenn das Projekt das Modul hat und der Workspace im Root liegt; bei
`workspaces` in der `package.json` allein erst ab pnpm 12.

**Funde:**
- Unabhängiges Review: sieben Befunde, alle nachgestellt und behoben. Drei betrafen die zu
  pauschale Zusage zum Lizenz-Gate, einer den Modus `status`, zwei den Validator, einer zwei
  Beschreibungen.
- Ein Workspace in einem Unterordner wird vom Lizenz-Gate nicht geprüft → F-076 (Zuordnung
  Paketordner → Modul).
- Das Lizenz-Gate in go beurteilt je Paket nur eine Lizenzdatei → eigene Aufgabe, wird nach
  F-072 vorgeschlagen.
- Die geänderten Skills liefen noch nicht in einer eigenen Session.
