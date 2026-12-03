---
id: F-068
title: Dokumentmodell-Migration verlustfrei und nachweisbar machen
type: fix
status: DONE
size: L
created: 2026-11-22
done: 2026-12-03
depends-on:
superseded-by:
---

# F-068 — Dokumentmodell-Migration verlustfrei und nachweisbar machen

## Erfassung

**Problem:** `template-sync.sh migrate` (A4 in update-conventions) verliert bei
Alt-Projekten Inhalt oder ordnet ihn falsch zu. A4 verspricht dagegen „alles wird
überführt, wortgetreu“ und löscht danach die Altdateien. In fünf Migrationen von
Bestandsprojekten trat das jedes Mal auf. In einem Projekt fehlten nach `migrate` 394
Zeilen, in einem anderen ging der Absatz zum Release-Stand verloren.

**Ziel:**
- **Ist** (in den Migrationen belegt, am Code bestätigt):
  - Der Vorspann vor der ersten `##`-Überschrift jeder Quelldatei wird weder übernommen
    noch gemeldet. A4 Schritt 6 löscht ihn mit.
  - Teilschritt-Nummern mit Ziffer oder als Kombination (`F-012b1`, `F-012c3`,
    `F-012b/c`, „F-012c1 + F-012c2“) und Nummern, die nicht am Anfang der Überschrift
    stehen, werden keiner Nummer zugeordnet. Ihre Abschnitte landen als `unassigned`.
  - Eine tiefere Überschrift mit fremder Nummer innerhalb eines Abschnitts wird als
    eigener Eintrag abgetrennt. Die Unterabschnitte danach landen als `unassigned`.
  - Bei einem mehrzeiligen Status-Absatz fällt nur die erste Zeile weg, der Rest bleibt
    als Satzrest stehen. Der Infotext nach dem Status-Token geht verloren.
  - Status-Wörter außerhalb der englischen Tokens werden nicht erkannt (ERLEDIGT,
    GESCHLOSSEN, GESTRICHEN, VERWORFEN, AUFGEGANGEN, won't-fix), ebenso wenig
    vorangestellte Status-Klammern. Sie landen in Titel, H1 und Dateiname, und der Status
    wird falsch, etwa DONE statt DROPPED.
  - Index-Zeilen von Teilschritten gehen verloren. Titel entstehen aus der ganzen
    Index-Zeile, in einem Projekt waren 130 von 167 länger als 70 Zeichen. Wird ein Titel
    gekürzt, ist der Rest weg, und der Dateiname kommt aus dem langen Titel.
  - Jede Tabelle mit F-Nummern in der ersten Spalte gilt als Done-Tabelle. Done-Zeilen
    ohne F-Nummer verschwinden still.
  - Datumsquellen fehlen: `**Abgeschlossen:**`-Zeilen werden nicht gelesen, und das
    Datum einer Done-Zeile entfällt, wenn die Nummer einen Archivabschnitt hat. `created`
    stammt dann aus Git, nach einem Squash ist das der Squash-Tag.
  - Im Verlauf stehen Einträge vom selben Tag rückwärts oder durcheinander. Done-Zeilen
    ohne Archivabschnitt landen hinter dem Abschluss und haben ein anderes
    Überschriftenformat.
  - Der grep in A4 Schritt 7 trifft auch das Status-Token `IN-PROGRESS`.
- **Soll:** Jede Inhaltszeile der Altdateien landet wortgetreu in einer Feature-Datei
  oder wird gemeldet. Gelöscht wird erst, wenn keine Zeile mehr offen ist.
- **Reproduzieren:** synthetische `PROGRESS.md` und `PROGRESS-ARCHIVE.md` mit je einem
  der Fälle oben, dann `migrate`.

**Lösungsskizze:**
- *Nachweis:* Ein eigener Befehl `migrate-check` meldet jede Inhaltszeile, die im
  Ergebnis nicht wieder auftaucht (`lost`); `migrate` hängt ihn an sein Listing an und
  meldet den Vorspann als `unassigned … (preamble)`. A4 löscht die Altdateien erst, wenn
  der Nachweis leer ist. In einem Projekt diente ein solcher Zeilen-Abgleich schon
  als Abnahmebeleg.
- *Erkennen:*
  - Teilschritt-Suffixe werden der Grundnummer zugeordnet. Steht genau eine Grundnummer
    irgendwo in der Überschrift, wird zugeordnet und gemeldet (`assigned heading`).
    Stehen mehrere darin, bleibt der Block `unassigned`, und die Meldung nennt die
    Kandidaten.
  - Tiefere Überschriften bleiben in ihrem Abschnitt.
  - Status-Wörter kommen aus einer kleinen Liste DE/EN und werden ohne Groß-/
    Kleinschreibung erkannt. Unbekannte Wörter meldet das Skript, statt zu raten.
  - Done-Zeilen zählen nur aus einer Tabelle unter einer Erledigt-Überschrift oder mit
    Datumsspalte.
  - Alle Datumsquellen werden gelesen, ihre Reihenfolge wird dokumentiert.
- *Verlustfrei:*
  - Alle Index-Zeilen und Done-Zeilen einer Nummer und der ganze Status-Absatz stehen
    wörtlich als Zitat unter der H1; das Token kommt zusätzlich in den Kopfblock.
  - Der Titel kommt aus der kürzesten guten Quelle, der Dateiname erst aus dem
    endgültigen Titel.
  - Der Verlauf ist nach Datum sortiert. Bei gleichem Datum stehen die Teilschritte nach
    Buchstabe, der Abschluss der Grundnummer zuletzt.
  - `unassigned`-Zeilen nennen den Eintrag davor (`follows F-…`).
  - Eine eigene Spalte sagt, woher der Status stammt.
- *Werkzeuge für den Skill:* entfallen (Spezifikation, Nicht-Ziele).
- *A4:*
  - Ein State-Absatz kommt nach „Status & where to start“ in der CLAUDE.md.
  - Ein Ideenblock ohne Nummern wird in schlanke BACKLOG-Dateien überführt: eine je
    Idee, wortgetreu, mit einer einzigen Freigabe. Eine eigene Ideen-Datei gibt es nicht.
  - Vor dem Schreiben läuft Privacy-Lint über die migrierten Dateien im Projektpfad.
  - Alte Verweise in zurückgestellten Zonen werden gemeldet.
  - Das grep-Muster schließt `IN-PROGRESS` aus (`PROGRESS\.md`, `PROGRESS-ARCHIVE`,
    `REQUIREMENTS\.md`), und der Skill nennt Links auf die gelöschten Dateien.
- POSIX-sh und awk wie im übrigen Skript, je Fall eine Fixture, die vor dem Fix rot ist.

**Abhängigkeiten:** keine. Der Lint-Lauf in A4 braucht den Fix des blinden Flecks aus
F-069 oder läuft im Projektpfad.

**Noch zu analysieren:**
- Zerlegung in Teilschritte. Der Nachweis soll zuerst kommen, weil gerade viele
  Migrationen laufen.
- Ob `title-suggest` nur vorschlägt oder `migrate` gleich den bereinigten Titel
  schreibt.
- Welche Struktur-Zeilen der Nachweis ausnimmt (Trenner, Tabellenköpfe, Status-Tokens).

## Spezifikation

Grundlage ist der Code-Stand vom 2026-12-03 (Release 3.11.0):
- `migrate` (`scripts/template-sync.sh`) liest beide Altdateien in einem awk-Lauf. Den
  Vorspann vor der ersten Überschrift ab Ebene 2 schreibt es nirgends hin und meldet ihn
  nicht.
- Eine Status-Zeile erkennt es nur als `**Status:**` mit einem Wort in Großbuchstaben. Es
  entfernt die Zeile auch, wenn das Wort kein Token ist (VERWORFEN); der Rest des
  Absatzes bleibt als Satzrest stehen.
- F-Nummern zählen nur am Anfang einer Überschrift, Teilschritte nur mit einem
  Buchstaben. Eine tiefere Überschrift mit fremder Grundnummer beginnt einen neuen
  Eintrag.
- Index-Zeilen zählen nur ohne Teilschritt-Suffix; der Titel ist die ganze Zeile, der
  Dateiname kommt aus ihm.
- Jede Zeile `| F-NNN |` außerhalb eines Eintrags in `PROGRESS.md` gilt als Done-Zeile.
  Done-Zeilen ohne Nummer fallen weg, ebenso Text und Datum der Done-Zeile einer Nummer
  mit Archiv-Abschnitt.
- Der Wortvergleich der Tests nimmt Vorspann und Status-Zeilen aus und sah diese Lücken
  deshalb nicht.
- Nachgestellt am 2026-12-03 mit einer kleinen Fixture: Vorspann still weg;
  „**Status:** VERWORFEN“ gelöscht, Status BACKLOG ohne `conflict`; `F-012b1` in der
  Erfassung statt im Plan; „Umbau F-013 Login“ `unassigned`, keine Datei F-013; die
  Index-Zeile `F-012a … (DONE)` und eine Done-Zeile ohne Nummer spurlos weg.

### Regeln

**R1 — Nachweis.** `template-sync.sh migrate-check PROJEKT OUT [DATEI…]` liest
`PROGRESS.md` und, falls vorhanden, `PROGRESS-ARCHIVE.md` von PROJEKT. Jede Inhaltszeile
(R2) muss in den Dateien `OUT/features/F-*.md` und den genannten DATEIen so oft stehen
wie in den Altdateien. Verglichen wird nach derselben Normalisierung auf beiden Seiten:
CR am Zeilenende und Leerraum am Anfang und Ende weg, dann ein führendes `>` (Zitat),
dann die `#` einer Überschrift.
- Ausgabe, Tab-getrennt: `lost <datei> <von>-<bis> <erste Zeile>` je Lauf fehlender
  Zeilen (Strukturzeilen dazwischen unterbrechen den Lauf nicht), `zone <datei> <name>
  <von>-<bis>` je übersprungener Zone, zuletzt `lost-lines <Anzahl>`. Exit 0 ohne
  `lost`, sonst 1.
- `migrate` hängt dieselbe Prüfung an sein Listing an und lässt dabei Zeilen weg, die
  schon in einem `unassigned`-Block stehen.
- Beispiele: Eine von Hand aus OUT gelöschte Zeile → `lost`. Der Vorspann, der in die
  `CLAUDE.md` umgezogen ist, die als DATEI genannt wird → erhalten.
- Gegenbeispiele (kein Fund): eine Überschrift, die eine Ebene tiefer steht; eine Zeile
  im Zitatblock; eine Zeile, die in einer anderen Feature-Datei steht als erwartet — R1
  prüft nicht die Zuordnung.

**R2 — Struktur.** Nicht geprüft werden:
1. Leerzeilen und Trennlinien (`---`, `***`, `___`);
2. die erste H1 jeder Altdatei;
3. Anfangs- und Endmarke des FEATURE-INDEX-Blocks und seine Zeilen `next-feature:` und
   `features:`;
4. Zonen-Marker `<!-- section:NAME -->` und `<!-- /section:NAME -->` samt den Zeilen
   dazwischen (gemeldet als `zone`, R1);
5. Kopf- und Trennzeile einer Tabelle;
6. Sammel-Überschriften: Überschriften ohne F-Nummer, unter denen bis zur nächsten
   Überschrift nur Struktur und Zeilen einer Done-Tabelle (R6) stehen, etwa
   „## Erledigt“ oder „## Offene Aufgaben“.

Alles andere ist Inhalt, auch Zeilen in Code-Blöcken, Index-Zeilen, Done-Zeilen und
Status-Zeilen.

**R3 — Sperre in A4.** A4 löscht die Altdateien erst, wenn `migrate-check` über das
endgültige `<tmp>/migrate` — mit den Dateien, in die Inhalt außerhalb von `features/`
umgezogen ist, etwa die `CLAUDE.md` — kein `lost` meldet oder der Nutzer jeden
gemeldeten Bereich ausdrücklich zum Weglassen freigegeben hat („Git behält ihn“).

**R4 — Nummern in Überschriften.** Eine F-Nummer ist `F-NNN` mit optionalem
Teilschritt-Suffix aus Kleinbuchstaben und Ziffern, auch kombiniert (`F-012b1`,
`F-012c3`, `F-012b/c`); ihre Grundnummer ist `F-NNN`.
- Steht eine Nummer am Anfang der Überschrift, gehört der Abschnitt ihr; ein Suffix macht
  ihn zum Teilschritt (Plan bzw. Verlauf).
- Sonst: Nennt die Überschrift genau eine Grundnummer, gehört der Abschnitt ihr, und das
  Listing meldet `assigned <datei> <zeile> <F-NNN> <überschrift>`. Nennt sie mehrere,
  bleibt er `unassigned`, und die Zeile nennt die Kandidaten.
- Eine Überschrift, die tiefer steht als ihr Eintrag, bleibt in ihm, auch mit fremder
  Nummer; eine fremde Grundnummer meldet `nested <datei> <zeile> <F-NNN> <überschrift>`.
- Beispiele: „F-012c1 + F-012c2 — …“ → Teilschritt von F-012. „Umbau F-013 Login“ →
  F-013, mit `assigned`. „#### F-020 — Notiz“ unter „### F-012 — Export“ → bleibt bei
  F-012, mit `nested`.
- Gegenbeispiele: „F-014 — Alte Idee (ersetzt durch F-020)“ → F-014, keine Kandidaten.
  „Vergleich F-013 und F-020“ → `unassigned` mit den Kandidaten F-013 und F-020.

**R5 — Status-Wörter.** Erkannt ohne Groß-/Kleinschreibung, mit einem Satzzeichen
danach, an drei Stellen: am Anfang der Zeile `**Status:**` eines offenen Eintrags, in
einer Klammer `(…)` oder `[…]` am Anfang oder Ende einer Index-Zeile, in einer solchen
Klammer in der Überschrift eines Eintrags.

| Token | erkannte Wörter |
|---|---|
| DONE | done, erledigt, abgeschlossen, fertig |
| DROPPED | dropped, gestrichen, verworfen, abgelehnt, won't-fix, wontfix |
| SUPERSEDED | superseded, aufgegangen, ersetzt, merged |
| IN-PROGRESS | in-progress, in progress, in arbeit |
| PLANNED | planned, geplant |
| BACKLOG | backlog |

- Mehrdeutige Wörter (geschlossen, closed, offen, open) und unbekannte Wörter auf einer
  Status-Zeile meldet `status <F-NNN> unknown <wort>`, ebenso eine Klammer am Rand mit
  einem einzelnen Wort in Großbuchstaben, das nicht in der Liste steht. Der Status
  kommt dann aus den übrigen Quellen.
- Eine erkannte Klammer verschwindet aus dem Titel; die Originalzeile steht im
  Zitatblock (R7).
- Vorrang: Ein ausdrücklicher Status — Status-Zeile, sonst Index — geht vor dem
  abgeleiteten. Widersprechen sich beide, gilt die Status-Zeile, und `conflict` meldet
  es; SUPERSEDED aus dem Index gilt wie heute immer. Ein abschließender Status (DONE,
  DROPPED, SUPERSEDED) bleibt, auch wenn es Verlauf gibt; ein offener wird mit Verlauf
  IN-PROGRESS (wie heute).
- Die Zeile `feature` bekommt eine Spalte mit der Herkunft des Status: `entry:<wort>`,
  `index:<wort>`, `history`, `substeps` oder `default`.
- Beispiele: „**Status:** VERWORFEN“ → DROPPED, `entry:VERWORFEN`. Index „F-015
  [ERLEDIGT] Export“ → DONE, Titel „Export“. Index „F-016 Suche (Gestrichen)“ mit
  Archiv-Abschnitten → DROPPED, nicht DONE.
- Gegenbeispiele: „**Status:** GESCHLOSSEN“ → `status F-NNN unknown GESCHLOSSEN`, Status
  abgeleitet. „F-017 Export (v2)“ → Titel „Export (v2)“, keine Meldung.

**R6 — Done-Tabellen.** Eine Tabelle in `PROGRESS.md` ist eine Done-Tabelle, wenn sie
unter einer Überschrift mit einem DONE-Wort (R5) steht oder ihre erste Zeile mit
F-Nummer in der letzten Spalte ein Datum trägt. Ihre Zeilen mit F-Nummer sind
Done-Zeilen dieser Nummer (R7, R10); Zeilen ohne F-Nummer meldet `unassigned <datei>
<zeile> (done row)`. Andere Tabellen bleiben Inhalt ihres Abschnitts.
- Beispiel: Zeile „| Hotfix | … |“ unter „## Erledigt“ → `unassigned … (done row)`.
- Gegenbeispiel: „| F-013 | blockiert durch F-012 |“ unter „## Abhängigkeiten“ ohne
  Datum → keine Done-Zeile, bleibt Inhalt.

**R7 — Zitatblock.** Direkt unter der H1, vor dem ersten Abschnitt, steht als
Markdown-Zitat (`> ` vor jeder Zeile), jeweils wörtlich und in dieser Reihenfolge:
1. alle Index-Zeilen der Nummer samt ihrer Teilschritte, in der Reihenfolge des Index;
2. ihre Done-Zeilen;
3. die Überschrift jedes offenen Eintrags ohne ihre `#`, wenn sie nach Normalisierung
   (R1) von der H1 abweicht;
4. der ganze Status-Absatz jedes offenen Eintrags (von `**Status:**` bis zur nächsten
   Leerzeile).

Gruppen trennt eine Zeile `>`. Das Status-Token steht zusätzlich im Kopfblock (R5).
Gibt es nichts davon, entfällt der Block.

**R8 — Titel.** Kandidaten sind die Index-Zeile ohne Nummer, Status- und
Aufgegangen-Klammer; die Überschrift des ersten offenen Eintrags ohne Nummer, Trenner und
Status-Klammer; die Überschrift des Archiv-Abschnitts der Nummer selbst (sonst des
ältesten) ohne Datum am Ende. Gewählt wird der kürzeste, der die Titelregel von
`features-index.sh` erfüllt: höchstens 70 Zeichen, kein Doppelpunkt, kein `#`, kein
YAML-Zeichen am Anfang, kein Status-Token als letztes Wort. Erfüllt keiner sie, wird der
kürzeste genommen, und das Listing meldet `title <F-NNN> <gründe>` (`long`, `colon`,
`hash`, `start`, `status`). Der Dateiname entsteht aus dem gewählten Titel; in A4
formuliert Claude gemeldete Titel um und benennt die Datei vor dem Übernehmen um.
- Beispiel: Index „F-012 Export der Rechnungen als CSV mit Filter, Vorschau und …“
  (über 70 Zeichen), Überschrift „F-012 — CSV-Export“ → Titel „CSV-Export“.
- Gegenbeispiel: nur Kandidaten mit Doppelpunkt → der kürzeste, `title F-012 colon`.

**R9 — Daten.** Quellen in dieser Reihenfolge: (1) geschriebene Daten — Überschriften der
Archiv-Abschnitte, Done-Zeilen (auch einer Nummer mit Archiv-Abschnitt), Zeilen
`**<DONE-Wort>:** <Datum>` wie `**Abgeschlossen:** 2026-03-04`; (2) die Git-Historie der
Altdateien. `created` ist das früheste Datum aus (1) und (2) wie heute; `done` das
späteste aus (1), aus (2) nur, wenn (1) keines hat, gemeldet als `date … git`. Die
Reihenfolge steht im Kopf des Skripts und im MANIFEST.

**R10 — Verlauf.** Einträge nach Datum; bei gleichem Datum die Teilschritte nach Suffix
(a vor b, b1 vor b2), der Eintrag der Grundnummer zuletzt; ein undatierter Eintrag
nimmt das Datum davor (wie heute). Eine Done-Zeile ohne Archiv-Abschnitt wird ein Eintrag
`### <Nummer> — <Beschreibung> (<Datum>)`, ohne Datum ohne die Klammer, ohne Text
darunter — die Zeile selbst steht im Zitatblock.

**R11 — Meldungen.** Jede `unassigned`-Zeile nennt den F-Eintrag davor in derselben Datei
(`follows F-NNN`, am Dateianfang `follows -`). Der Vorspann erscheint als `unassigned
<datei> <von>-<bis> (preamble)`.

**R12 — A4 im Skill update-conventions.**
- Schritt 3 kennt die neuen Zeilen: `lost`, `assigned`, `nested`, Kandidaten,
  `status … unknown` (einmal je Wort fragen, dann die Kopfblöcke setzen), `title`
  (umformulieren, Datei umbenennen), die Herkunft des Status und `follows`.
- Vorspann: Beschreibt er den aktuellen Stand, schlägt Claude ihn als Absatz unter
  „Status & where to start“ der `CLAUDE.md` vor; sonst die Wege von heute
  (Feature-Datei, ADR, `docs/`, weglassen).
- Ideenblock ohne Nummern: je Idee eine Datei mit Status BACKLOG in
  `<tmp>/migrate/features` (Format wie `/coding-kit:add-feature` § 4, Text wörtlich in
  der Erfassung, Titel nach der Titelregel, Nummern ab `next-feature`, das im Index
  mitzählt), eine eigene Gruppe in der Vorschau, eine Freigabe.
- Tragen viele Nummern dasselbe Git-Datum, deutet das auf einen Squash: das sagen und
  nach den Daten fragen.
- Privacy-Lint vor der Übernahme: aus dem Projektordner über die Dateien in
  `<tmp>/migrate/features` (Blocklist des Projekts); Funde vor dem Kopieren klären.
- Schritt 6: Sperre aus R3.
- Schritt 7: Suchmuster `PROGRESS\.md`, `PROGRESS-ARCHIVE` und `REQUIREMENTS\.md` (trifft
  `IN-PROGRESS` nicht); Markdown-Links auf die gelöschten Dateien nennen; Fundstellen in
  Zonen, die dieser Lauf zurückgestellt hat, melden statt umstellen — die ändert nur der
  Abgleich.

### Abnahmekriterien

- [x] AC-1 — Gegeben das Ergebnis von `migrate` für eine Fixture, wenn eine Inhaltszeile
  von Hand aus einer Feature-Datei entfernt wird, dann meldet `migrate-check` sie als
  `lost` mit Datei, Bereich und Text und endet mit 1; nennt man eine DATEI, die die
  Zeile enthält, entfällt der Fund. Negativ: Das unveränderte Ergebnis meldet kein
  `lost` (Exit 0); Strukturzeilen (R2) und eine Verschiebung zwischen Feature-Dateien
  meldet es nie; eine Zone erscheint als `zone`. — belegt: Fälle „migrate-check …“ in
  `tests/template-sync/migrate.sh` (am Ergebnis von `migrate` und an einer von Hand
  gebauten Migration mit Zone, Code-Block, doppelter Zeile, Tabulator, Verschiebung,
  Zieldatei, Kopfblock und Abbrüchen), Gruppe `migrate` grün.
- [x] AC-2 — Gegeben eine Fixture mit Vorspann, wenn `migrate` läuft, dann meldet es ihn
  als `unassigned … (preamble)`, jede andere fehlende Zeile als `lost`, und jede
  `unassigned`-Zeile nennt `follows`. Negativ: Zeilen eines `unassigned`-Blocks erscheinen
  nicht zusätzlich als `lost`. — belegt: Fälle zu Vorspann, `follows`, einer Zeile, die
  `migrate` nicht schreibt (freier Text im Index-Block), und „lines of unassigned blocks
  are not lost twice“ in `tests/template-sync/migrate.sh`, Gruppe `migrate` grün.
- [x] AC-3 — Gegeben Überschriften wie die Beispiele in R4, wenn `migrate` läuft, dann
  ordnet es sie wie dort zu und meldet `assigned` und `nested`. Negativ: die
  Gegenbeispiele aus R4 (Nummer am Anfang mit Verweis; zwei Grundnummern). — belegt:
  Fälle zu Nummern in Überschriften in `run_heading_status_cases` und zu tieferen
  Überschriften (`mge`) in `tests/template-sync/migrate.sh`, Gruppe `migrate` grün.
- [x] AC-4 — Gegeben Status-Wörter wie die Beispiele in R5, wenn `migrate` läuft, dann
  setzt es den Status wie dort, entfernt die Klammer aus dem Titel und nennt die Herkunft
  in der Zeile `feature`. Negativ: die Gegenbeispiele aus R5; eine Nummer mit
  ausdrücklichem DROPPED und Verlauf bleibt DROPPED. — belegt: Fälle zu Status-Wörtern
  in `run_heading_status_cases` in `tests/template-sync/migrate.sh`, Gruppe `migrate`
  grün.
- [x] AC-5 — Gegeben eine Nummer mit Index-Zeilen ihrer Teilschritte, Done-Zeilen,
  einem Status-Absatz über zwei Zeilen und einer abweichenden Überschrift, wenn
  `migrate` läuft, dann stehen alle im Zitatblock wie in R7; Titel und Dateiname folgen
  R8, Daten R9 (auch aus `**Abgeschlossen:**` und der Done-Zeile einer archivierten
  Nummer), der Verlauf R10. Negativ: Ohne passenden Kandidaten meldet es `title`; eine
  Nummer ohne Index-Zeile, Done-Zeile und offenen Eintrag hat keinen Zitatblock.
  — belegt: Fälle in `run_lossless_cases` (Zitatblock, Titel, Daten, Verlauf,
  Negativfälle) und die angepassten Fälle zu Done-Zeilen in
  `tests/template-sync/migrate.sh`, Gruppe `migrate` grün.
- [x] AC-6 — Gegeben eine Done-Tabelle unter „## Erledigt“ mit einer Zeile ohne Nummer
  und eine Tabelle mit F-Nummern ohne Datum in einem anderen Abschnitt, wenn `migrate`
  läuft, dann meldet es die Zeile als `unassigned … (done row)` und lässt die andere
  Tabelle als Inhalt stehen. Negativ: Keine Zeile der anderen Tabelle wird Done-Zeile.
  — belegt: Fälle zu Done-Tabellen (`run_done_table_cases`) in
  `tests/template-sync/migrate.sh`, Gruppe `migrate` grün.
- [x] AC-7 — Gegeben die Texte von A4, wenn ein Lauf migriert, dann folgt er R3 und R12;
  Kopf des Skripts, MANIFEST § Features und CHANGELOG beschreiben `migrate-check` und
  das neue Verhalten. Negativ: Kein Weg in A4 löscht die Altdateien, solange `lost`
  ohne Freigabe offen ist. — belegt: Texte in A4 Schritt 3, 5, 6 und 7 der
  update-conventions, Kopf von `template-sync.sh`, MANIFEST § Features und CHANGELOG
  3.12.0 mit `### Template`; nur A4 Schritt 6 löscht die Altdateien; `just check-all`
  und `just version-rule` grün.
- [x] AC-8 — Gegeben die Altdateien eines echten Downstream-Projekts aus seiner
  Git-Historie, in einer Wegwerf-Kopie außerhalb des Kit-Repos, wenn `migrate` und
  `migrate-check` laufen, dann ist jede Meldung beabsichtigt (Vorspann, alte Formate,
  mehrdeutige Wörter) und kein `lost` stammt aus einem Fehler des Skripts. Im Verlauf
  stehen nur Zahlen, keine Namen. — belegt: Probe von Hand an sechs
  Downstream-Projekten (Verlauf F-068d), 0 verlorene Zeilen, jede Meldung beabsichtigt.

### Randfälle

- EC-1 — Kein `PROGRESS-ARCHIVE.md` → `migrate-check` prüft nur `PROGRESS.md`.
- EC-2 — Kein `PROGRESS.md` im PROJEKT, OUT ohne `features/` oder eine fehlende DATEI →
  `migrate-check` bricht mit Meldung ab, ohne Prüfergebnis.
- EC-3 — CRLF-Zeilenenden in den Altdateien → werden normalisiert, kein falsches `lost`.
- EC-4 — Dieselbe Zeile mehrmals in den Altdateien, eine Kopie fehlt → `lost` nennt die
  späteren Vorkommen, für die keine Kopie mehr übrig ist.
- EC-5 — Ein Tabulator in einer gemeldeten Zeile → in der Ausgabe als Leerzeichen, die
  Spalten bleiben lesbar.
- EC-6 — Index in der Listenform (`features:` mit `  F-001: …`) → die Index-Zeilen
  stehen getrimmt im Zitatblock.
- EC-7 — Zeilen in einem Code-Block, die wie Überschrift, Tabelle oder Status-Zeile
  aussehen → Inhalt, wörtlich übernommen, nicht als Struktur gezählt.
- EC-8 — Status-Wort mit Satzzeichen oder in gemischter Schreibung („Erledigt.“) →
  erkannt.
- EC-9 — Unbekanntes Wort auf der Status-Zeile und ein erkannter Index-Status → der
  Index-Status gilt, das Wort wird gemeldet.
- EC-10 — Viele Nummern mit demselben Git-Datum (Squash) → `date … git` je Nummer; A4
  fragt nach (R12).
- EC-11 — Ein bereits migriertes Projekt → nachträglich prüfbar: Altdateien aus Git in
  einen Ordner holen, `migrate-check <ordner> <projekt>`. Spätere Änderungen an den
  Feature-Dateien erscheinen dabei ebenfalls als `lost`.

### Nicht-Ziele

- Keine Hilfsbefehle `--assign`, `--collect`, `--overview` und `title-suggest`: Die
  bessere Erkennung ordnet fast alles selbst zu, der Nachweis prüft Verschiebungen von
  Hand, der Zitatblock macht Kürzen verlustfrei. Zeigt eine echte Migration Bedarf, eine
  neue F-Nummer.
- Der Nachweis prüft nicht, ob eine Zeile in der richtigen Feature-Datei steht; das
  zeigt die Vorschau in A4.
- `REQUIREMENTS.md` gehört nicht zum Nachweis: Der Skill überträgt sie in die Sprache
  der CLAUDE.md-Prosa, wörtliche Zeilen lassen sich dann nicht vergleichen. Die Freigabe
  je Abschnitt in A4 bleibt.
- Kein Raten bei mehrdeutigen Wörtern und mehreren Kandidaten.
- Bereits migrierte Projekte ändert das Kit nicht; die nachträgliche Prüfung (EC-11)
  steht nur als Hinweis im CHANGELOG.
- Zonen bei der Migration → F-075; Protokoll je Abgleich → F-091.

### Tests

- AC-1 bis AC-6: Fälle in `tests/template-sync/migrate.sh` (Gruppe `migrate`, unter dash
  und bash, System-awk und mawk); je Fall eine Fixture, die vor dem Fix rot ist — das
  Rot steht im Verlauf. Der unabhängige Wortvergleich der Tests übernimmt R2, statt
  Vorspann und Status-Zeilen auszunehmen.
- AC-7: Review der Texte; `just check-all` und `just version-rule` grün.
- AC-8: manuell wie im Kriterium; Zahlen im Verlauf.

### Einbettung

- Betroffen: `plugins/coding-kit/scripts/template-sync.sh` (`migrate`, neuer Befehl
  `migrate-check`, Kopf und Aufrufliste), `tests/template-sync/migrate.sh`, ggf. die
  Zuordnung in `scripts/script-tests.sh`, der Skill update-conventions A4 (über
  `/add-skill`), `template/MANIFEST.md` § Features (Absatz zur Migration), CHANGELOG
  einer neuen Version über 3.11.0.
- Bereits migrierte Projekte: Hinweis auf die nachträgliche Prüfung (EC-11) im CHANGELOG
  unter „Nach dem Abgleich“.
- Keine neuen Abhängigkeiten; POSIX-sh und awk wie im übrigen Skript.
- Keine Überschneidung mit F-070 und F-071 (Merge), F-075 (Zonen) oder F-091
  (Protokoll). Passt zum Ziel „Bestandsprojekte aktuell halten, ohne ihre eigenen
  Anpassungen zu verlieren“; kein Widerspruch zu Nicht-Zielen oder Strukturregeln.

### Offene Fragen

Keine.

### Entscheidungen

- 2026-12-03 — Nachweis als eigener Befehl `migrate-check`, wie empfohlen, statt einer
  einmaligen Meldung in `migrate`: Auch Änderungen nach dem Skriptlauf werden geprüft,
  A4 prüft unmittelbar vor dem Löschen.
- 2026-12-03 — Die Hilfsbefehle aus der Lösungsskizze entfallen, wie empfohlen (siehe
  Nicht-Ziele).
- 2026-12-03 — Index-Zeilen, Status-Absatz und abweichende Überschrift kommen in einen
  Zitatblock unter der H1, wie empfohlen, statt den Infotext ohne Status-Wort in die
  Erfassung zu setzen. Ergänzt um die Done-Zeilen der Nummer: So steht auch jede
  Done-Zeile wörtlich da, und der Nachweis braucht keine Sonderregel für sie.
- 2026-12-03 — Der Nachweis nimmt nur die Struktur aus R2 aus, wie empfohlen, und prüft
  keine Zuordnung.
- 2026-12-03 — Feste Liste der Status-Wörter, mehrdeutige Wörter werden gemeldet statt
  zugeordnet, wie empfohlen.
- 2026-12-03 — Titel aus dem kürzesten Kandidaten, der die Titelregel erfüllt, wie
  empfohlen; Umformulieren bleibt bei Claude.
- 2026-12-03 — Je Idee eines Ideenblocks eine BACKLOG-Datei mit einer Freigabe, wie
  empfohlen; die übrigen A4-Punkte der Lösungsskizze gelten ohne Änderung.
- 2026-12-03 — Ein ausdrücklich abschließender Status bleibt, auch wenn es Verlauf gibt:
  Das behebt „DONE statt DROPPED“.
- 2026-12-03 — `REQUIREMENTS.md` bleibt außerhalb des Nachweises (siehe Nicht-Ziele).

## Plan

**Größe:** L — über 500 geänderte Zeilen in Skript, Tests und Skill; bis zur
Spezifikation viele offene Punkte; die Migration löscht danach in fremden Projekten die
Altdateien.

**Ansatz:**
- Die Regeln, die `migrate` und `migrate-check` beide brauchen, stehen einmal als
  awk-Funktionen in einer Shell-Variablen `AWK_MIGRATE`, nach dem Muster von `AWK_PYPI`
  in `template-sync.sh`: Normalisierung (R1), Struktur (R2), F-Nummer mit Suffix und
  Grundnummer (R4), Status-Wörter (R5), Done-Tabellen (R6), Titelregel (R8). So erkennen
  beide Befehle dasselbe.
- `migrate-check` ist ein eigener awk-Lauf: Er zählt zuerst jede normalisierte Zeile der
  Zieldateien, liest dann die Altdateien ganz ein, ordnet jede Zeile Struktur oder
  Inhalt zu — eine Sammel-Überschrift erkennt er erst am Ende ihres Abschnitts — und
  zieht die Inhaltszeilen vom Zähler ab. Was fehlt, fasst er zu Läufen zusammen.
- `migrate` ruft nach dem Schreiben dieselbe Prüfung auf und gibt ihr die Bereiche seiner
  `unassigned`-Blöcke mit, damit sie nicht doppelt erscheinen.
- Die Titelregel ist aus `features-index.sh` übernommen, mit derselben Zählung der
  Zeichen. Ein Testfall lässt `features-index.sh check` über das Ergebnis laufen: Jeder
  Titel ohne `title`-Meldung muss dort bestehen. So fällt auf, wenn die beiden Regeln
  auseinanderlaufen.
- Tests in der Gruppe `migrate`, unter dash und bash, mit System-awk und mawk; je Fall
  eine Fixture, die vor dem Fix rot ist. Das Rot wird mit dem Stand vor dem Teilschritt
  gezeigt und im Verlauf vermerkt.
- Version 3.12.0 — ein neuer Befehl. Der Eintrag im CHANGELOG entsteht mit F-068a
  („unveröffentlicht“), die Teilschritte danach ergänzen ihn. Ein Release zwischendurch,
  etwa nach F-068a für laufende Migrationen, nur auf deine Anweisung.
- Verworfen:
  - eine eigene awk-Datei neben dem Skript — es ist heute eine einzige Datei, die die
    Skills per Pfad aufrufen; eine zweite müsste es selbst finden und laden, die
    Shell-Variable leistet dasselbe;
  - Wörter statt Zeilen vergleichen, wie der heutige Test — ein Wort steht oft auch
    anderswo, eine fehlende Zeile fiele nicht auf;
  - `migrate` in einer anderen Sprache neu schreiben — die Rahmenbedingungen verlangen
    POSIX-sh und awk.
- Erkennung (Frameworks, Sprachen, Werkzeuge): nichts Neues. Neu ist nur der Befehl
  `migrate-check`; keine Endpunkte, keine Config, keine Abhängigkeiten.

### F-068a — Nachweis und Sperre

- `AWK_MIGRATE` mit Normalisierung, Struktur, F-Nummer mit Suffix, DONE-Wörtern und
  Done-Tabellen.
- `migrate-check`: R1 und R2 samt EC-1 bis EC-5 und EC-7; Kopf des Skripts, Aufrufliste,
  Abbrüche.
- `migrate`: Vorspann als `unassigned … (preamble)`, `follows` (R11), Done-Tabellen nach
  R6 mit `unassigned … (done row)`, die angehängte Prüfung.
- A4 (über `/add-skill`): Schritt 3 kennt `lost`, `zone`, den Vorspann und `follows`;
  Schritt 6 sperrt nach R3; Schritt 7 sucht ohne Treffer auf `IN-PROGRESS`.
- `plugin.json` auf 3.12.0, Eintrag im CHANGELOG.
- Erfüllt AC-1, AC-2 und AC-6; von AC-7 die Sperre.

### F-068b — Nummern und Status erkennen

- `AWK_MIGRATE`: Nummern irgendwo in der Überschrift, Kandidaten; die Status-Wörter aus
  R5.
- `migrate`: R4 — Suffixe mit Ziffer und kombiniert als Teilschritte in Plan bzw.
  Verlauf, `assigned`, Kandidaten, `nested`, tiefere Überschriften bleiben im Eintrag;
  Index-Zeilen von Teilschritten werden erkannt. R5 — Wörter an den drei Stellen,
  Klammer aus dem Titel, Vorrang, Spalte mit der Herkunft, `status … unknown`.
- Erfüllt AC-3 und AC-4.

### F-068c — Verlustfrei schreiben

- `migrate`: Zitatblock (R7), Titel und Dateiname mit `title`-Meldung (R8), Daten aus
  DONE-Wort-Zeilen und den Done-Zeilen archivierter Nummern (R9), Verlauf mit
  Sortierung und Format der Done-Einträge (R10).
- Tests: Der unabhängige Wortvergleich nimmt Status-Zeilen nicht mehr aus; die große
  Fixture endet ohne `lost`, nur mit den beabsichtigten `unassigned`-Blöcken.
- Erfüllt AC-5.

### F-068d — A4, Doku und Probe an echten Daten

- A4 (über `/add-skill`): der Rest von R12 — die neuen Zeilen aus F-068b und F-068c in
  Schritt 3 (`assigned`, `nested`, Kandidaten, `status … unknown`, `title` mit
  Umbenennen, Herkunft des Status), Vorspann als Stand-Absatz, Ideenblock als
  BACKLOG-Dateien, Hinweis auf einen Squash, Privacy-Lint vor dem Kopieren, Links und
  zurückgestellte Zonen in Schritt 7.
- Kopf des Skripts vollständig; MANIFEST § Features (Absatz zur Migration, Reihenfolge
  der Datumsquellen, Nachweis); CHANGELOG 3.12.0 vollständig, mit `### Template` und dem
  Hinweis auf die nachträgliche Prüfung (EC-11) unter „Nach dem Abgleich“.
- AC-8 von Hand: die Altdateien eines Downstream-Projekts aus seiner Git-Historie in
  einer Wegwerf-Kopie außerhalb des Kit-Repos; im Verlauf nur Zahlen.
- Erfüllt AC-7 und AC-8.

## Verlauf

### F-068a — fertig 2026-12-03

- **Umgesetzt:**
  - `template-sync.sh migrate-check PROJEKT OUT [DATEI…]` (R1, R2): zählt jede
    normalisierte Zeile der Feature-Dateien in `OUT/features` und der genannten Dateien
    — ohne den Kopfblock einer Feature-Datei —, ordnet jede Zeile der Altdateien Struktur
    oder Inhalt zu und meldet fehlende Inhaltszeilen als Läufe (`lost`), ausgelassene
    Zonen (`zone`) und ihre Zahl (`lost-lines`); Exit 1 bei Verlust.
  - Die Regeln, die `migrate` und `migrate-check` teilen, stehen als awk-Funktionen in
    `AWK_MIGRATE`: Normalisierung, Art einer Zeile, F-Nummer einer Überschrift und ihre
    Grundnummer, F-Nummer einer Tabellenzeile, Done-Tabelle. Die F-Einträge erkennt
    `migrate-check` wie `heading()` in `migrate`.
  - `migrate`: Vorspann als `unassigned … (preamble)`, `follows` je `unassigned`-Zeile
    (R11), Done-Tabellen nach R6 mit `unassigned … (done row)`, Inhalt eines Blocks nach
    R2; danach die Prüfung über das Ergebnis ohne die `unassigned`-Bereiche.
  - A4 in update-conventions: Schritt 3 erklärt `lost`, `zone`, Vorspann, Done-Zeilen
    und `follows`; Schritt 6 löscht erst nach `migrate-check` ohne Verlust oder mit
    Freigabe je Bereich (R3); Schritt 7 sucht ohne Treffer auf `IN-PROGRESS`.
  - 42 neue Fälle in `tests/template-sync/migrate.sh`, die Positivfälle gegen den Stand
    vor dem Schritt rot. Version 3.12.0 mit CHANGELOG-Eintrag, eine Zeile in der README.
- **Entscheidungen:**
  - A4 prüft nach dem Kopieren gegen das Projekt selbst, nicht gegen `<tmp>/migrate`: So
    gilt der Stand direkt vor dem Löschen (Ziel von R3).
  - Erledigt-Wörter in Überschriften zählen auch gebeugt („Erledigte Schritte“):
    Wortanfang erledigt, abgeschlossen oder fertig, done als ganzes Wort.
  - Struktur nur, wo sie sicher ist: Eine Tabellen-Kopfzeile mit F-Nummer bleibt Inhalt,
    eine Zone ohne schließenden Marker ist keine Zone, und der Kopfblock einer
    Feature-Datei zählt nicht als Fundort.
  - Die Grundnummer (`mg_id_base`) steht an einer Stelle, damit F-068b sie für Suffixe
    mit Ziffern nur dort erweitert.
- **Abweichung vom Plan:** keine.
- **Funde:**
  - Behoben: `migrate` übersprang kursive Zeilen, einzeilige HTML-Kommentare und
    Tabellenzeilen mit leerer oder Strich-Spalte als „ohne Inhalt“; nach R2 sind sie
    Inhalt, die Platzhalter des alten Templates werden jetzt gemeldet.
  - Behoben: Jede Tabelle mit F-Nummern außerhalb der Einträge galt als Done-Tabelle und
    erzeugte Feature-Dateien.
  - Behoben nach dem unabhängigen Review: `migrate-check` erkannte F-Einträge anders als
    `migrate` (tiefere Überschrift mit fremder Nummer) und meldete danach eine
    Sammel-Überschrift als `lost`; die tote Variable `done_ids` ist entfernt; AC-1 ist am
    Ergebnis von `migrate` belegt, AC-2 an einer ausgelassenen Status-Zeile.
  - Bis F-068c meldet der Nachweis bei jeder Migration Index-Zeilen, Status-Zeilen und
    Done-Zeilen als `lost`: `migrate` schreibt sie erst dann wörtlich.
  - Für F-068c: Eine Nummer, die nur aus einer Done-Zeile stammt, bekommt die Nummer als
    Titel (etwa „F-020“) — die Done-Zeile ist nach R8 kein Titel-Kandidat.

### F-068b — fertig 2026-12-03

- **Umgesetzt:**
  - R4 in `AWK_MIGRATE`: F-Nummern mit Suffix aus Buchstaben und Ziffern, auch kombiniert
    (`mg_idre`, `mg_id_base`); `mg_ids` findet alle Nummern einer Überschrift;
    `mg_heading` entscheidet je Überschrift — bleibt im Eintrag, beginnt einen Eintrag
    (Nummer am Anfang oder die einzige genannte, `assigned`) oder einen Block außerhalb
    (`candidates`) — und meldet `nested`. `migrate` und `migrate-check` nutzen dieselbe
    Entscheidung.
  - R5: Status-Wörter (`mg_status_lead`, `mg_bracket`, `mg_bracket_status`) in der
    Status-Zeile, in Klammern am Anfang oder Ende einer Index-Zeile und in der Überschrift
    eines Eintrags, auch vor der Nummer; Vorrang Status-Zeile vor Überschrift vor Index,
    ein abschließender Status bleibt mit Verlauf; neue Spalte mit der Herkunft des
    Status in der Zeile `feature`; `status … unknown` für mehrdeutige und unbekannte
    Wörter.
  - Index-Zeilen von Teilschritten machen ihre Nummer bekannt und stehen in `sources` als
    `index-substeps:<n>`.
  - Kopf des Skripts, CHANGELOG 3.12.0; Fälle in `tests/template-sync/migrate.sh`
    (`run_heading_status_cases`, tiefere Überschriften, Status-Zeile im Code-Block), die
    Positivfälle gegen den Stand vor dem Schritt rot.
- **Entscheidungen:**
  - `nested` meldet, was auf der Ebene der Einträge ein Eintrag einer anderen Nummer
    wäre — die Nummer am Anfang oder die einzige genannte; nennt eine tiefere Überschrift
    nur die eigene Nummer, bleibt sie still.
  - Eine Status-Klammer in der Überschrift zählt nach der Status-Zeile und vor dem Index,
    auch im Archiv-Abschnitt der Nummer selbst und in einer per `assigned` zugeordneten
    Überschrift.
  - Mehrdeutige Wörter werden auch in Klammern und in jeder Schreibung gemeldet; eine
    Klammer mit unbekanntem Wort bleibt im Titel, auch vor der Nummer.
  - Eine Status-Zeile zählt nur im eigenen Teil des Eintrags vor dem ersten Teilschritt
    und nicht in einem Code-Block.
  - Ergänzung zur Spezifikation: `missing … superseded-by`, wenn SUPERSEDED ohne Ziel
    bleibt — `features-index.sh` lehnt den Kopfblock sonst ab.
  - Nach R5 gilt ein ausdrücklicher Index-Status auch bei einem offenen Eintrag ohne
    Status-Zeile; bisher gewann dort der abgeleitete Status, mit `conflict`.
- **Abweichung vom Plan:** keine.
- **Funde:**
  - Behoben: Eine Status-Zeile in einem Teilschritt oder in einem Code-Block konnte den
    Status des Features setzen und fiel aus dem Text.
  - Behoben: Eine tiefere Überschrift mit fremder Nummer galt als Beginn des Plans.
  - Behoben nach dem unabhängigen Review: Status-Klammer in `assigned`-Überschriften,
    `nested` für die einzige Nummer einer tieferen Überschrift, mehrdeutige Wörter in
    Klammern, Nummern nur mit Teilschritt-Zeilen im Index (`sources`, `empty`, Vermerk),
    unbekannte Klammer vor der Nummer im Titel.
  - Bis F-068c meldet der Nachweis Status-Zeilen, Index-Zeilen und abweichende
    Überschriften (etwa nach `assigned` oder mit Status-Klammer) als `lost`.

### F-068c — fertig 2026-12-03

- **Umgesetzt:**
  - R7: Zitatblock unter der H1 (`quote` in `write_feature`) mit den Index-Zeilen samt
    Teilschritten, den Done-Zeilen, der Überschrift eines offenen Eintrags, die von der
    H1 abweicht oder deren Titel gemeldet wird, und den Status-Absätzen bis zur nächsten
    Leerzeile, Überschrift oder Code-Block (`take_paragraph`); sie verlassen die
    Erfassung.
  - R8: `pick_title` mit der Titelregel aus `features-index.sh` (`title_faults`,
    `chars`); Meldung `title <F-NNN> <Gründe|none>`; der Dateiname folgt dem Titel.
  - R9: geschriebene Daten aus Verlauf, Done-Zeilen auch archivierter Nummern und Zeilen
    `**<Wort für erledigt>:** <Datum>` (`done_line_date`); Git nur ergänzend.
  - R10: Sortierung nach Datum, am selben Tag Teilschritte nach Suffix und die Nummer
    selbst zuletzt (`rank`, `later`); eine Done-Zeile ohne Archiv-Abschnitt wird
    `### <Nummer> — <Beschreibung> (<Datum>)`.
  - Tests: `run_lossless_cases`; der unabhängige Wortvergleich zählt Index-Zeilen,
    Done-Zeilen und Status-Zeilen mit; alle Fixtures enden ohne `lost` außer den
    `unassigned`-Blöcken. Kopf des Skripts, CHANGELOG 3.12.0.
- **Entscheidungen:**
  - Die Beschreibung einer Done-Zeile der Nummer selbst ist Titel-Kandidat nur als
    Rückfall, wenn es keinen anderen gibt (Entscheidung des Nutzers); ohne jeden
    Kandidaten meldet `migrate` `title … none`.
  - Ebenso sind die Überschriften von Teilschritten — offener Eintrag oder ältester
    Archiv-Abschnitt — nur Rückfall: Im Wettbewerb um den kürzesten Titel benannten sie
    sonst ein Feature nach einem seiner Teilschritte. R8 nannte den ältesten
    Archiv-Abschnitt als regulären Kandidaten.
  - Ist der Titel gemeldet, wird auch eine Überschrift zitiert, die der H1 gleicht: Nach
    dem Umformulieren in A4 stünde sie sonst nirgends mehr.
  - Eine Datumszeile zählt nur als `**<Wort>:** <Datum>` mit genau einem Wort für
    erledigt — „**Fertig bis:**“ ist eine Frist, kein Abschlussdatum.
- **Abweichung vom Plan:** keine.
- **Funde:**
  - Behoben im eigenen Review: Ein Code-Block direkt nach einer Status-Zeile wanderte
    mit in den Zitatblock.
  - Behoben nach dem unabhängigen Review: zu weite Datumszeilen; Zitat der Überschrift
    bei gemeldetem Titel; das Datum einer Done-Zeile ohne schließendes `|` ging
    verloren (vorhandener Fehler); Beleg für AC-2 nach dem Wegfall des alten Falls;
    Lesbarkeit der Absatz-Regel, Kopf des Skripts, unbenutzte Variablen.

### F-068d — fertig 2026-12-03

- **Umgesetzt:**
  - A4 in update-conventions (R12): Schritt 3 erklärt `assigned`, `nested`, Kandidaten,
    `status … unknown`, `title` mit Umbenennen der Datei, `missing … superseded-by`, die
    Herkunft des Status und `index-substeps`, dazu den Vorspann als Stand-Absatz unter
    „Status & where to start“, den Ideenblock als BACKLOG-Dateien mit einer Freigabe und
    den Hinweis auf einen Squash; Schritt 5 mit der Ideen-Gruppe; Schritt 6 mit dem
    Privacy-Lint des Templates aus dem Projektordner vor dem Kopieren; Schritt 7 nennt
    Links und meldet Fundstellen in zurückgestellten Zonen.
  - Kopf des Skripts, MANIFEST § Features (Absatz zur Migration), CHANGELOG 3.12.0 mit
    `### Template` und dem Weg zur nachträglichen Prüfung schon migrierter Projekte
    (EC-11).
  - Aus der Probe: Suffixe mit Bindestrich (`F-012c-1`, `F-008-2e`) in `mg_idre`;
    `mg_id_base` ohne `match`; fett, kursiv oder als Code gesetzte Nummern in
    Done-Tabellen (`mg_row_id`); im Archiv beginnt eine tiefere Überschrift in
    Eintragsform mit fremder Nummer ihren eigenen Eintrag (`mg_heading`, `mg_hform`);
    Fälle in `tests/template-sync/migrate.sh` (Formen aus echten Altdateien), vorher
    rot.
  - AC-8 von Hand: die Altdateien von sechs Downstream-Projekten aus ihrer
    Git-Historie, in Wegwerf-Kopien außerhalb des Kit-Repos — 465 Nummern, 0 verlorene
    Zeilen; gemeldet 139 `unassigned` (davon 67 Done-Zeilen in alten Formaten oder mit
    Bereichsangaben, sonst Vorspann, Reihenfolge, Prosa und Abschnitte ohne F-Nummer),
    9 `nested` (Erwähnungen im Text), 2 `assigned`, 1 mehrdeutiges Status-Wort, 127
    Titel nach der Titelregel. Nachträgliche Prüfung (EC-11) gegen die heutigen
    Feature-Dateien: 45 bis 591 Zeilen je Projekt.
- **Entscheidungen:**
  - Im Archiv wird eine tiefere Überschrift in Eintragsform (Nummer, dann Gedankenstrich
    oder Doppelpunkt) mit fremder Nummer ein eigener Eintrag; in PROGRESS.md gilt R4
    unverändert. Entscheidung des Nutzers nach der Probe: In zwei Projekten wechselten
    die Archiv-Abschnitte die Ebene, 93 Verläufe wären sonst beim Eintrag davor
    gelandet.
  - Teilschritt-Suffixe mit Bindestrich und fett gesetzte Nummern in Done-Tabellen
    zählen als F-Nummern — Formen aus echten Altdateien, im Sinn von R4 und R6.
  - R2 Nr. 6, Klarstellung: Der FEATURE-INDEX-Block gehört zu keinem Abschnitt, wie bei
    `migrate`; eine Überschrift, unter der bis zu ihm nur Struktur und Done-Zeilen
    stehen, ist eine Sammel-Überschrift.
  - A4 nimmt immer den Privacy-Lint des Templates: Die Fassung eines Altprojekts kann
    Pfade unter `/private/` noch überspringen.
  - Ein neuer Lauf über schon migrierte Projekte ersetzt deren Feature-Dateien nicht;
    die Nachprüfung zeigt, was fehlt, nachgetragen wird gezielt (Hinweis im CHANGELOG,
    Nicht-Ziel).
- **Abweichung vom Plan:** Die Probe an echten Daten deckte drei Lücken in R4 und R6 und
  einen Fehler in `migrate-check` auf; behoben in diesem Schritt, weil AC-8 sonst
  verfehlt worden wäre.
- **Funde:**
  - Behoben: Ein FEATURE-INDEX-Block direkt unter einer Sammel-Überschrift machte diese
    für `migrate-check` zu verlorenem Inhalt (seit F-068a).
  - Behoben nach dem unabhängigen Review: Privacy-Lint aus dem Template, Datumsquellen
    im MANIFEST, Hinweis zur alten Überschrift bei Titeln aus dem Archiv.
  - Möglicher Folgebedarf: eine geführte Nachprüfung schon migrierter Projekte im Skill
    — nur auf Wunsch eine neue F-Nummer.
