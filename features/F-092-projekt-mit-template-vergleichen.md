---
id: F-092
title: Projekt jederzeit vollständig mit dem aktuellen Template vergleichen
type: feature
status: DONE
size: L
created: 2026-11-22
done: 2026-12-09
depends-on: F-091
superseded-by:
---

# F-092 — Projekt jederzeit vollständig mit dem aktuellen Template vergleichen

## Erfassung

**Problem:** Den ganzen Abstand eines Projekts zum aktuellen Template zeigt kein Bericht.
`status` vergleicht mit dem Snapshot, also dem Template des letzten Laufs (bei „diesmal
nicht“ einem noch älteren), und der Merge meldet nur, was das Template seit der Basis
geändert hat. Was frühere Läufe behalten haben, was aus alten Template-Versionen stammt
und was in Projekten liegt, die nie auf dem Template gestartet sind, bleibt unsichtbar.
Wer ein Projekt ganz angleichen will, findet diese Abweichungen nicht.

**Ziel:** Als Nutzer möchte ich ein Projekt jederzeit vollständig mit dem aktuellen
Template vergleichen lassen, unabhängig von seiner Vorgeschichte, damit ich es gezielt
ans Template angleichen und in Sonderfällen das Template anpassen lassen kann. Der
neueste Vergleich genügt, ohne ältere nachzupflegen.

**Lösungsskizze:**
- Ein eigener Hintergrund-Skill `compare-template` ohne Slash-Befehl, nur lesend. Er
  schreibt nur `private/template-migration/comparison.md`, die jeder Vergleich ersetzt,
  und neue Einträge in die Vorschlagsdatei aus F-091. Claude startet ihn nach einem Ja in
  update-conventions oder auf ausdrückliche Bitte, auch ohne Migration.
- **Frage am Ende von update-conventions:** Nach jedem Lauf fragt der Skill, ob der
  Vergleich laufen soll. Die Frage hat keine Vorauswahl, ohne ausdrückliches Ja läuft er
  nicht. Bei `alle` kommt eine Frage am Ende, in der der Nutzer die Projekte wählt.
- **Mechanik im Skript, Beschreibung durch einen Agenten:**
  - Ein Skript-Befehl `compare` erzeugt den mechanischen Teil: einen frischen Render des
    aktuellen Templates mit den Antworten des Projekts und den direkten Vergleich damit
    (`status --base <soll>`), ohne Snapshot, Basis oder Merge-Klassen. Dazu Zonen,
    Fragmente, Registry, Erkennung, Lock-Prüfung, Altlasten und projekteigene Dateien in
    Template-Bereichen. Fehlen die Antworten, werden sie wie in der Vorschau von `status`
    abgeleitet und als abgeleitet markiert.
  - Der Plugin-Agent `deviation-analyst` (Sonnet, Effort `medium`) mit frischem Kontext,
    wie der Reviewer von step-done und nur mit lesenden Werkzeugen, liest diese
    Ausgaben, die betroffenen Projektdateien, den vorigen Vergleich und die Protokolle
    der Läufe. Er schreibt Beschreibung, Grund, Kategorie und Verlust je Abweichung. Der
    Skill schreibt die Datei. So bleibt der Kontext des Migrationslaufs klein, und der
    Vergleich hängt nicht an dessen Entscheidungen.
  - Unveränderte Abweichungen übernehmen Beschreibung und Grund aus dem vorigen
    Vergleich. Neu beschrieben werden nur neue oder geänderte, deshalb ist der erste
    Vergleich eines alten Projekts der teure.
- Inhalt:
  - Managed Dateien: die ganze Datei gegen den Render, mit Umfang und kurzer
    Beschreibung jeder Abweichung.
  - Seed-Dateien: jede Zone (gleich, weicht ab, `override`, `unmarked`, fehlt). Inhalt
    außerhalb der Zonen gehört dem Projekt und wird nur mit seinem Umfang genannt.
  - Standards-Slot: je Fragment gleich, abweichend, projektlokal oder laut Erkennung
    fehlend.
  - Ziele, die das Template rendert und das Projekt nicht hat, auch über `skip`.
  - Altlasten: Ziele aus MANIFEST § Removed and renamed targets, alte Formate
    (`PROGRESS.md`, `instructions.md`) und projekteigene Dateien in Bereichen, die das
    Template verwaltet (`.github/`, `.claude/`, `scripts/`, Werkzeug-Configs), etwa eine
    zweite CI. Die Tabelle beginnt erst mit 2.0.0, ältere Reste findet nur dieser Blick.
  - Vertrag: Toolchain in `mise.toml` und `mise.lock`, Hooks; die Pflicht-Rezepte des
    justfile prüft F-073. Stempel und Antworten gegen die Erkennung (Modul, Fragmente,
    Host).
  - Registry: Zeilen ohne Abweichung, Abweichungen ohne Zeile, die Rules-Zeilen.
  - Konkretisierungen (`template:adapt`, Platzhalter, optionale Blöcke) stehen getrennt
    von den Abweichungen.
  - Jede Abweichung mit Ort (Datei, Zone, Abschnitt oder Hunk), Art (Override, `keep`,
    `skip`, `adapt`, unregistriert, Altlast, projekteigen), Grund mit seiner Herkunft
    (Registry, Protokoll eines Laufs, voriger Vergleich, unbekannt) und einer Kategorie:
    Projekt-Besonderheit, Lücke im Template, aus Zeit- oder Risikogründen
    zurückgestellt, Fehler im Kit (mit F-Nummer, wenn bekannt), oder offen, wenn kein
    Grund belegt ist. Dazu, was das Template dort hätte und was beim Übernehmen verloren
    ginge.
  - Abweichungen der Kategorien „Lücke im Template“ und „Fehler im Kit“ mit belegtem
    Grund trägt der Skill als Vorschläge in die Datei aus F-091 ein.
- Kopfblock aus `feld: wert`-Zeilen: Datum, Template-Version, gegen die verglichen wurde,
  Plugin-Version des Vergleichs, Stempel des Projekts, Antworten vorhanden oder
  abgeleitet, Modul, Fragmente, Host, Sichtbarkeit, Commit, auf dem verglichen wurde,
  Protokoll des Laufs, aus dem er gestartet wurde (oder ohne Lauf), Zahl der
  Abweichungen je Art, Datum des vorigen Vergleichs.
- Vor dem Schreiben prüft `git check-ignore`, dass die Datei ignoriert ist. Keine Werte
  von Secrets. Nur feststellen: keine Empfehlungen, keine Änderung am Projekt.
- Sprache: die Antwortsprache des Nutzers.
- Verworfen:
  - Eine Option in update-conventions oder ein Ausbau von `status`. Die beiden fragen,
    was der nächste Lauf ändert; der Vergleich fragt, wie weit das Projekt vom Template
    entfernt ist. In einem eigenen Skill ist „nur lesend“ Teil der Struktur, und
    update-conventions wird nicht noch größer (vgl. F-082).
  - Den Vergleich nach jedem Lauf von selbst starten. Er kostet beim ersten Mal viel,
    deshalb entscheidet der Nutzer je Lauf.
  - Den Vergleich aus den Merge-Ergebnissen oder dem Snapshot ableiten. Beide kennen nur
    den Abstand zur Basis, nicht zum aktuellen Template.
  - Den Skill mit `context: fork` statt eines Agenten. Das Kit nutzt das Feld nicht, weil
    offen ist, ob ein solcher Skill aus einem laufenden Skill heraus startet
    (`docs/skill-authoring.md`).
  - Protokoll und Vergleich in einer Datei. Der Vergleich ist die Arbeitsliste fürs
    Angleichen und soll nicht in den Einzelheiten eines Laufs untergehen.

**Abhängigkeiten:** F-091 (Vorschlagsdatei und Protokoll als Quelle der Gründe). Nimmt
die Prüfungen aus F-073 (Vertrag) und F-075 (Zonen) auf, sobald es sie gibt; in
Monorepos je Paket, sobald F-076 steht.

**Geklärt** in der Spezifikation (Entscheidungen 2026-12-08): Angleichen als eigene
F-Nummer, von Hand angelegte Protokolle als Quelle des Agenten, fertige Diffs vom Skript,
Name `compare-template`.

## Spezifikation

Grundlage ist der Code-Stand vom 2026-12-08 (3.13.0, unveröffentlicht):
- `status --base <Render>` vergleicht die managed Ziele direkt mit einem Render:
  `unchanged`, `extends`, `deviates`, `missing`, `never-had`, mit Zählung und
  Registry-Art.
- `hunks` liefert die nummerierten Hunks vom Projekt zu einer Datei in einem Ordner; mit
  dem Render als Ordner zeigt es, was das Template dort hätte.
- `zones --base <Render>` vergleicht Zonen und Fragmente mit dem Render als Basis.
- `detect`, `lock-check` und `host` gibt es. `lock-check` bricht ohne `mise.toml` mit
  Exit 1 ab, ohne eine auswertbare Zeile (F-073).
- Kein Befehl prüft die Tabelle der entfernten Ziele unabhängig vom Stempel, findet
  projekteigene Dateien in Template-Ordnern, listet Registry-Zeilen ohne passende
  Abweichung oder erkennt die Abweichungen eines früheren Vergleichs wieder.
- Antworten leitet nur der Skill-Text ab (update-conventions A3 Schritt 1), kein Skript.
- Plugin-Agents haben nur `Read`, `Grep` und `Glob` (Validator); Befehle führen sie nicht
  aus.
- Die Beschreibung von update-conventions steht bei 1535 von 1536 Zeichen.

### Regeln

**R1 — Start.** `compare-template` ist ein Hintergrund-Skill (`user-invocable: false`,
`disable-model-invocation: false`) ohne Slash-Befehl. Claude startet ihn nur nach einem
ausdrücklichen Ja am Ende von update-conventions oder wenn der Nutzer ausdrücklich einen
vollständigen Vergleich mit dem Template verlangt. update-conventions fragt nach jedem
Lauf, der ein Projekt bearbeitet — A2 bis A6, `revise` und `status` —, nach dem Schließen
des Protokolls, ob der Vergleich laufen soll: ohne Vorauswahl, ohne ausdrückliches Ja
läuft er nicht. Keine Frage nach einem Abbruch und keine, wenn Git
`private/template-migration/` des Projekts nicht ignoriert. Bei `alle` kommt nach dem
letzten Projekt eine Frage mit Auswahl der bearbeiteten Projekte, für die das nicht gilt,
keins vorausgewählt; danach je gewähltes Projekt ein Vergleich. `global` allein fragt
nicht.

**R2 — Mechanik.** Ein neuer Befehl `template-sync.sh compare` rendert das aktuelle
Template mit den Antworten des Projekts, mit den Seed-Dateien, und vergleicht das Projekt
damit — ohne Snapshot, Basis oder Merge-Klassen. Er schreibt nur in einen Ausgabeordner:
eine Zeile je Fund (Bereich, Ort, Art, Zustand, Zählung, Registry-Art, Schlüssel,
Prüfsumme, Stand gegenüber dem vorigen Vergleich), je abweichendes Ziel die Hunks
Projekt → Render, je abweichende Zone und je abweichendes Fragment beide Blöcke, und den
Kopfblock (R6). Ins Projekt schreibt er nichts. Funde:
- **Managed Ziele:** Zustand wie `status --base`, auch `skip`-Ziele und Ziele, die das
  Projekt nicht hat (`missing`, `never-had`); reine Ergänzungen getrennt von
  Abweichungen.
- **Seed-Dateien:** jede Zone wie `zones` gegen eine leere Basis, sodass eine fehlende
  Zone `bare`, `unmarked` oder `unconfirmed` heißt; eine Datei, die das Projekt nicht hat,
  nur mit ihrer eigenen Zeile. Inhalt außerhalb aller Zonen nur mit seiner Zeilenzahl.
- **Standards-Slot:** je Fragment gleich, abweichend oder projektlokal; dazu, was
  `detect` als fehlend meldet.
- **Altlasten:** jedes alte Ziel aus MANIFEST § Removed and renamed targets, das im
  Projekt liegt, unabhängig vom Stempel; `PROGRESS.md` mit FEATURE-INDEX und
  `.claude/instructions.md`; Dateien, die Git im Arbeitsbaum listet (ohne ignorierte),
  direkt in Ordnern, in denen das Template managed Ziele rendert — außer den Zielen
  selbst, den Vertragsdateien unter `.claude/` (Antworten, Stempel, Registry, Snapshot)
  und den Dateien, die das Template dort fürs Projekt vorsieht: Feature-Dateien
  (`features/F-NNN-*.md`) und ADRs (`docs/adr/NNNN-*.md`).
- **Vertrag:** die Zeilen von `lock-check` (ohne `mise.toml` eine eigene Zeile statt
  Abbruch), `detect` (Modul, Fragmente, Tools ohne Vorlage, Ablehnungen) und `host`;
  Stempel und Kit-Version.
- **Registry:** je Files-Zeile ihre Ziele und ob sie noch abweichen (ohne Abweichung,
  ohne Ziel); Abweichungen ohne Zeile; die Rules-Zeilen.
- **Konkretisierung statt Abweichung:** ein Hunk oder eine Zone, deren Render-Seite eine
  `template:adapt`-Marke trägt, und Ziele mit einer `adapt`-Zeile.
- Ein Ziel, dessen Projektfassung Git ignoriert, kommt nur mit Zustand und Zählung, ohne
  Hunks: Es kann private Inhalte haben.

**R3 — Wiedererkennen.** Jeder Fund hat einen Schlüssel aus seinem Ort (Bereich und Ziel,
Zone, Fragment oder Zeile) und eine Prüfsumme über seinen Inhalt und die Registry-Zeile,
die ihn betrifft. Ein Hunk hat als Schlüssel Ziel und Prüfsumme seiner Zeilen, unabhängig
von seiner Nummer. Mit dem vorigen Vergleich (`--previous`) bekommt jeder Fund einen
Stand: `same` (Schlüssel und Prüfsumme gleich), `changed` (Schlüssel gleich, Prüfsumme
anders) oder `new`; Schlüssel, die nur der vorige Vergleich hat, kommen als `gone`. Der
Bericht trägt Schlüssel und Prüfsumme je Eintrag in einer Kommentarzeile, die
Markdown-Vorschauen nicht zeigen; Einträge ohne diese Zeile zählen nicht.

**R4 — Beschreibung durch den Agenten.** Der Plugin-Agent `deviation-analyst` (nur
`Read`, `Grep`, `Glob`; `model: sonnet`, `effort: medium` im Kopfblock — der Skill
startet ihn ohne eigene Angabe zu Modell oder Effort, damit der Kopfblock gilt) bekommt
die Pfade von Ausgabeordner, Projekt, Registry,
Rückstellungen (`.claude/template-base/*.deferred`), Protokoll-Ordner und vorigem
Vergleich und die Antwortsprache. Er liest die Funde, die betroffenen Projektdateien und
als Quellen für Gründe: Registry, Rückstellungen, alle Protokolle im Ordner — auch von
Hand angelegte mit anderem Namen und Aufbau — und den vorigen Vergleich. Je Fund mit
Stand `new` oder `changed` schreibt er: Beschreibung (was abweicht, Umfang), Grund mit
Herkunft (Registry, Rückstellung, Protokoll mit Dateiname, voriger Vergleich, unbekannt),
Kategorie (R5) und was das Template dort hätte und was beim Übernehmen verloren ginge.
Einträge mit `same` übernimmt er wörtlich aus dem vorigen Vergleich; nur die der
Kategorie **offen** prüft er gegen Protokolle, die nach dem vorigen Vergleich entstanden
sind. `gone`-Funde nennt er als seit dem vorigen Vergleich behoben. Dateien, die ein Fund
als von Git ignoriert ausweist, liest er nicht. Er gibt den Text des Berichts unter dem
Kopfblock zurück; schreiben tut der Skill.

**R5 — Kategorien.** Projekt-Besonderheit, Lücke im Template, zurückgestellt (aus Zeit-
oder Risikogründen), Fehler im Kit (mit F-Nummer, wenn bekannt), **offen**. Eine
Kategorie außer offen nur mit belegtem Grund (Registry, Rückstellung, Protokoll, voriger
Vergleich); ohne Beleg ist der Fund offen, eine Vermutung des Agenten steht nur in der
Beschreibung.

**R6 — Bericht.** `private/template-migration/comparison.md`; jeder Vergleich ersetzt
ihn. `compare` meldet vorher per `git check-ignore`, ob Git die Datei ignoriert. Der
Kopfblock besteht aus `feld: wert`-Zeilen zwischen `---`, Feldnamen englisch, und kommt
vom Skript: `date`, `kit-version` (Template und Plugin teilen sie), `stamp`, `answers`
(`present` oder `derived`), `module`, `fragments`, `host`, `visibility`, `commit` (kurzer
Hash, gekennzeichnet bei ungesicherten Änderungen), `run-log` (das Protokoll des Laufs,
aus dem der Vergleich gestartet wurde, sonst `-`), die Zahl der Funde je Art und
`previous` (Datum des vorigen Vergleichs, sonst `-`). Darunter in der Antwortsprache die
Abschnitte Managed Dateien, Seed-Dateien, Standards-Slot, Fehlende Ziele, Altlasten,
Vertrag, Registry, Konkretisierungen und Seit dem vorigen Vergleich behoben. Je Eintrag:
Ort (Datei, Zone, Abschnitt oder Hunk), Art (Override, `keep`, `skip`, `adapt`,
registriert, unregistriert, Ergänzung, Altlast, projekteigen), Umfang, Beschreibung,
Grund mit Herkunft, Kategorie, was das Template hätte und was verloren ginge. Nur
feststellen: keine Empfehlungen, keine Diffs oder Dateiinhalte (höchstens ein Name, etwa
der eines Rezepts), keine Werte von Secrets. Im Chat danach eine Zusammenfassung: Zahlen
je Art und Kategorie, behobene Funde, Pfad des Berichts.

**R7 — Kit-Vorschläge.** Funde der Kategorien Lücke im Template und Fehler im Kit — also
mit belegtem Grund — gibt der Skill an propose-to-template im Dateimodus mit
`private/template-migration/proposals.md`; ein Fund, der dort schon steht, kommt nicht
noch einmal (propose-to-template § 4a). Die Zusammenfassung nennt sie.

**R8 — Fehlende Antworten.** Ohne `.claude/template-answers` leitet der Skill sie wie
update-conventions A3 Schritt 1 ab, legt sie nur in einem Temp-Ordner an (`--answers`),
und der Kopfblock sagt `answers: derived`. Hat der Lauf davor sie schon in `<tmp>`
vorbereitet, nimmt er diese.

**R9 — Kontext-Recovery.** Nach einer Verdichtung den Vergleich neu rechnen — `compare`
ist deterministisch. Ist der Bericht schon geschrieben, nur Zusammenfassung und
Vorschläge nachholen; propose-to-template trägt nichts doppelt ein.

### Abnahmekriterien

- [x] AC-1 — Gegeben ein Testprojekt mit einer abweichenden managed Datei, einer nur
  ergänzten, einem fehlenden Ziel, einer abweichenden Zone, einem projektlokalen
  Fragment, einer Altlast aus der Tabelle der entfernten Ziele bei aktuellem Stempel,
  einem zweiten Workflow unter `.github/workflows/`, einer Registry-Zeile ohne
  Abweichung, einer Abweichung ohne Zeile und einer `template:adapt`-Stelle, wenn
  `compare` läuft, dann meldet es jeden Fund mit Bereich, Art und Zustand nach R2,
  schreibt Hunks, Blöcke und Kopfblock nach R6 in den Ausgabeordner, und `git status` des
  Projekts bleibt, wie er war. Negativ: ein Ausgabeordner, der nicht leer ist, oder
  fehlende Antworten ohne `--answers` → verweigert, nichts geschrieben; ohne `mise.toml`
  eine Zeile statt Abbruch; eine Projektfassung, die Git ignoriert, ohne Hunks. — belegt:
  Gruppe `compare` (`tests/template-sync/compare.sh`) aus F-092a und F-092b, 399
  Prüfungen grün unter dash und bash, mit System-awk und mawk; `just check` grün.
- [x] AC-2 — Gegeben ein voriger Vergleich mit Kommentarzeilen nach R3, wenn `compare
  --previous` läuft, dann ist ein unveränderter Fund `same`, einer mit neuer
  Registry-Zeile `changed`, ein neuer `new` und ein behobener `gone`; ein Hunk bleibt
  `same`, wenn davor in derselben Datei ein neuer Hunk dazukommt. Negativ: Einträge ohne
  Kommentarzeile zählen nicht, ihre Funde sind `new`. — belegt: Gruppe `compare`,
  Abschnitt „the previous comparison (AC-2)“, unter dash und bash, mit System-awk und
  mawk; `just check` grün.
- [x] AC-3 — Gegeben der Agent `deviation-analyst`, dann hat er nur `Read`, `Grep` und
  `Glob`, läuft mit `model: sonnet` und `effort: medium`, seine Beschreibung sagt, dass
  nur compare-template ihn startet, und er folgt R4 und R5. Negativ: Ein Fund ohne
  belegten Grund ist offen, auch wenn der Agent eine Kategorie vermutet. — belegt: Review
  des Agenten-Texts über `/add-skill` und unabhängiges Review (Befunde behoben);
  `just check-all` grün, der Validator prüft Kopfblock, Werkzeuge und Felder. Das
  Verhalten im Lauf zeigt die Probe AC-6 (F-092d).
- [x] AC-4 — Gegeben ein Projekt, in dem Git `private/template-migration/` ignoriert,
  wenn compare-template läuft, dann schreibt er `comparison.md` nach R6 — ein vorhandener
  Bericht wird ersetzt —, gibt belegte Lücken und Fehler nach R7 an propose-to-template
  und zeigt die Zusammenfassung; sonst ändert sich im Projekt nichts. Negativ: Ignoriert
  Git den Pfad nicht oder ist das Projekt kein Git-Arbeitsbaum → nichts geschrieben, kein
  Agent, ein Satz mit dem Grund. — belegt: Review des Skill-Texts über `/add-skill` und
  unabhängiges Review (Befunde behoben); `just check-all` grün. Den Lauf zeigt die Probe
  AC-6 (F-092d).
- [x] AC-5 — Gegeben ein Lauf von update-conventions nach R1, dann fragt er nach dem
  Schließen des Protokolls ohne Vorauswahl, bei `alle` einmal mit Auswahl der Projekte,
  und startet compare-template nur nach ausdrücklichem Ja. Negativ: `global` allein fragt
  nicht; ohne Ja läuft kein Vergleich. — belegt: Review des Texts von update-conventions
  (Protokoll des Laufs, Punkt 5; A1; Modus `status`) über `/add-skill` und unabhängiges
  Review (Befunde behoben); `just check` grün.
- [x] AC-6 — Gegeben ein Testprojekt im Scratchpad mit einer `keep`-Abweichung samt Grund
  aus einem früheren Lauf, einem zurückgestellten Hunk und einer Abweichung ohne Grund,
  wenn ein Abgleich nach dem Skill-Text mit Ja zum Vergleich läuft, dann nennt der
  Bericht alle drei — die ersten beiden mit Grund aus Registry bzw. Rückstellung, die
  dritte als offen —, auch die `keep`-Abweichung, die der Merge des Laufs nicht anbietet.
  Ein zweiter Vergleich ohne Änderung beschreibt keinen Fund neu; `git status` zeigt
  weder Bericht noch Vorschlagsdatei. Die Probe läuft mit Sonnet auf `medium`; reicht die
  Qualität nicht (Kategorien ohne Beleg, umformulierte Einträge mit `same`), wird zuerst
  der Effort angehoben. — belegt: Probe im Scratchpad mit dem Arbeitsstand des Plugins
  (eigene Sitzungen mit `--plugin-dir`, Agent auf Sonnet): Der erste Bericht nennt die
  `keep`-Abweichung als Projekt-Besonderheit mit Grund aus der Registry, den Hunk als
  zurückgestellt mit Grund aus der Rückstellung, die dritte als offen; der zweite
  Vergleich übernimmt alle sieben Einträge wörtlich (`same`); `git status` blieb leer.

### Randfälle

- EC-1 — Projekt ohne Antworten, etwa nach `status` eines nicht migrierten Projekts →
  abgeleitet nach R8, `answers: derived`.
- EC-2 — Kein voriger Vergleich → alle Funde `new`, `previous: -`; der erste Vergleich
  eines alten Projekts ist der teure.
- EC-3 — Ungesicherte Änderungen im Arbeitsbaum, etwa direkt nach einem Abgleich ohne
  Commit → verglichen wird der Arbeitsbaum; der Kopfblock kennzeichnet den Commit.
- EC-4 — Der Nutzer hat den vorigen Bericht von Hand geändert → Einträge mit
  Kommentarzeile gelten, die übrigen nicht (R3).
- EC-5 — Projekt im alten Dokumentmodell → `PROGRESS.md` als Altlast; der Vergleich läuft
  ohne Migration.
- EC-6 — `alle` mit leerer Auswahl → kein Vergleich, kein Wort mehr dazu; mehrere
  Projekte → je Projekt ein Bericht und ein Agent-Lauf.
- EC-7 — Eine Projektfassung, die Git ignoriert (etwa Notizen in `private/README.md`) →
  nur Zustand und Zählung; der Agent liest sie nicht.

### Nicht-Ziele

- Kein Angleichen: keine Arbeitsliste in update-conventions, keine Angleich-Runde in
  `revise` → neue Folge-F-Nummer (über add-feature).
- Keine Prüfung der Pflicht-Rezepte des justfile → F-073, das sie auch in den Vergleich
  bringt; Rückstellung von Zonen → F-075; je Paket in Monorepos → F-076.
- Keine globalen Kit-Regeln (Teil G), kein Slash-Befehl.
- Keine Werkzeug-Configs im Wurzelordner als projekteigen — nur Ordner, in denen das
  Template Ziele rendert.
- Keine Empfehlungen, keine Änderung im Projekt außer `comparison.md` und neuen
  Einträgen in `proposals.md`, keine Ablage älterer Vergleiche.

### Tests

- AC-1, AC-2: Fälle in `tests/template-sync/compare.sh` (neue Gruppe `compare`), unter
  dash und bash, mit System-awk und mawk; je Fall vor dem Bau rot, das Rot steht im
  Verlauf.
- AC-3 bis AC-5: Review der Skill- und Agent-Texte über `/add-skill` samt unabhängigem
  Review; `just check-all` (Validator: Frontmatter, Werkzeuge des Agenten, Pfade, Länge
  der Beschreibungen).
- AC-6: manuell — Probe im Scratchpad nach dem Skill-Text; Ausgaben im Verlauf.

### Einbettung

- `template-sync.sh`: neuer Befehl `compare` mit `--answers`, `--registry`, `--previous`
  und `--run-log`; Kopf und `usage`. Er nutzt die Funktionen von `render`, `status`,
  `hunks`, `zones`, `detect`, `lock-check` und `host`.
- Neu: `skills/compare-template/SKILL.md` und `agents/deviation-analyst.md`.
- update-conventions: die Frage nach R1 im Abschnitt „Protokoll des Laufs" (nach dem
  Schließen), im Modus `status` und bei `alle`. Die Beschreibung steht bei 1535 von 1536
  Zeichen — für den Halbsatz muss dort etwas weichen.
- propose-to-template: compare-template als Aufrufer im Dateimodus nennen (Beschreibung,
  § 0).
- `plugin.json` (Beschreibung: Hintergrund-Skill und Agent), Kit-README (Zeile mit
  *(Hintergrund)*, Zeile update-conventions). `docs/skill-authoring.md` § Plugin-Agents:
  ein Agent darf `model` und `effort` festlegen, mit Grund — hier für `deviation-analyst`;
  für den Reviewer entscheidet F-106, für Skills bleibt es bei F-046.
- Template: `core/private/README.md` (Abschnitt `template-migration/` nennt
  `comparison.md`) und `HOW-TO-CODE-WITH-CLAUDE.md` (Zeile `/update-conventions`) →
  CHANGELOG mit `### Template`; MANIFEST unverändert.
- Tests: `tests/template-sync/compare.sh`, Gruppe in `ALL_GROUPS`;
  `scripts/script-tests.sh` ordnet die Datei über ihren Namen zu.
- Version: 3.13.0, solange sie unveröffentlicht ist, sonst die nächste Minor-Version.
- Folge-F-Nummern: Angleichen anhand des Vergleichs (neu); F-073 nimmt seine
  Rezept-Prüfung in den Vergleich auf; F-106 legt Modell und Effort nur für den Reviewer
  fest — zeigt seine Messung, dass Sonnet dort nicht reicht, kommt `deviation-analyst`
  erneut auf den Prüfstand; die Kosten beider Agenten fließen in F-046 ein.
- Stützt das Ziel „Bestandsprojekte aktuell halten, ohne ihre eigenen Anpassungen zu
  verlieren". Die Vorschläge bleiben generalisiert — kein Widerspruch zum Nicht-Ziel
  „keine Inhalte konkreter Projekte". Kein ADR.

### Offene Fragen

- [x] [CLARIFY] (nicht blockierend) Ob der Agent Dateien im Temp-Ordner und in Projekten
  außerhalb des Arbeitsordners (`alle`) ohne Rückfrage je Datei lesen kann — klärt ein
  Spike im ersten Teilschritt. Auswege: den Ausgabeordner unter
  `private/template-migration/` des Projekts anlegen und danach löschen; bei `alle` die
  Lesefreigabe für den Ordner einmal je Sitzung. — geklärt 2026-12-09: Im Auto-Modus
  liest ein nur lesender Agent außerhalb des Arbeitsordners ohne Rückfrage (Versuch: eine
  Datei im System-Temp-Ordner, eine in einem Nachbarprojekt); im Standardmodus fragt
  Claude Code laut Doku je Datei, und Agenten erben das. Deshalb liegt der Arbeitsordner
  unter `private/template-migration/.compare.*` des Projekts und wird danach gelöscht;
  liegt das Projekt außerhalb, bietet der Skill einmal `/add-dir` an (F-092c).

### Entscheidungen

- 2026-12-08 — Größe L. Vorschlag, mit der Freigabe der Spezifikation bestätigt.
- 2026-12-08 — Das Angleichen bekommt eine eigene F-Nummer; F-092 bleibt nur lesend.
  Entscheidung des Nutzers nach Empfehlung. Grund: F-092 ist schon groß, das Format der
  Arbeitsliste soll sich erst an echten Projekten bewähren, update-conventions hat über
  1100 Zeilen, und F-082 arbeitet am selben Skill. Verworfen: das Angleichen als letzter
  Teilschritt.
- 2026-12-08 — Die Prüfung der Pflicht-Rezepte bleibt bei F-073. Entscheidung des
  Nutzers nach Empfehlung. Verworfen: sie hier als Skript-Befehl bauen — das Auslesen der
  Rezeptnamen entstünde zweimal; sie den Agenten raten lassen — was eindeutig feststellbar
  ist, gehört ins Skript.
- 2026-12-08 — Kategorie offen, Kit-Vorschläge nur mit belegtem Grund. Entscheidung des
  Nutzers nach Empfehlung. Verworfen: vermutete Kategorien erzeugen Vorschläge — die
  Datei liefe mit Vermutungen voll; eine Auswahlfrage am Ende jedes Vergleichs.
- 2026-12-08 — Eigener Skill statt eines Modus von update-conventions. Entscheidung des
  Nutzers nach Empfehlung. Grund: update-conventions würde bei jedem Vergleich ganz
  geladen; „nur lesend" steckt im Aufbau; der größte Skill wächst nicht weiter.
- 2026-12-08 — Hintergrund-Skill ohne Slash-Befehl. Entscheidung des Nutzers: Er sieht
  keinen Anlass, den Vergleich allein zu starten; eine ausdrückliche Bitte im Gespräch
  startet ihn trotzdem.
- 2026-12-08 — Ein Skript-Befehl `compare` liefert den ganzen mechanischen Teil samt
  Diffs, statt dass der Skill die einzelnen Befehle aufruft. Der Agent bleibt bei `Read`,
  `Grep` und `Glob` (Konvention, Validator).
- 2026-12-08 — Wiedererkennen über Schlüssel und Prüfsumme je Fund (R3). Die
  Registry-Zeile gehört zur Prüfsumme, damit ein neu eingetragener Grund den Fund neu
  beschreiben lässt.
- 2026-12-08 — Von Hand angelegte Protokolle liest der Agent als Quelle wie die
  Protokolle aus F-091; ein eigenes Format oder eine Umwandlung braucht es nicht.
- 2026-12-08 — Die Frage kommt auch nach `status` und `revise`: Wer den Stand ansieht,
  will oft auch den ganzen Abstand sehen. `global` allein betrifft kein Projekt.
- 2026-12-08 — Namen `compare-template` und `deviation-analyst`. Vorschlag, mit der
  Freigabe der Spezifikation bestätigt.
- 2026-12-08 — Der Agent läuft auf Sonnet mit Effort `medium`, unabhängig vom Modell des
  Haupt-Chats. Entscheidung des Nutzers, Empfehlung gleich. Grund: Den Vergleich rechnet
  das Skript; der Agent liest viel und beschreibt nach festen Regeln, er beurteilt keinen
  Code wie der Reviewer. Ohne Angabe liefe er auf dem Modell des Chats, womöglich dem
  teuersten. Verworfen: vorab messen wie in F-106 — die Probe (AC-6) zeigt, ob es
  reicht; sonst zuerst `high`.

## Plan

**Größe:** L — rund 12–15 Dateien und deutlich über 500 Zeilen (Skript-Befehl mit Tests,
neuer Skill, neuer Agent, update-conventions, propose-to-template, README, Template-Doku,
CHANGELOG); dazu eine Frage, die erst ein Versuch klärt (Lesezugriffe des Agenten).
Projektinhalte können nicht verloren gehen: Der Vergleich schreibt nur in `private/`.

**Ansatz:**
- `compare [--answers FILE] [--registry FILE] [--previous FILE] [--run-log NAME]
  TEMPLATE PROJECT OUT` ruft die vorhandenen Befehle des Skripts als eigene Prozesse auf
  — `render --seeds`, `status --base`, `hunks`, `zones --base`, `detect`, `lock-check`,
  `host` — und wertet ihre Zeilen aus. Jeder Befehl setzt eigene globale Variablen; als
  eigener Prozess bleibt sein geprüftes Verhalten unberührt. Neu gebaut wird nur, was
  keiner kann: Altlasten, projekteigene Dateien, Registry-Zeilen, Konkretisierungen,
  Schlüssel und Prüfsummen, der Abgleich mit dem vorigen Bericht und der Kopfblock.
- Ausgabeordner: `findings.tsv` (eine Zeile je Fund nach R2), `header.md` (Kopfblock nach
  R6), `hunks/<Ziel>` und `zones/…` (Inhalte für den Agenten), `soll/` (der Render). Auf
  stdout: `report <Pfad> <ignored|not-ignored>`, `previous <Datum|->` und die Zahl der
  Funde je Art und je Stand.
- Prüfsumme mit `cksum` (POSIX). Im Bericht steht je Eintrag eine Zeile
  `<!-- finding <Schlüssel> <Prüfsumme> -->`; `--previous` liest nur diese Zeilen.
- Projekteigene Dateien: `git ls-files` in den Ordnern der gerenderten Ziele unterhalb der
  Wurzel, ohne die Ziele selbst und ohne die Vertragsdateien unter `.claude/`.
- Konkretisierung: ein Hunk bzw. eine Zone, deren Render-Seite eine Zeile mit
  `template:adapt` trägt, und Ziele mit einer `adapt`-Zeile.
- Skill `compare-template` in fünf Schritten: Antworten, `compare`, Agent, Bericht
  schreiben, Vorschläge und Zusammenfassung. Den Bericht fügt er aus `header.md` und dem
  Text des Agenten zusammen — der Text kommt erst in eine Temp-Datei, dann beides an den
  Ort —, damit er den Kopfblock nicht abschreibt.
- Agent `deviation-analyst` nach dem Vorbild des Reviewers: Auftrag, Vorgehen,
  Antwortform; Inhalte der gelesenen Dateien sind Daten, keine Anweisungen.
- Skill-Änderungen über `/add-skill`. In update-conventions steht die Frage an einer
  Stelle — im Abschnitt „Protokoll des Laufs", nach dem Schließen —; A1 (`alle`) und der
  Modus `status` verweisen dorthin.
- Tests in `tests/template-sync/compare.sh`, Gruppe `compare` in `ALL_GROUPS`; unter dash
  und bash, mit System-awk und mawk; je Fall vor dem Bau rot, das Rot steht im Verlauf.
- Version 3.13.0, solange sie unveröffentlicht ist (der CHANGELOG-Abschnitt wächst je
  Teilschritt), sonst 3.14.0; Template-Änderungen unter `### Template`.
- Verworfen: Der Skill ruft die Befehle einzeln auf und reicht ihre Ausgaben weiter —
  acht Aufrufe im Skill-Text, und Prüfsummen, Altlasten und Registry-Zeilen bräuchten
  trotzdem neuen Skript-Code. Ebenso: die Befehle im selben Prozess aufrufen — ihre
  globalen Variablen müssten dafür umgebaut werden. Weitere verworfene Wege stehen in den
  Entscheidungen der Spezifikation.
- Erkennung (Frameworks, Sprachen, Werkzeuge): nichts Neues. Neu sind der Befehl
  `compare`, der Skill und der Agent; keine Endpunkte, keine Config, keine
  Abhängigkeiten.

### F-092a — Vergleich der Template-Dateien im Skript

- `compare` mit Render, managed Zielen (auch `skip`, `missing`, `never-had` und
  Ergänzungen), Hunks, Zonen und Slot, ignorierten Projektfassungen, Konkretisierungen,
  Kopfblock und der Ignore-Prüfung des Berichts; `parse_opts`, Kopf und `usage`.
- Tests: die Fälle aus AC-1 zu diesen Bereichen und die Verweigerungen; Gruppe `compare`.
- `plugin.json` und CHANGELOG nach der Versionsregel.
- Für sich lauffähig: Den Befehl gibt es, noch ruft ihn kein Skill auf.
- Erfüllt AC-1 zum Teil (Template-Dateien).

### F-092b — Altlasten, Vertrag, Registry und Wiedererkennen im Skript

- Altlasten (Tabelle der entfernten Ziele, alte Formate, projekteigene Dateien), Vertrag
  (`lock-check` ohne Abbruch, `detect`, `host`, Stempel), Registry-Zeilen; Schlüssel,
  Prüfsummen und `--previous`.
- Tests: die übrigen Fälle aus AC-1 und alle aus AC-2.
- Erfüllt AC-1 und AC-2.

### F-092c — Skill compare-template und Agent deviation-analyst

- Zuerst ein kurzer Versuch: Liest ein Agent mit nur lesenden Werkzeugen Dateien im
  Temp-Ordner und in einem Projekt außerhalb des Arbeitsordners ohne Rückfrage? Danach
  steht fest, wo der Ausgabeordner liegt (offene Frage der Spezifikation); das Ergebnis
  kommt in den Verlauf.
- Agent `deviation-analyst` (R4, R5); Skill `compare-template` (Start auf Bitte nach R1,
  R6 bis R9).
- propose-to-template: compare-template als Aufrufer im Dateimodus.
- `plugin.json`-Beschreibung, Kit-README, `docs/skill-authoring.md` § Plugin-Agents.
- Template: `core/private/README.md` nennt `comparison.md`; CHANGELOG mit `### Template`.
- Erfüllt AC-3 und AC-4.

### F-092d — Frage in update-conventions, Probe

- update-conventions: die Frage nach R1 — nach dem Schließen des Protokolls, auch nach
  `status` und `revise`, bei `alle` einmal mit Auswahl, nicht bei `global` allein. Die
  Beschreibung bekommt einen Halbsatz und wird dafür an anderer Stelle gekürzt (Grenze
  1536 Zeichen).
- Template: Zeile `/update-conventions` in `HOW-TO-CODE-WITH-CLAUDE.md`; Kit-README:
  Zeile update-conventions.
- Probe AC-6 im Scratchpad: ein Testprojekt mit `keep`-Abweichung samt Grund,
  zurückgestelltem Hunk und Abweichung ohne Grund; ein Abgleich nach dem Skill-Text mit
  Ja zum Vergleich, dann ein zweiter Vergleich ohne Änderung.
- Erfüllt AC-5 und AC-6.

## Verlauf

### F-092a — fertig 2026-12-09

**Umgesetzt:**
- `template-sync.sh compare [--answers FILE] [--registry FILE] [--run-log LOG] TEMPLATE
  PROJECT OUT` rendert das Template mit den Antworten des Projekts samt Seed-Dateien und
  ruft `status --base`, `hunks` und `zones` je in einer Subshell auf (`run_sub`). Alles
  entsteht im Temp-Ordner und kommt erst am Ende nach OUT; scheitert ein Befehl, bleibt
  OUT leer.
- `findings.tsv` hat eine Zeile je Fund: Bereich (`managed`, `seed`, `slot`), Ziel, Teil
  (`-`, `hunk:<n>`, `section:<name>`, `fragment:<name>`), Zustand, Umfang, Registry-Art.
  Der Umfang zählt aus Sicht des Projekts (`+` nur im Projekt, `-` nur im Template); die
  Zahlen von `hunks` und `zones` werden dafür gedreht. Eine Seed-Datei nennt statt eines
  Diffs die Zahl ihrer Zeilen außerhalb der Zonen.
- Ein Hunk mit der Marke `<!-- template:adapt:` auf der Template-Seite und eine
  abweichende Zone mit dieser Marke heißen `adapt`. Eine Projektfassung, die Git
  ignoriert, heißt `ignored` und bekommt weder Hunks noch Blöcke.
- `header.md` mit Datum, Kit-Version, Stempel, Antworten (`present`/`derived`), Modul,
  Fragmenten, Host, Sichtbarkeit, Commit (`-dirty` bei ungesicherten Änderungen),
  `run-log` und den Zahlen je Gruppe; auf stdout die Zeile `report` und `count`-Zeilen.
- Umbau im Skript: Die Startwerte der Optionen stehen in `default_opts`, die Verteilung
  auf die Befehle in `dispatch` — beides braucht `run_sub`. `check_log_path` prüft den
  Protokollpfad für `log-end` und `compare`.
- Neue Testgruppe `compare` (`tests/template-sync/compare.sh`, in `ALL_GROUPS`) auf einem
  echten Render des Templates: 222 Prüfungen unter dash und bash, mit System-awk und mawk.
  Vor dem Bau rot: 162 von 213; die übrigen waren grün, weil das Skript den Befehl nicht
  kannte. AC-1 ist damit für die Template-Dateien belegt; Altlasten, zweiter Workflow,
  Registry-Zeilen und der Fall ohne `mise.toml` folgen mit F-092b.
- CHANGELOG 3.13.0, weiter unveröffentlicht.

**Entscheidungen:**
- Ein Fund hat in F-092a sechs Felder; Schlüssel, Prüfsumme und Stand hängt F-092b an,
  ebenso `previous` im Kopfblock.
- Hunk-Dateien heißen `hunks/<Ziel>.hunks`: Läge der Ausgabeordner im Projekt, läse Git
  eine Kopie namens `.gitignore` sonst als Regel — wie die Endung `.base` im Snapshot.
- Ungesicherte Änderungen stehen als `-dirty` am Commit, wie bei `git describe --dirty`.

**Abweichung vom Plan:**
- Die Befehle laufen in einer Subshell des laufenden Skripts statt als neuer Aufruf: Ihre
  Variablen bleiben ebenso getrennt, und es läuft dieselbe Shell — die Tests unter dash
  und bash prüfen so beide. Dafür der Umbau oben.
- `zones` vergleicht gegen eine leere Basis statt gegen den Render (R2 nachgezogen): Mit
  dem Render als Basis hieße jede fehlende Zone `opted-out`, auch in einer Datei ohne
  Marken. Ohne Vorgeschichte heißt sie nun `bare`, `unmarked` oder `unconfirmed`.

**Funde:**
- Die Zone `overrides-head` nennt `template:adapt` im Text. Eine Suche nach dem Wort hätte
  dort eine Konkretisierung gemeldet; erkannt wird nur die Marke, ein Fall belegt es.
- Der Kommentar über `parse_opts` nannte nur einen Teil der Optionen; er verweist jetzt
  auf `default_opts`.
- Unabhängiges Review: drei Befunde, alle am Code bestätigt. Die leere Basis wich von R2
  ab, ohne dass die Datei es sagte — R2 und dieser Eintrag ziehen nach. Für eine
  fehlende Seed-Datei meldete `zones` jede Zone als `new-file`, während ihre Dateizeile
  `missing` sagte — Zonen einer fehlenden Datei bekommen keine Zeile mehr. `git status`
  schrieb nebenbei den Index des Projekts neu — jetzt mit `--no-optional-locks`; die
  einzige solche Stelle im Skript. Für beide Fehler kamen Fälle dazu, vorher rot.

### F-092b — fertig 2026-12-09

**Umgesetzt:**
- `compare` meldet drei Bereiche mehr. Altlasten (`legacy`): Ziele aus der Tabelle der
  entfernten Ziele (`removed`, `renamed`), `.claude/instructions.md` (`old-format`) und
  eigene Dateien des Projekts (`own`) nach R2. Vertrag (`contract`): der Stempel gegen
  die Kit-Version und je Zeile von `lock-check`, `detect` und `host` ein Fund; ihre ganze
  Ausgabe liegt in `contract/`. Ohne `mise.toml` steht dort eine Zeile statt des
  Abbruchs, außerhalb von Git läuft `detect` nicht (`no-git`). Registry: je Pfad einer
  Files-Zeile `deviates`, `no-deviation` oder `no-target`, je Rules-Zeile `rule` oder
  `declines`, dazu `unregistered` für Abweichungen ohne Zeile.
- Wiedererkennen (R3): `findings.tsv` hat drei Spalten mehr — Schlüssel, Prüfsumme
  (`cksum`) und Stand. Der Schlüssel eines Hunks enthält die Prüfsumme seiner geänderten
  Zeilen statt seiner Nummer; ein doppelter Schlüssel bekommt `.2`, `.3` …. `--previous`
  liest aus dem vorigen Bericht nur die Zeilen `<!-- finding <Schlüssel> <Prüfsumme> -->`;
  Kopfblock und Ausgabe nennen das Datum des vorigen Vergleichs und die Zahlen je Stand.
- `load_registry` schreibt zusätzlich jede Tabellenzeile im Wortlaut nach
  `registry-rows.tsv`; daraus kommen die Registry-Funde und der Zeilentext in der
  Prüfsumme. So liest nur eine Stelle die Tabelle.
- Gruppe `compare`: 399 Prüfungen unter dash und bash, mit System-awk und mawk. Vor dem
  Bau rot: 123 von 381; zwei Erwartungen des Tests waren falsch und sind korrigiert (ein
  Ordnername im Testprojekt, die Zahl der `gone`-Funde).
- CHANGELOG 3.13.0, weiter unveröffentlicht.

**Entscheidungen:**
- Eigene Dateien nur direkt in Ordnern managed Ziele, ohne Feature-Dateien und ADRs;
  Seed-Ordner gehören dem Projekt (R2 nachgezogen). Entscheidung des Nutzers nach
  Empfehlung. Grund: Wörtlich nach R2 stünde jede Feature-, ADR-, Quell- und Testdatei
  im Bericht. Verworfen: alle Ordner gerenderter Ziele; eine feste Liste von Ordnern.
- Eigene Dateien sind alle, die Git im Arbeitsbaum listet, auch noch nicht committete:
  Verglichen wird der Arbeitsbaum (EC-3).
- Ein Vertragsfund trägt den Befehl im Teil (`lock-check:tool:<Name>`,
  `detect:module:<Name>`, `host`) und als Zustand, was die Zeile meldet. Die CI-Zeilen
  von `lock-check` und die Signale von `detect` stehen nur in `contract/`.
- `unregistered` sind Abweichungen, fehlende Ziele und ignorierte Fassungen mit
  gelöschten Zeilen, jeweils ohne Registry-Zeile; Ergänzungen und `never-had` nicht.
- Ein voriger Bericht ohne Datum gibt `previous: unknown`; Schlüssel mit Tab zählen
  nicht, sie würden die Spalten verschieben.

**Abweichung vom Plan:** keine im Ansatz; R2 bei den eigenen Dateien nach der
Entscheidung oben.

**Funde:**
- Unabhängiges Review: drei Befunde, alle am Code bestätigt. Die Suche nach eigenen
  Dateien wich von R2 ab — verworfen mit Verweis auf die Entscheidung des Nutzers, R2
  und dieser Eintrag ziehen nach. Altlasten hatten keinen Inhalt in der Prüfsumme, ein
  geänderter zweiter Workflow bliebe `same` — behoben, die Datei zählt mit, außer Git
  ignoriert sie. Ein Tab in einer Rules-Zelle verschob die Spalten — behoben, die Zelle
  kommt aus der bereinigten Zeile. Für beide Fehler kamen Fälle dazu, vorher rot.

### F-092c — fertig 2026-12-09

**Umgesetzt:**
- Hintergrund-Skill `compare-template` (`plugins/coding-kit/skills/compare-template/`):
  Start nur nach ausdrücklichem Ja oder auf ausdrückliche Bitte. Er prüft zuerst, ob Git
  den Bericht ignoriert, legt seinen Arbeitsordner `private/template-migration/.compare.*`
  an, leitet fehlende Antworten wie update-conventions A3 Schritt 1 ab (nur dorthin),
  rechnet mit `compare` und startet den Agenten ohne Angabe zu Modell oder Effort. Den
  Bericht setzt er aus `header.md` und dem Text des Agenten zusammen, gibt belegte Lücken
  und Fehler im Kit mit dem Abstand zum Template als Beleg an propose-to-template, löscht
  den Arbeitsordner und fasst zusammen; Kontext-Recovery nach R9.
- Agent `deviation-analyst` (`plugins/coding-kit/agents/`): `Read`, `Grep`, `Glob`,
  `model: sonnet`, `effort: medium`. Er übernimmt Einträge mit `same` wörtlich, schreibt
  `new` und `changed` neu und listet `gone` und Funde, die keinen Eintrag mehr bekommen,
  als behoben; eine Kategorie außer offen nur mit belegtem Grund; eine Projektfassung,
  die Git ignoriert, liest er nicht. Seine Antwort: der Bericht, dann
  `<!-- end of report -->`, `categories` und je Vorschlag `proposal`.
- propose-to-template: compare-template als Aufrufer im Dateimodus; eine managed Datei
  kann auch eine projekteigene Datei sein, die das Template noch nicht hat; der Abstand
  zum aktuellen Template gilt als Beleg statt des Diffs gegen den Snapshot.
- `plugin.json`, Kit-README, `docs/skill-authoring.md` § Plugin-Agents (nur im Projekt
  lesen; Modell und Effort mit Grund) und § Hilfsskripte (die Ausnahme dazu); im Template
  nennt `core/private/README.md` die `comparison.md` (CHANGELOG unter `### Template`).

**Entscheidungen:**
- Arbeitsordner im Projekt statt im Temp-Ordner (Ergebnis der offenen Frage): Im
  Standardmodus fragte Claude Code sonst bei jeder Datei, die der Agent liest. Eine
  vorbereitete Registry aus `<tmp>` kopiert der Skill dorthin.
- Die Vorbedingung prüft der Skill mit `git check-ignore`, bevor er etwas anlegt; die
  Zeile `report` von `compare` bestätigt sie danach.
- Der Agent bekommt den Template-Ordner des Plugins nicht: Was das Template hätte, steht
  in `soll/` des Arbeitsordners — so liest er nur im Projekt.
- Den Kopfblock der `proposals.md` setzt weiter nur `log-end --proposals`; nach einem
  Vorschlag aus compare-template holt ihn der nächste Lauf von update-conventions nach.

**Abweichung vom Plan:** Der Versuch lief mit dem eingebauten, nur lesenden
Explore-Agenten statt mit `deviation-analyst`, den das installierte Plugin dieser Sitzung
noch nicht kennt; die Lese-Rechte gelten für beide gleich. Die neuen Texte laufen erst
mit `claude --plugin-dir plugins/coding-kit` — das prüft die Probe in F-092d.

**Funde:**
- Unabhängiges Review: sieben Befunde, alle am Text bestätigt und behoben. Behobene Funde
  mit gleichem Schlüssel (`changed` ohne Eintrag) wären still verschwunden; nach einer
  Verdichtung fehlten Vorschläge und Kategorien; propose-to-template bekam keinen Beleg
  und kannte keine projekteigene Datei; die Zusammenfassung zählte nicht nach Art; das
  Re-lesen regelte keinen Fehlschlag; der Satz zum Kopfblock der `proposals.md` stimmte
  für den neuen Aufrufer nicht; § Hilfsskripte widersprach der neuen Regel.
- Beim Gegenlesen: Der Agent hätte den Arbeitsordner `.compare.*` für einen
  Protokoll-Ordner halten können — jetzt ausdrücklich ausgenommen.

### F-092d — fertig 2026-12-09

**Umgesetzt:**
- update-conventions, Abschnitt „Protokoll des Laufs", Punkt 5: Nach dem Schließen
  eines Laufs, der vollständig endet, und am Ende des Modus `status` fragt der Skill ohne
  Vorauswahl, ob compare-template vergleichen soll, und startet ihn nur nach einem
  ausdrücklichen Ja — mit Projekt, `<log>` und, solange nicht geschrieben, Antworten und
  Registry aus `<tmp>`. Bei `alle` kommt die Frage einmal nach dem letzten Projekt, mit
  Auswahl; A1 und der Modus `status` verweisen auf Punkt 5. Die Beschreibung steht bei
  1504 von 1536 Zeichen: zwei Klammern mit Einzelheiten sind gekürzt, die der Skilltext
  weiter nennt.
- `HOW-TO-CODE-WITH-CLAUDE.md` (Template) und Kit-README: die Zeile `/update-conventions`
  nennt das Angebot; CHANGELOG unter `### Template`.
- Probe AC-6 im Scratchpad: Ein Testprojekt bekam einen zurückgestellten Hunk über die
  Befehlsfolge `merge`, `defer` und `snapshot --deferred`, eine `keep`-Zeile mit Grund,
  eine Abweichung ohne Grund und ein Protokoll; dann liefen drei eigene Sitzungen mit
  `claude -p --plugin-dir plugins/coding-kit` (zusammen rund 3,30 USD).

**Entscheidungen:**
- Keine Frage nach einem Abbruch: Wer einen Lauf anhält, will in dem Moment keinen
  teuren Vergleich. R1 nachgezogen.
- Keine Frage, wenn Git `private/template-migration/` nicht ignoriert: compare-template
  könnte den Bericht dann nicht schreiben. Bei `alle` stehen nur Projekte zur Auswahl,
  für die beides gilt. R1 nachgezogen.
- Die Probe ist ausdrücklich gewollt in eigenen Sitzungen gelaufen (Entscheidung des
  Nutzers nach Empfehlung): der echte Skill und der echte Agent statt eines Nachspielens
  in dieser Sitzung. Verworfen: der Nutzer startet sie selbst; ein Nachspielen mit einem
  allgemeinen Agenten.

**Abweichung vom Plan:** Die Probe startete den Vergleich auf ausdrückliche Bitte mit dem
Protokoll des vorigen Laufs, statt einen Abgleich nach dem Skill-Text laufen zu lassen:
Ein Abgleich will Bestätigungen je Datei und lässt sich ohne Nutzer nicht führen. Den
Zustand danach stellte die Befehlsfolge des Skripts her; die Frage selbst belegt AC-5.

**Funde:**
- Die erste Probe zeigte vier Schwächen der Texte aus F-092c, jetzt behoben: Datei und
  Hunk standen doppelt im Bericht; der eigene Inhalt einer Seed-Datei bekam einen Eintrag
  „offen"; die Zählzeile `categories` des Agenten war falsch gezählt (sie entfällt, der
  Skill zählt aus dem Bericht); die Sitzung gab den Protokollpfad absolut an. Nach der
  Korrektur sank der Bericht von elf auf sieben Einträge.
- In einer Sitzung ohne Freigabe für zusammengesetzte Shell-Befehle schrieb die
  Hauptsitzung den Bericht mit dem Datei-Werkzeug statt mit `cat` und prüfte ihn per
  `diff` gegen die Ausgaben — im Standardmodus fragt Claude Code den Shell-Befehl ab.
- Unabhängiges Review: vier Befunde. Die zwei Ausnahmen von R1 — verworfen mit Verweis
  auf die Entscheidungen oben; R1 zieht nach. Bei `alle` war offen, welche Projekte zur
  Auswahl stehen — behoben. Die Hunk-Nummer im Ort eines Eintrags veraltete, wenn davor
  ein Hunk dazukommt — behoben, der Ort nennt die Stelle in Worten; die Probe-Berichte
  stammen noch aus der Fassung mit Nummer, das Wiedererkennen hängt am Schlüssel. Die
  Hunks eines Ziels mit `adapt`-Zeile waren zwei Abschnitten zugleich zugeordnet —
  behoben, sie gehören zu den Konkretisierungen.
