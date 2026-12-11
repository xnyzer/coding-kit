---
id: F-089
title: Regeln und Vorlagen für Unit- und Integrationstests aufnehmen
type: change
status: DONE
size: L
created: 2026-11-22
done: 2026-12-11
depends-on:
superseded-by:
---

# F-089 — Regeln und Vorlagen für Unit- und Integrationstests aufnehmen

## Erfassung

**Problem:** Der Standards-Katalog hat kein Test-Fragment, §10 der Kernregeln hat vier
Punkte, das Fragment von ts-node anderthalb Zeilen. Ein Downstream-Projekt hat beim
Aufbau seiner Tests für jede fehlende Regel bezahlt:
- Testdateien und Test-Helfer landeten im veröffentlichten Paket.
- Integrationstests gerieten ins schnelle Gate, weil das Unit-Muster sie mitfing.
- Die Umgebungsprüfung beendete den Prozess, und der Testlauf verschwand ohne Meldung.
- Fünf von fünfzehn Sabotage-Läufen blieben grün, ohne etwas zu beweisen.
- `main` war tagelang rot, weil die Tests lokal gegen ein altes Build-Ergebnis liefen,
  das ein frischer Checkout nicht hat.

**Ziel:** Jedes Projekt bekommt die sprachneutralen Regeln für Unit- und
Integrationstests und über das passende Fragment die Mechanik seines Werkzeugs. Die
Vorlage von ts-node liefert die Konfiguration, die sie durchsetzt. Gleich bleiben
`just check` als Gate vor jedem Commit und der Fragment-Vertrag im MANIFEST.

**Lösungsskizze:**
- Kernregeln §10, sprachneutral:
  - Das schnelle Gate läuft ohne Infrastruktur. Tests gegen echte Dienste laufen
    getrennt, gegen die Dienste statt Mocks, und haben ein eigenes Namensmuster, das der
    Unit-Lauf ausschließt.
  - Tests hängen weder voneinander noch von der Reihenfolge ab; jeder beginnt mit einem
    bekannten Zustand, hergestellt vor dem Test. Testdaten kommen aus Factories, nie mit
    festen IDs und nie aus der Produktion.
  - Ein Wächter-Test wird durch Sabotage bewiesen, nicht durch einen grünen Lauf. Eine
    Sabotage beweist nichts bei einem geteilten, veränderbaren Fixture, bei einer
    Fallback-Kette, deren erstes Glied die Testkonfiguration nicht trifft, bei einer
    Zusicherung auf einen Teilstring, der auch legitim vorkommt, bei einer Liste, die aus
    Umgebungsgründen leer bleibt, und bei gestaffelten Wächtern, die einander verdecken.
    Die Klammer: Eine Zusicherung braucht einen Aufbau, der sie brechen kann.
  - Der Testpfad läuft nie gegen ein Build-Ergebnis, das er nicht selbst erzeugt.
  - Testcode und Test-Helfer bleiben aus dem ausgelieferten Artefakt. Der Ausschluss sitzt
    dort, wo das Artefakt entsteht (Compiler oder Bundler). Der Nachweis: bauen, dann in
    die Ausgabe sehen.
- Ein neues Katalog-Fragment `vitest` (Signal `npm:vitest`, das Modul ts-node zieht es):
  - Integrationstests heißen `*.integration.test.ts`, jedes Unit-Projekt schließt sie
    aus. Die Auswahl läuft über eine Negation statt über eine Aufzählung.
  - Eine Setup-Datei prüft die Umgebung vor jedem Import von Anwendungscode. Sie wirft
    einen Fehler, statt den Prozess zu beenden; in `globalSetup` endet der Lauf sonst
    ohne Bericht.
  - `just test` startet nur das Projekt `unit`, `just test-integration` das Projekt
    `integration`; Test-Helfer liegen in `src/test-support/`.
- Ergänzungen in den Fragmenten:
  - `react`: Komponenten über Rolle und sichtbaren Text testen, nicht über Markup oder
    Klassennamen.
  - `prisma`: Das Test-Schema entsteht per `migrate deploy`, nie per `db push`. Isolation
    über Truncation statt über eine umschließende Transaktion: die Tabellenliste zur
    Laufzeit aus der Datenbank, Zähler zurücksetzen, vor dem Test statt danach.
  - `docker`: Test-Dienste in einer eigenen Compose-Datei, nicht als Profil. Compose
    wertet alle Dienste einer Datei aus, sonst greifen die Pflichtvariablen der Anwendung
    auch im Testlauf.
  - `api-design`: Negativtests an der Auth-Grenze — ohne Token, mit abgelaufenem und mit
    fremdem Token, auf fremde Ressourcen, ohne Berechtigung.
- Modul ts-node: Die mitgelieferte vitest-Config und `tsconfig.build.json` schließen
  Integrationstests und den Ordner `src/test-support/` für Test-Helfer aus. Fragment und
  MODULE.md nennen den Grund (Paketierung).
- Der Workspace-Teil (eine Root-Config mit einem Projekt je Paket) gehört zu F-076.
- python, go und rust: Trennung und `test-integration` in einer eigenen F-Nummer.
- Verworfen:
  - Ein einziges Fragment `testing` für alles. Es brächte Prisma- und Docker-Regeln in
    Projekte ohne diese Werkzeuge. Fragmente mit Signal erreichen nur, wer das Werkzeug
    nutzt.
  - Testcontainers und `services` in der CI. Das eine kostet eine Dependency und Zeit je
    Lauf, das andere beschreibt dieselben Dienste ein zweites Mal und driftet.
  - Stubs für Radix-Selects in jsdom. Das hängt an einer einzelnen Bibliothek.

**Abhängigkeiten:** keine.

**Noch zu analysieren:** geklärt, siehe Spezifikation (Grundlage, Entscheidungen).

## Spezifikation

Grundlage, geprüft am 2026-12-11 am Code, in der Doku von Prisma und Docker und mit
Messungen im Scratchpad:
- vitest 5.1.2 (das Modul ts-node verlangt `^5.1.1`), in einem gerenderten
  ts-node-Projekt:
  - Zwei Projekte `unit` und `integration` unter `test.projects` funktionieren. `unit`
    schließt `**/*.integration.test.ts` über `exclude` aus; `exclude` ersetzt dabei die
    Standardliste, deshalb steht `configDefaults.exclude` davor.
  - `vitest run` ohne `--project` startet beide Projekte; scheitert die
    Umgebungsprüfung von `integration`, läuft keine Datei. `--project unit` bleibt davon
    unberührt.
  - Setup-Datei (`setupFiles`) mit `throw`: Die Testdatei scheitert mit der Meldung. Mit
    `process.exit` fängt vitest 5 den Aufruf ab und meldet ihn. In `globalSetup` beendet
    `process.exit` den ganzen Lauf ohne Testbericht; ein `throw` wird gemeldet.
- `tsc -p tsconfig.build.json` (gemessen): `exclude` hält `src/test-support/` und
  `*.integration.test.ts` aus `dist/`. Importiert Anwendungscode einen Helfer aus
  `src/test-support/`, baut der Compiler ihn trotzdem mit.
- Docker Compose (gemessen): Die Pflichtvariablen (`${VAR:?…}`) aller Dienste einer
  Datei werden ausgewertet, auch für Dienste außerhalb des aktiven Profils. Ein
  Testdienst als Profil startet nicht, wenn eine Variable der App fehlt; eine eigene
  Datei mit nur dem Testdienst startet.
- Prisma-Doku: `db push` gleicht das Schema ohne Migrationsdateien ab und ist für
  Prototypen gedacht; `migrate deploy` wendet die committeten Migrationen an. Eine
  Transaktion, die Code über den gemeinsamen Client öffnet, verschachtelt sich nicht:
  Sie läuft getrennt, und eine Transaktion um den Test kann sie nicht zurückrollen.
- Modul ts-node heute: `just test` ist `vitest run`; die managed `vitest.config.ts`
  schließt nichts aus; die managed `tsconfig.build.json` schließt `**/*.test.ts` aus,
  damit auch `*.integration.test.ts`. §10 hat vier Punkte.
- Die Module python, go und rust trennen Tests heute nicht. In Rust heißen die Tests in
  `tests/` „integration tests“ und brauchen keine Dienste; §10 spricht deshalb von
  „Tests gegen echte Dienste“.
- MANIFEST: Ein Modul zieht Katalog-Fragmente über die Zeile `Standards fragments:` in
  seiner `MODULE.md`, das Sprachfragment zuerst. Rezepte neben dem Standard-Satz sind
  erlaubt (etwa `audit` in rust).

**Stories**, nach Priorität:
1. Wer ein ts-node-Projekt hat, bekommt ein Gate, das ohne Dienste läuft, und ein eigenes
   Rezept für Tests gegen echte Dienste.
2. Wer solche Tests schreibt, sieht an einer klaren Meldung, dass die Umgebung fehlt,
   statt an einem verschwundenen Testlauf.
3. Wer ein Paket baut, findet darin weder Tests noch Test-Helfer und weiß, wie er das
   prüft.
4. Wer einen Wächter-Test schreibt, beweist ihn durch Sabotage und kennt die Fälle, in
   denen eine Sabotage nichts beweist.
5. Wer mit Prisma, Docker, React oder einer API testet, findet die Regeln dafür im
   jeweiligen Fragment.

**Regeln mit Beispielen:**
- R1 — §10: Das schnelle Gate läuft ohne Infrastruktur. Tests gegen echte Dienste
  (Datenbank, Queue) laufen getrennt, gegen die Dienste statt gegen Mocks, mit eigenem
  Namensmuster, das der schnelle Lauf ausschließt. Beispiel:
  `user-repo.integration.test.ts` läuft mit `just test-integration`. Gegenbeispiel: ein
  Test, der eine Datenbank braucht, in `just check`.
- R2 — §10: Tests hängen weder voneinander noch von der Reihenfolge ab. Jeder Test
  beginnt mit einem bekannten Zustand, hergestellt vor dem Test, nicht danach. Testdaten
  kommen aus Factories, nie mit festen IDs und nie aus der Produktion. Beispiel: eine
  Factory erzeugt den Nutzer samt ID. Gegenbeispiele: Test B liest den Nutzer, den Test A
  angelegt hat; Aufräumen im `afterEach`, das nach einem Absturz ausfällt.
- R3 — §10: Ein Wächter-Test wird durch Sabotage bewiesen, nicht durch einen grünen Lauf.
  Keine Beweiskraft hat die Sabotage bei einem geteilten, veränderbaren Fixture, bei
  einer Fallback-Kette, deren erstes Glied die Testkonfiguration nicht trifft, bei einer
  Zusicherung auf einen Teilstring, der auch legitim vorkommt, bei einer Liste, die aus
  Umgebungsgründen leer bleibt, und bei gestaffelten Wächtern, die einander verdecken.
  Die Klammer: Eine Zusicherung braucht einen Aufbau, der sie brechen kann. Beispiel: den
  Wächter auskommentieren, der Test wird rot. Gegenbeispiel: Der Test bleibt grün, weil
  die geprüfte Liste in der Testumgebung leer ist.
- R4 — §10: Der Testpfad läuft nie gegen ein Build-Ergebnis, das er nicht selbst erzeugt.
  Beispiel: vitest lädt die Quellen. Gegenbeispiel: Ein Test importiert `dist/`, das
  lokal von gestern liegt und im frischen Checkout fehlt.
- R5 — §10: Testcode und Test-Helfer bleiben aus dem ausgelieferten Artefakt. Der
  Ausschluss sitzt dort, wo das Artefakt entsteht (Compiler oder Bundler). Der Nachweis:
  bauen, dann in die Ausgabe sehen. Beispiel: Nach `just build` liegt in `dist/` keine
  Testdatei. Gegenbeispiel: Ausschluss nur in `.npmignore`, während der Compiler die
  Helfer mitbaut.
- R6 — `vitest`: Unit-Tests heißen `*.test.ts` und liegen neben dem Code, Tests gegen
  echte Dienste `*.integration.test.ts`. Die Config hat die Projekte `unit` und
  `integration`; `unit` schließt die Integrationstests über `exclude` aus (mit
  `configDefaults.exclude`). `just test` startet `unit`, `just test-integration` startet
  `integration`. Gegenbeispiel: `vitest run` ohne Projekt im Gate.
- R7 — `vitest`: Eine Setup-Datei des Projekts `integration` prüft die Umgebung, bevor
  eine Testdatei Anwendungscode importiert. Sie wirft einen Fehler mit Hinweis, nie
  `process.exit`: In `globalSetup` endet der Lauf sonst ohne Bericht. Beispiel:
  `throw new Error("DATABASE_URL is missing: start the test services first")`.
  Gegenbeispiel: `process.exit(1)`.
- R8 — `vitest`: Test-Helfer liegen in `src/test-support/`, der Build schließt den Ordner
  aus; Anwendungscode importiert nie daraus, sonst baut der Compiler den Helfer trotzdem
  mit. Gegenbeispiel: Factories in `src/utils/`, die ins Paket gehen.
- R9 — `react`: Komponenten über Rolle und sichtbaren Text testen, nicht über Markup
  oder Klassennamen. Beispiel: `getByRole("button", { name: "Save" })`. Gegenbeispiel:
  `container.querySelector(".btn-primary")`.
- R10 — `prisma`: Das Test-Schema entsteht per `migrate deploy`, nie per `db push`.
  Isolation über Truncation vor jedem Test statt über eine umschließende Transaktion:
  die Tabellenliste zur Laufzeit aus der Datenbank, ohne die Migrationstabelle, Zähler
  zurücksetzen. Die Transaktion um den Test kann die Transaktionen nicht zurückrollen,
  die der getestete Code selbst öffnet. Gegenbeispiel: eine feste Tabellenliste, die eine
  neue Tabelle vergisst.
- R11 — `docker`: Test-Dienste in einer eigenen Compose-Datei (`compose.test.yml`), nicht
  als Profil: Compose wertet alle Dienste einer Datei aus, sonst greifen die
  Pflichtvariablen der App auch im Testlauf. Gegenbeispiel: `profiles: ["test"]` in der
  `compose.yml` der App.
- R12 — `api-design`: Negativtests an der Auth-Grenze — ohne Token, mit abgelaufenem und
  mit fremdem Token, auf fremde Ressourcen, ohne Berechtigung. Gegenbeispiel: nur der
  Erfolgsfall.

### Abnahmekriterien

- [x] AC-1 — Gegeben die Kernregeln, dann enthält §10 R1 bis R5, sprachneutral und mit
  „Tests gegen echte Dienste“ statt „Integrationstests“. Negativfall: Nummern und
  Überschriften der Abschnitte bleiben, die vier bisherigen Punkte bleiben, und §10 nennt
  kein Werkzeug. — belegt: §10 gelesen; der Diff fügt nur hinzu (20 Zeilen, keine
  entfernt); die Überschriften `## ` sind vor und nach dem Diff gleich; in §10 kein
  Treffer für „integration“ und für Werkzeugnamen, als Rezept nur das schon vorhandene
  `just check`; Zeilenbreiten mit python geprüft; `just check` grün.
- [x] AC-2 — Gegeben der Katalog, dann gibt es das Fragment `vitest` mit R6 bis R8 und
  eine Katalogzeile mit dem Signal `npm:vitest`; die `MODULE.md` von ts-node zieht es
  nach `typescript-lang`. Negativfall: Ein Projekt mit `npm:vitest` ohne Modul ts-node
  bekommt das Fragment von `detect` vorgeschlagen, ein Projekt ohne vitest nicht.
  — belegt: Fragment und Katalogzeile gelesen; Render-Test „module fragment, language
  fragment, then vitest“ (Slot `ts-node typescript-lang vitest`), ein frischer Render im
  Scratchpad zeigt dieselbe Reihenfolge; Tests der Gruppe `detect`: `npm:vitest` ohne
  Modul ts-node meldet `vitest` als `missing`, mit Modul als `covered`, ohne vitest
  keinen Treffer; die neuen Tests werden bei Sabotage rot.
- [x] AC-3 — Gegeben ein frisch gerendertes ts-node-Projekt, wenn `just check` läuft,
  dann ist es grün und startet nur das Projekt `unit`; eine Datei `*.integration.test.ts`
  läuft nicht in `just check`, aber mit `just test-integration`; nach `just build` liegen
  in `dist/` weder Testdateien noch `src/test-support/`. Negativfall: Jede `*.test.ts`
  unter `src/`, die kein Integrationstest ist, läuft weiter in `just check`. — belegt:
  im Scratchpad ein ts-node-Projekt gerendert, `pnpm install`: `just check` grün und nur
  mit `|unit|`; `src/user.integration.test.ts` läuft nicht in `just check`, aber mit
  `just test-integration`; `src/deep/nested/thing.test.ts` läuft in `just check`; nach
  `just build` liegen in `dist/` nur `index.*`; Render-Tests für `--project unit`,
  `test-integration`, `exclude` und `src/test-support/**`.
- [x] AC-4 — Gegeben die Fragmente `react`, `prisma`, `docker` und `api-design`, dann
  enthalten sie R9 bis R12. Negativfall: keine Testbibliothek als Pflicht und kein Teil
  für Workspaces. — belegt: die vier Fragmente gelesen, R9 in `react` (Abschnitt
  Testing), R10 in `prisma` (Abschnitt Tests), R11 in `docker` (Compose), R12 in
  `api-design` (Security boundary); die Suche nach Testing Library, `@testing-library`,
  `jest-dom`, Workspace und Monorepo in den vier Fragmenten bleibt ohne Treffer;
  `just check` grün.
- [x] AC-5 — Gegeben ein ts-node-Projekt aus dem gepushten Stand, wenn es abgeglichen
  wird, dann kommen `vitest.config.ts`, `justfile` und `tsconfig.build.json` ohne eigene
  Änderung als `template-only`, das Fragment `vitest` kommt neu dazu, und der
  CHANGELOG-Eintrag unter `### Template` sagt, dass `*.integration.test.ts` danach nicht
  mehr in `just check` laufen und wie man sie startet. Negativfall: Eigene Änderungen an
  anderen Zeilen dieser Dateien bleiben erhalten. — belegt: Abgleich eines
  ts-node-Projekts aus 3.14.2 im Scratchpad nachgestellt (`base-from-history`,
  `snapshot`, `merge`, `zones`): ohne eigene Änderung kommen `vitest.config.ts`,
  `justfile` und `tsconfig.build.json` als `template-only`, das Fragment `vitest` als
  `new`; mit eigenen Zeilen an anderen Stellen `merged` mit beiden Seiten; mit den
  Fragmenten `react`, `prisma`, `api-design` und `docker` kommt `CODING-STANDARDS.md` als
  `template-only`, mit eigener Regel in §9 als `merged`, jedes Fragment einzeln als
  `differs`; nach der letzten Änderung erneut gelaufen. CHANGELOG 3.15.0 gelesen: Der
  Punkt zum Modul ts-node sagt, dass `*.integration.test.ts` nicht mehr in `just check`
  laufen und wie man sie startet; `just version-rule --since origin/main` OK.

### Randfälle

- EC-1 — Bestandsprojekt mit `*.integration.test.ts`, die bisher in `just check` liefen →
  sie laufen nur noch mit `just test-integration`; der CHANGELOG nennt es.
- EC-2 — Bestandsprojekt mit eigener `vitest.config.ts` → Drei-Wege-Merge; bei einem
  Konflikt entscheidet der Nutzer, eine `keep`-Zeile ist möglich.
- EC-3 — Projekt ohne Tests gegen echte Dienste → `just test-integration` meldet „No
  test files found“ und endet mit Fehler; `just check` bleibt unberührt.
- EC-4 — Die Umgebungsprüfung scheitert → nur das Projekt `integration` scheitert, mit
  der Meldung der Setup-Datei; der Unit-Lauf bleibt unberührt.
- EC-5 — Anwendungscode importiert einen Helfer aus `src/test-support/` → der Compiler
  baut ihn mit; R8 verbietet den Import, der Nachweis aus R5 deckt ihn auf.
- EC-6 — Truncation trifft die Migrationstabelle → sie bleibt ausgenommen (R10), sonst
  wendet `migrate deploy` alle Migrationen erneut an.
- EC-7 — Workspace mit mehreren Paketen → nicht Teil von F-089 (F-076).

### Nicht-Ziele

- Trennung und Rezept `test-integration` für python, go und rust → eine neue F-Nummer,
  die das Rezept in den Vertrag im MANIFEST aufnimmt.
- Kein CI-Job für Tests gegen echte Dienste im Template; das Fragment sagt, wie ein
  Projekt einen anlegt.
- Die Root-Config für Workspaces → F-076.
- Kein einziges Fragment `testing`, keine Testcontainers, keine `services` in der CI,
  keine Stubs für Radix-Selects (Verworfen in der Erfassung).
- Keine Testbibliothek (etwa Testing Library) als Dependency im Template.

### Tests

- AC-1, AC-4: Texte gelesen; Überschriften `## ` der `CODING-STANDARDS.md` vor und nach
  dem Diff gleich; Zeilenbreiten mit python; `just check` (Marker, Validator).
- AC-2: Render-Test: Reihenfolge im Slot `ts-node typescript-lang vitest`; Test in der
  Gruppe `detect`: `npm:vitest` ohne Modul ts-node meldet das Fragment `vitest` als
  `missing`.
- AC-3: im Scratchpad ein ts-node-Projekt rendern, `pnpm install`, `just check` (nur
  `unit`), eine `*.integration.test.ts` dazu, `just test-integration`, `just build` und
  `dist/` ansehen. Render-Tests: das Rezept `test` mit `--project unit`, das Rezept
  `test-integration`, `src/test-support/**` in der gerenderten `tsconfig.build.json`.
- AC-5: Abgleich im Scratchpad (`base-from-history` mit dem gepushten Stand, `snapshot`,
  `merge`, `zones`), einmal mit unveränderten und einmal mit eigenen Änderungen;
  CHANGELOG gelesen; `just version-rule --since origin/main`.
- Alle: `just check-all` unter dash und bash, mit System-awk und mawk.

### Einbettung

Berührt: `template/core/CODING-STANDARDS.md` (§10), `template/modules/standards/`
(`vitest.md` neu, `README.md` mit der Katalogzeile, `react.md`, `prisma.md`, `docker.md`,
`api-design.md`), im Modul ts-node `MODULE.md` (Zeile `Standards fragments:`, Teile,
Wartung), `CODING-STANDARDS.part.md` (Zeile zu Tests), `justfile` (`test`,
`test-integration`), `files/vitest.config.ts` und `files/tsconfig.build.json` (beide
managed), Tests in `tests/template-sync/`, CHANGELOG mit `### Template` und
`plugin.json`. Ob das MANIFEST eine neue Katalog-Datei nennen muss, prüft der Bau; der
Fragment-Vertrag selbst bleibt. Die Skills bleiben: Sie lesen die Zeile
`Standards fragments:`. Bestandsprojekte holen alles über update-conventions. F-088 hat
`react`, `api-design`, `docker` und §8 gerade geändert, F-089 setzt darauf auf; F-110
ändert danach `docker`, F-105 den Katalog; F-076 nimmt den Teil für Workspaces. Kein ADR,
kein Widerspruch zu Zielen oder Nicht-Zielen. Folge-Nummer: Tests gegen echte Dienste in
python, go und rust trennen (neu, über `/coding-kit:add-feature`).

### Offene Fragen

Keine.

### Entscheidungen

- 2026-12-11 — Größe L (Empfehlung): Die managed `vitest.config.ts` und `justfile`
  ändern das Gate jedes ts-node-Projekts, dazu ein neues Fragment, §10 und vier Fragmente.
- 2026-12-11 — Tests gegen echte Dienste laufen nicht in `just check`, sondern mit dem
  Rezept `just test-integration`; kein CI-Job im Template (Nutzer, Empfehlung). Verworfen:
  beides in `just check` (jeder Commit bräuchte Dienste) und ein CI-Job im Fragment (das
  Template kennt die Dienste nicht).
- 2026-12-11 — Erst ts-node; python, go und rust bekommen eine eigene F-Nummer, die
  `test-integration` in den Rezept-Vertrag aufnimmt (Nutzer, Empfehlung). Verworfen: alle
  Module jetzt (deutlich größer) und für die anderen nur Text (Module verhalten sich
  verschieden).
- 2026-12-11 — Das Prinzip des bekannten Ausgangszustands steht in §10, Truncation und
  `migrate deploy` im Fragment `prisma` (Nutzer, Empfehlung). Verworfen: alles in §10
  (verböte Transaktionen auch dort, wo sie funktionieren) und nur im Fragment `prisma`
  (andere Datenbank-Bibliotheken hätten keine Regel).
- 2026-12-11 — „Werfen statt beenden“ wird mit `globalSetup` begründet: vitest 5 fängt
  ein `process.exit` in `setupFiles` ab, in `globalSetup` endet der Lauf ohne Bericht.
- 2026-12-11 — Test-Helfer liegen in `src/test-support/` (Empfehlung): innerhalb von
  `src`, damit `tsc` und Biome sie prüfen; der Build schließt den Ordner aus.
- 2026-12-11 — §10 sagt „Tests gegen echte Dienste“, weil Rust „integration tests“ für
  Tests ohne Dienste nutzt; das Dateimuster `*.integration.test.ts` bleibt, es kommt aus
  der Projektpraxis.

## Plan

**Größe:** L — rund 15 Dateien und 200 Zeilen; die Unsicherheit ist durch die Messungen
klein, aber die managed `vitest.config.ts` und `justfile` ändern das Gate jedes
ts-node-Projekts, und ein neues Fragment kommt in jeden Slot von ts-node.

**Ansatz:** Die sprachneutralen Regeln kommen als neue Spiegelstriche in §10, die
Mechanik von vitest in ein neues Katalog-Fragment, das das Modul ts-node über seine
Zeile `Standards fragments:` zieht. Das Modul setzt sie selbst um: Die
`vitest.config.ts` bekommt die Projekte `unit` und `integration`, das Rezept `test`
startet nur `unit`, ein neues Rezept `test-integration` das Projekt `integration`, und
die `tsconfig.build.json` schließt `src/test-support/` aus. Die vier übrigen Fragmente
bekommen je einen Punkt. Verworfen: Integrationstests in `just check`, ein CI-Job im
Fragment, die Trennung für alle Module jetzt und die ganze Truncation-Regel in §10
(Spezifikation, Entscheidungen). Erkennung: entfällt, F-089 bringt dem Kit keine neuen
Werkzeuge; keine neuen Dependencies, Endpunkte oder Config. Version 3.15.0, solange sie
unveröffentlicht ist, sonst die nächste.

### F-089a — Kernregeln §10

Erfüllt AC-1. Zuerst, weil das Fragment `vitest` auf §10 verweist.
- `core/CODING-STANDARDS.md`: in §10 fünf Spiegelstriche mit R1 bis R5, nach den vier
  bisherigen Punkten.
- CHANGELOG 3.15.0: ein Punkt unter `### Template`.

### F-089b — Fragment `vitest` und Modul ts-node

Erfüllt AC-2, AC-3 und von AC-5 den Teil zu `vitest.config.ts`, `justfile` und
`tsconfig.build.json`; Randfälle EC-1 bis EC-5.
- `standards/vitest.md` (neu): R6 bis R8; dazu, wie ein Projekt einen CI-Job für
  `just test-integration` anlegt.
- `standards/README.md`: Katalogzeile `vitest` mit dem Signal `npm:vitest`.
- Modul ts-node: `MODULE.md` (Zeile `Standards fragments:` mit `typescript-lang,
  vitest`, Teile, Wartung), `CODING-STANDARDS.part.md` (die Zeile zu Tests verweist auf
  das Fragment), `justfile` (`test` mit `--project unit`, neues Rezept
  `test-integration`), `files/vitest.config.ts` (Projekte), `files/tsconfig.build.json`
  (`src/test-support/**`).
- MANIFEST, falls es Katalog-Dateien nennt.
- Tests: Render-Tests (Reihenfolge im Slot, Rezepte, Config), ein Test in der Gruppe
  `detect` für `npm:vitest` ohne Modul ts-node.
- Nachweis im Scratchpad: Render, `pnpm install`, `just check`, eine
  `*.integration.test.ts`, `just test-integration`, `just build` und `dist/` ansehen;
  Abgleich aus dem gepushten Stand mit unveränderten und eigenen Dateien.
- CHANGELOG 3.15.0: Punkte für das Fragment und das Modul, mit dem Hinweis zu EC-1.

### F-089c — Fragmente `react`, `prisma`, `docker`, `api-design`

Erfüllt AC-4 und den Rest von AC-5; Randfälle EC-6 und EC-7.
- `react.md`: R9. `prisma.md`: R10. `docker.md`: R11. `api-design.md`: R12.
- Abgleich im Scratchpad mit allen Texten (Fragmente einzeln, §10 per Merge).
- CHANGELOG 3.15.0 ergänzen.

**Folge-Nummer:** Tests gegen echte Dienste in python, go und rust trennen, mit
`test-integration` im Rezept-Vertrag — nach der Freigabe dieses Plans über
`/coding-kit:add-feature`, mit eigener Vorschau.

## Verlauf

### F-089a — fertig 2026-12-11

**Umgesetzt:**
- `core/CODING-STANDARDS.md`, §10: fünf Spiegelstriche nach den vier bisherigen Punkten,
  R1 bis R5 in dieser Reihenfolge. Das schnelle Gate läuft ohne Infrastruktur, Tests
  gegen echte Dienste laufen getrennt mit eigenem Namensmuster oder eigener Markierung.
  Tests sind unabhängig und beginnen mit einem bekannten Zustand, hergestellt vor dem
  Test, mit Testdaten aus Factories. Ein Wächter-Test wird durch Sabotage bewiesen, mit
  den fünf Fällen ohne Beweiskraft und der Klammer. Kein Lauf gegen ein Build-Ergebnis,
  das der Testpfad nicht selbst erzeugt. Testcode und Helfer bleiben aus dem Artefakt;
  der Ausschluss sitzt dort, wo es entsteht, der Nachweis ist Bauen und Hineinsehen.
- CHANGELOG 3.15.0: Die Kopfzeile nennt F-089, unter `### Template` steht ein Punkt zu
  §10 nach dem zu §8.

**Entscheidungen:**
- §10 nennt als Rezept nur `just check`, das dort schon stand. `just test-integration`
  bleibt draußen, weil python, go und rust es erst mit F-112 bekommen.
- R3 erklärt den Wächter-Test in einem Halbsatz: ein Test, der eine Prüfung bewacht
  (Validierung, Berechtigung, Ausschluss).

**Abweichung vom Plan:**
- R5 nennt „compiler, bundler or build backend“ statt nur Compiler oder Bundler: Bei
  Python erzeugt das Build-Backend das Paket, ohne den Zusatz passte die Regel dort nicht.
- R1 sagt „name pattern or marker“ statt nur Namensmuster: Go und Rust trennen solche
  Tests über Build-Tags, Testnamen oder Attribute, nicht über Dateinamen.

**Funde:**
- Unabhängiges Review, ein Befund: R1 legte mit „file-name pattern“ den Mechanismus auf
  Dateinamen fest, `go test` kann Dateien aber nicht nach Namen ausschließen. Am Text
  bestätigt und behoben (siehe Abweichung), im CHANGELOG mitbehoben; R4 und R5 legen
  keinen Mechanismus fest.

### F-089b — fertig 2026-12-11

**Umgesetzt:**
- Fragment `standards/vitest.md` (neu) mit R6 bis R8 und einem Punkt zum CI-Job für Tests
  gegen echte Dienste, den das Projekt selbst anlegt; Katalogzeile `vitest` mit dem
  Signal `npm:vitest`.
- Modul ts-node: `vitest.config.ts` mit den Projekten `unit` (alle `*.test.ts` ohne
  `**/*.integration.test.ts`, hinter `configDefaults.exclude`) und `integration`;
  `just test` startet `--project unit`, das neue Rezept `just test-integration`
  `--project integration`; `tsconfig.build.json` schließt `src/test-support/**` aus.
  `MODULE.md` zieht `typescript-lang, vitest` und nennt in den Wartungshinweisen die
  Gründe; das Modul-Fragment verweist auf das Fragment `vitest`.
- Tests: fünf neue und zwei angepasste Render-Tests (Slot-Reihenfolge, beide Rezepte,
  `exclude`, Build-Ausschluss, Node-Typen), fünf Prüfungen in der Gruppe `detect`; jeder
  neue Wächter-Test wird bei Sabotage rot.
- CHANGELOG 3.15.0: Punkte für das Fragment, das Modul mit dem Hinweis zu EC-1 und die
  `tsconfig.json`.

**Entscheidungen:**
- Das Template liefert keine Setup-Datei für `integration`, die managed
  `vitest.config.ts` nennt keine `setupFiles`: Neue Seed-Dateien ohne Zonen erreichen
  Bestandsprojekte nicht, ein Verweis auf eine fehlende Datei ließe dort
  `just test-integration` scheitern. Ein Projekt ergänzt die Zeile selbst; der
  Drei-Wege-Merge behält sie (gemessen).
- Das MANIFEST bleibt: Es nennt Katalog-Dateien nicht einzeln.

**Abweichung vom Plan:**
- Die Seed-`package.json` bekommt `test` mit `--project unit` und `test:integration`:
  Sonst startete `pnpm test` in neuen Projekten auch die Tests gegen Dienste.
- `tsconfig.json` des Moduls nennt `"types": ["node"]`, mit Render-Test,
  Wartungshinweis und CHANGELOG-Punkt (siehe Funde).

**Funde:**
- Vorhandener Fehler, behoben: Seit TypeScript 6 ist `types` leer voreingestellt; die
  managed `tsconfig.json` nannte keine Typen, `tsc` kannte weder `process` noch
  `node:fs`. Jedes ts-node-Projekt scheiterte in `just check` am ersten Import einer
  Node-API; der Beispielcode nutzt keine, deshalb fiel es erst mit der Setup-Datei aus
  R7 auf. Gemessen: ohne die Zeile Exit 1, mit ihr 0.
- Unabhängiges Review, ein Befund: Das Modul-Fragment sagte, `tsconfig.build.json` halte
  Tests und Helfer „never“ aus dem Paket; ein importierter Helfer wird aber mitgebaut
  (EC-5). Am Text bestätigt und behoben, jetzt mit Vorbehalt und dem Nachweis nach
  `just build`; im CHANGELOG mitbehoben. Das Fragment `vitest` nennt den Vorbehalt schon.
- Nachweis im Scratchpad (frischer Render, `pnpm install`): EC-3 — `just test-integration`
  ohne Dateien meldet „No test files found“, Exit 1; EC-4 — wirft die Setup-Datei,
  scheitert nur `integration` mit ihrer Meldung, `just check` bleibt grün; EC-5 —
  importiert Anwendungscode einen Helfer, liegt `dist/test-support/factories.js` im Build.
- Abgleich eines Projekts aus 3.14.2 nachgestellt: Ohne eigene Änderung kommen
  `vitest.config.ts`, `justfile`, `tsconfig.build.json` und `tsconfig.json` als
  `template-only`, das Fragment `vitest` als `new`; mit eigenen Zeilen an anderen Stellen
  `merged` mit beiden Seiten; eine eigene Zeile im Block `test` der `vitest.config.ts`
  gibt einen Konflikt (EC-2). Damit ist der Teil von AC-5 zu diesen Dateien belegt; der
  Rest folgt mit F-089c.

### F-089c — fertig 2026-12-11

**Umgesetzt:**
- `react`: neuer Abschnitt Testing mit R9 — Komponenten über Rolle und sichtbaren Text
  testen, `getByRole` als Beispiel, ohne Pflicht-Bibliothek.
- `prisma`: neuer Abschnitt Tests mit R10 — Test-Datenbank aus den committeten
  Migrationen, nie per Schema-Abgleich; Truncation vor jedem Test statt einer
  Transaktion um den Test, Tabellenliste zur Laufzeit, ohne Prismas eigene Verwaltung,
  Zähler zurücksetzen; Testdateien mit gemeinsamer Datenbank laufen nacheinander.
- `docker`: unter Compose R11 — Test-Dienste in `compose.test.yml` mit eigenem
  Projektnamen statt als Profil; `up --wait` wartet, bis sie gesund sind.
- `api-design`: unter Security boundary R12 — Negativtests an der Auth-Grenze mit den
  erwarteten Statuscodes.
- Modul ts-node und Fragment `vitest` (Befund des Reviews): Das Projekt `integration`
  lässt seine Dateien nacheinander laufen (`fileParallelism: false`), mit Render-Test,
  Wartungshinweis und Regel im Fragment.
- CHANGELOG 3.15.0: ein Punkt für die vier Fragmente, die Punkte zu `vitest` ergänzt.

**Entscheidungen:**
- R10 nennt Prisma ORM 7 und 8 nebeneinander: `prisma migrate deploy` und die Tabelle
  `_prisma_migrations` bis 7, `prisma db migrate` und das Schema `prisma` ab 8 (Nutzer,
  Empfehlung). Prisma ORM 8 steht auf npm schon als Release-Kandidat unter `latest`;
  die Regel aus der Spezifikation hätte Projekten nach dem Umstieg einen Befehl
  genannt, den es dort nicht mehr gibt. Verworfen: nur Prisma 7 (falsch nach dem
  Umstieg) und nur das Prinzip ohne Befehle (hilft beim Umsetzen weniger).
- Das Projekt `integration` läuft seriell statt parallel: Die Testdateien teilen die
  Dienste, und eine Truncation in einer Datei träfe einen laufenden Test einer anderen.
  Das Projekt ist neu in der unveröffentlichten 3.15.0, kein Projekt verlässt sich auf
  das parallele Verhalten. Parallel nur mit einer Datenbank je Worker.

**Abweichung vom Plan:**
- R10 nennt beide Prisma-Versionen statt nur `migrate deploy` und die Migrationstabelle
  (siehe Entscheidungen).
- R11 und R12 nennen zusätzlich den Startbefehl mit `--wait` und den eigenen
  Projektnamen bzw. die erwarteten Statuscodes.
- Aus dem Review: `vitest.config.ts` des Moduls ts-node (aus F-089b) bekommt
  `fileParallelism: false` für `integration`, das Fragment `vitest` die Regel dazu.

**Funde:**
- Unabhängiges Review, zwei Befunde, beide am Text und mit Messung bestätigt und
  behoben:
  - R10: Truncation isoliert nur, wenn die Testdateien nicht gleichzeitig laufen;
    vitest startet Dateien standardmäßig parallel. Gemessen: zwei Dateien mit je 600 ms
    brauchen zusammen 725 ms, mit `fileParallelism: false` im Projekt 1,40 s. R10 nennt
    die Bedingung; gleiche Lage in der Config des Moduls und im Fragment `vitest`
    mitbehoben.
  - R11: Ohne `name:` nimmt Compose den Ordnernamen als Projektnamen; `compose.test.yml`
    im selben Ordner landet im Projekt der App, und ein gleichnamiger Testdienst ersetzt
    den Container der App (Compose-Doku). R11 verlangt einen eigenen Projektnamen; im
    CHANGELOG mitbehoben.
- Neue Aufgabe F-113 (Fragment `prisma` für Prisma ORM 8 prüfen und anpassen), über
  `/coding-kit:add-feature` angelegt und eigens committet: Der Rest des Fragments
  beschreibt Prisma ORM 7.
