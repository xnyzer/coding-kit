---
id: F-075
title: Seed-Zonen zurückstellen, platzieren und nach Themen teilen
type: change
status: DONE
size: L
created: 2026-11-22
done: 2026-12-17
depends-on:
superseded-by:
---

# F-075 — Seed-Zonen zurückstellen, platzieren und nach Themen teilen

## Erfassung

**Problem:** Bei der Migration von Bestandsprojekten verhalten sich die Zonen in CLAUDE.md
und README anders als erwartet:
- Was nur zurückgestellt werden sollte, ist danach dauerhaft abgewählt.
- Eingesetzte Zonen landen an unpassenden Stellen.
- `claude-conventions` bündelt fünf Themen. Wird die Zone wegen einer Zeile
  zurückgestellt, bleibt auch alles andere darin alt.

**Ziel:** Zonen lassen sich bei der Migration zurückstellen, sie landen an einer
sinnvollen Stelle, und jede Zone behandelt genau ein Thema. Gleich bleibt: Zonen setzt
und verschiebt nur das Skript, nie Claude.

**Lösungsskizze** (Stand 2026-12-16, nach der Spezifikation):
- Jede fehlende Zone (`new`, `unconfirmed`, `bare`, `unmarked`) bekommt ein echtes „diesmal
  nicht", im Projekt und in den Kit-Regeln. `snapshot` merkt sich Name, Datum und Grund
  neben der Basis; die Basis bleibt der Render. `zones` meldet die Zone danach als
  `deferred`. Heute macht Schritt 9 daraus `opted-out`.
- Ohne Vorgänger-Zone setzt das Skript eine neue Zone vor die Überschrift, die ihr im Render
  folgt. Auf Ansage setzt es eine Zone vor eine genannte Zeile oder verschiebt eine
  vorhandene.
- `claude-conventions` wird nach Themen geteilt: Sie behält Überschrift und
  Languages-Block, dazu kommen `claude-git`, `claude-license`, `claude-toolchain` und
  `claude-privacy`. Die Zone ist die Einheit für Opt-out, Override und Rückstellung.
- Eine Tabelle im MANIFEST nennt, von welchen Dateien eine Zone abhängt. Kommt eine davon in
  diesem Lauf nicht, bietet der Skill die Zone mit Hinweis an und empfiehlt „diesmal nicht".
- Der Skill beschreibt den Ablauf für `unmarked`-Dateien, der sich bewährt hat:
  1. Marker als reine Wrapper setzen.
  2. `zones` erneut laufen lassen, jetzt meldet es `differs`.
  3. Den Template-Inhalt übernehmen.
  4. Projektzeilen als Projekttext hinter die Zone setzen.
- Einen gleichwertigen Languages-Block in einer anderen Sprache erkennt der Skill. Beim
  Einsetzen der Zone bietet er an, ihn zu entfernen; heute würde er verdoppelt.
- Verworfen:
  - Die Toolchain-Zeilen neutral zu formulieren. Die Toolchain ist der Vertrag.
  - Eine Rückstellung je Zeile innerhalb einer Zone. Getrennte Zonen lösen das
    einfacher.
  - Die zurückgestellte Zone aus der Seed-Basis weglassen (erste Skizze): Der
    Session-Start-Hinweis käme bei den Kit-Regeln in jeder Session.

**Abhängigkeiten:** keine. Die Lizenz-Zone wird in F-077 genutzt.

## Spezifikation

Grundlage sind die Protokolle der fünf Migrationen vom 2026-11-22 und eine Probe am
Arbeitsstand (2026-12-16, im Scratchpad):

- „diesmal nicht" gibt es heute nur bei `differs`. Schritt 9 setzt die Seed-Basis immer auf
  den ganzen Render. Eine Zone, die in diesem Lauf nicht in die Datei kam, steht danach in
  der Basis, fehlt in der Datei und gilt beim nächsten Lauf als `opted-out`. Das trifft
  `new`, `unconfirmed`, `bare` und `unmarked`, im Projekt wie in Teil G.
- Eine neue Zone ohne Vorgänger-Zone setzt `zones` vor die nächste Zone. `claude-graphiti`
  landete in der Probe mitten im Abschnitt „Status & where to start" statt unter dem Titel.
- `claude-conventions` bündelt Sprachen, Git, Lizenz, Toolchain und Secrets. Ein Projekt
  hat die Zone wegen der Lizenzzeile zurückgestellt; damit blieben auch die übrigen vier
  Punkte alt. `/choose-license` muss beim Diff der Zone warnen, dass er Fremdes enthalten
  kann.
- Der Session-Start-Hinweis vergleicht den Render der Kit-Regeln byte-genau mit ihrer
  Basis. Eine Zone, die in der Basis fehlt, brächte den Hinweis in jeder Session.

**Zonen der Projekt-CLAUDE.md nach der Teilung** (Reihenfolge wie im Render):

| Zone | Inhalt |
|---|---|
| `claude-conventions` | Überschrift „## Conventions" und Languages-Block |
| `claude-git` | Conventional Commits, Co-Authored-By, Commit-Adresse je Host, nie automatisch committen |
| `claude-license` | Lizenz und erlaubte Lizenzen der Dependencies |
| `claude-toolchain` | mise, just, lefthook, `just check` vor jedem Commit |
| `claude-privacy` | Secrets und Privates nie ins Repo, `private/` |

**Example Mapping:**

- Regel „zurückstellen": Eine fehlende Zone, die du diesmal nicht willst, kommt im
  nächsten Lauf mit Datum und Grund wieder. Beispiele: `unconfirmed` bei der Migration,
  `unmarked` README, die neue `claude-license` im normalen Lauf. Gegenbeispiele:
  „abwählen" → `opted-out`; `differs` und „diesmal nicht" → wie heute `differs`.
- Regel „platzieren": Eine neue Zone ohne Vorgänger-Zone steht vor der Überschrift, die ihr
  im Template folgt. Beispiele: `claude-graphiti` vor „## Overview",
  `readme-getting-started` vor „## Documentation". Gegenbeispiele: Mit Vorgänger-Zone wie
  heute dahinter; „## Überblick" statt „## Overview" → die Regel greift nicht, die Stelle
  kommt auf Wunsch.
- Regel „teilen": Ein Projekt mit der bisherigen Zone sieht eine Änderung plus vier neue
  Zonen; mit allen übernommen steht derselbe Text an derselben Stelle. Gegenbeispiel:
  Override-Zeile in `claude-conventions` → neue Zonen verdoppeln Zeilen, der Skill sagt es.
- Regel „Abhängigkeit": Eine Zone, deren Dateien in diesem Lauf nicht kommen, bekommt einen
  Hinweis. Beispiel: `mise.toml` „diesmal nicht" → `claude-toolchain` und
  `readme-getting-started` mit Empfehlung „diesmal nicht". Gegenbeispiel: `keep`-Zeile
  für `mise.toml` → kein Hinweis.

### Abnahmekriterien

- [x] AC-1 — Gegeben der Render der Projekt-CLAUDE.md für jeden Host, dann stehen hinter
  `claude-startup` die fünf Zonen der Tabelle oben in dieser Reihenfolge, und ohne ihre
  Marker-Zeilen ist der Text gleich dem bisherigen Inhalt von `claude-conventions`. Das
  Inventar in MANIFEST § Seed sections nennt sie. Negativfall: Fehlt eine Zone im Inventar
  oder nennt es eine, die die Datei nicht hat, meldet `just check` das. — belegt: Gruppe
  `render`, Fälle „host github/git/azure: the conventions in five zones“; der Diff des
  Templates enthält nur Marker-Zeilen; Gegenprobe des Validators an einer Kopie des Repos
  (eine fehlende und eine überzählige Zone im Inventar gemeldet).
- [x] AC-2 — Gegeben ein Projekt mit Seed-Basis und `claude-conventions` in der
  bisherigen Template-Fassung, wenn `zones` läuft, dann ist `claude-conventions`
  `differs` und die vier anderen sind `new`; mit allen übernommen stehen sie hinter
  `claude-conventions` in der Reihenfolge des Renders. Der Skill bietet die Teilung als
  einen Schritt an und sagt bei einer neuen Zone, die nicht eingesetzt wird, dass ihre
  Zeile dann fehlt. Negativfall: Trägt `claude-conventions` eine Override-Zeile, ist sie
  `override`, die vier sind `new`, und der Skill weist darauf hin, dass Einsetzen Zeilen
  verdoppelt. — belegt: Gruppe `zones`, Fälle „split: …“ (Skript); Probelauf mit
  `--plugin-dir`: Die Teilung kommt als ein Schritt mit Diff und dem Hinweis, dass die
  Zeile einer nicht eingesetzten Zone fehlt; mit Override-Zeile warnt der Skill vor
  doppelten Zeilen und rät davon ab.
- [x] AC-3 — Gegeben eine Seed-Datei, der eine Zone des Renders fehlt, wenn `snapshot
  --seeds` mit Name und Grund dieser Zone läuft, dann ist die Basis der Render wie bisher,
  und daneben steht ein Eintrag mit Datum, Grund und Name der Zone. Eine Zone, die schon
  zurückgestellt war, behält ihr Datum. Ein `snapshot` ohne den Namen lässt den Eintrag
  fallen. Dasselbe gilt mit `--snapshot` für die Kit-Regeln (Teil G). Negativfall: Ein
  Name ohne Zone im Render des Ziels, eine Zone, die in der Datei steht, ein leerer Grund
  oder einer mit Tab oder Zeilenumbruch → Abbruch, bevor etwas geschrieben wird. —
  belegt: Gruppe `zones`, Fälle „snapshot --defer-zone …“ und „snapshot: deferred
  again …“ (Basis gleich Render, Einträge, Datum bleibt, ohne Option fällt der Eintrag
  weg, jede Ablehnung ohne Schreiben per Prüfsumme); Gruppe `global` (Kit-Regeln mit
  `--snapshot`).
- [x] AC-4 — Gegeben ein Eintrag für eine Zone, die der Datei fehlt und die der Render hat,
  wenn `zones` läuft, dann meldet es `deferred`, vor `new`, `unconfirmed`, `bare`,
  `unmarked` und `opted-out`. Eingesetzt wird die Zone nur mit ihrem Namen; steht ihr Text
  ohne Marker in der Datei, legt das Skript nur die Marker darum. Negativfall: Ohne
  Eintrag meldet `zones` wie heute; ein Eintrag für eine Zone, die in der Datei steht oder
  die der Render nicht mehr hat, ändert keine Meldung. — belegt: Gruppe `zones`, Fälle
  „deferred: …“ (Vorrang vor `new`, `unconfirmed`, `bare`, `unmarked` und `opted-out`, je
  mit Gegenprobe ohne Eintrag; Einsetzen nur per Name; Text ohne Marker umschlossen;
  veraltete Einträge; `--base` liest keine Einträge).
- [x] AC-5 — Gegeben eine Zone `new`, `unconfirmed`, `bare` oder `unmarked` in A2
  Schritt 7 oder in G3, dann bietet der Skill **einsetzen**, **diesmal nicht** (mit
  Grund) und **abwählen** an; „diesmal nicht" gibt Schritt 9 bzw. G6 als Name und Grund
  an `snapshot`. Bei `deferred` zeigt er Datum und Grund und bietet **einsetzen**,
  **weiter zurückstellen** und **abwählen** an. Negativfall: „abwählen" erzeugt keinen
  Eintrag; der nächste Lauf meldet die Zone als `opted-out`. — belegt: Probelauf:
  „diesmal nicht“ mit Grund ergibt Einträge in `CLAUDE.md.deferred-zones` und
  `README.md.deferred-zones`; der zweite Lauf zeigt die Zonen als `deferred` mit Datum,
  Grund und den drei Wahlmöglichkeiten; nach „abwählen“ bleibt kein Eintrag. Teil G mit
  Stellvertreter-Ordner: G3 bietet „diesmal nicht“ an, G6 legt den Eintrag an, der
  nächste Abgleich meldet `deferred`.
- [x] AC-6 — Gegeben Kit-Regeln mit einer zurückgestellten Zone und unverändertem Kit,
  wenn eine Session startet, dann kommt kein Hinweis. Negativfall: Ändert sich das Kit,
  kommt der Hinweis wie heute. — belegt: Gruppe `hook`, Fälle „a deferred kit zone is not
  reported“ und „a kit change next to a deferred zone is reported“.
- [x] AC-7 — Gegeben eine neue Zone ohne Vorgänger-Zone in der Datei, wenn `zones` sie
  einsetzt, dann steht sie vor der ersten Überschrift, die ihr im Render außerhalb aller
  Zonen folgt und wörtlich in der Datei außerhalb aller Zonen und des Slots steht;
  `claude-graphiti` steht so vor „## Overview". Ohne eine solche Überschrift steht sie wie
  heute vor der nächsten Nachfolger-Zone, ohne beides am Ende. Negativfall: Mit
  Vorgänger-Zone steht sie wie heute dahinter; eine Überschrift innerhalb einer Zone zählt
  nicht. — präzisiert 2026-12-17 (Verlauf F-075b): Eine Vorgänger-Zone zählt nur, wenn
  keine Überschrift der Datei dazwischen liegt; nach vorn zählt die erste Überschrift oder
  Zone. — belegt: Gruppe `zones`, Fälle „placement: …“ (Überschrift als Anker, Vorgänger,
  mehrere neue Zonen, übersetzte Überschriften, Überschrift in Zone oder Code) und „real
  render: graphiti under the title, startup at the end of its section“.
- [x] AC-8 — Gegeben eine Zeile der Datei außerhalb aller Zonen und des Slots (oder das
  Dateiende), wenn `zones` mit Name und dieser Stelle läuft, dann steht die Zone im
  Ergebnis vor dieser Zeile: eine neu eingesetzte ebenso wie eine vorhandene, die damit
  verschoben wird. Ihr Inhalt bleibt, außer der in diesem Lauf angenommenen
  Template-Fassung; alle anderen Zeilen bleiben gleich. Der Skill zeigt die Stelle jeder
  eingesetzten Zone mit Umgebung und bietet die Stelle auf Ansage an. Negativfall: eine
  Stelle in einer Zone oder im Slot, hinter dem Dateiende, ein Name ohne Zone in Render
  oder Datei, eine Datei mit kaputten Markern → Abbruch ohne Ausgabe. — belegt: Gruppe
  `zones`, Fälle „--at: …“ (Skript); Probelauf: Der Skill zeigt die Stelle mit Umgebung
  und setzt eine Zone auf Ansage per `--at` hinter den eigenen Block.
- [x] AC-9 — Gegeben die Tabelle der Abhängigkeiten in MANIFEST § Seed sections
  (`claude-toolchain` und `readme-getting-started` → `mise.toml`, `justfile`,
  `lefthook.yml`; `claude-license` → `license-policy.txt`, `scripts/license-check.sh`),
  wenn der Skill eine dieser Zonen anbietet und eine ihrer Dateien in diesem Lauf
  „diesmal nicht" bekam, eine `skip`-Zeile hat oder im Projekt fehlt, dann nennt er das
  und empfiehlt „diesmal nicht". Negativfall: Bei einer `keep`-Zeile kommt kein Hinweis;
  nennt die Tabelle eine unbekannte Zone oder Datei, meldet `just check` das. — belegt:
  Gegenprobe des Validators (F-075c); Probelauf: Bei „diesmal nicht“ für `mise.toml`
  nennt der Skill die Abhängigkeit und empfiehlt „diesmal nicht“ für `claude-toolchain`
  und `readme-getting-started`; sind die Dateien da, kommt kein Hinweis. Eine
  `keep`-Zeile steht als Regel im Skill-Text, im Probelauf nicht eigens durchgespielt.
- [x] AC-10 — Gegeben eine Projekt-CLAUDE.md mit eigenem Languages-Block außerhalb der
  Zonen (die fünf Dimensionen, in beliebiger Sprache), wenn der Skill
  `claude-conventions` zum Einsetzen anbietet, dann nennt er den Block und bietet an:
  einsetzen und den eigenen Block entfernen (Diff, Bestätigung), einsetzen und behalten,
  diesmal nicht, abwählen. Negativfall: Ohne eigenen Block kommt kein Hinweis. — belegt:
  Probelauf: Der eigene deutsche Languages-Block wird erkannt, mit den vier
  Wahlmöglichkeiten; ohne eigenen Block kein Hinweis.
- [x] AC-11 — Gegeben eine Seed-Datei ohne Marker (`unmarked`), dann führt A3 Schritt 4
  durch vier Schritte: Marker als reine Wrapper setzen, `zones` erneut (jetzt
  `differs`), die Template-Fassung übernehmen, Zeilen der alten Fassung, die das
  Template nicht hat, als Projekttext hinter die Zone setzen — mit Diff und Bestätigung.
  Je Zone gibt es auch „diesmal nicht" (AC-5). Negativfall: Zeilen der alten Fassung
  gehen nicht still verloren; der Diff zeigt jede entfallene Zeile. — belegt: Probelauf:
  Für die README ohne Marker bietet der Skill den Ablauf in vier Schritten an; das
  direkte Einsetzen lehnt das Skript ab („set the markers first“).
- [x] AC-12 — Gegeben ein Lizenzwechsel mit `/choose-license`, dann zeigt und übernimmt
  der Skill die Zone `claude-license`; ihr Diff enthält nur die Lizenz. Negativfall:
  Fehlt die Zone oder schützt sie eine Override-Zeile, weist er nur auf die Lizenzzeile
  hin. — belegt: Probelauf `/choose-license` (Wechsel auf MIT): Der Diff der
  Projekt-CLAUDE.md zeigt nur die Lizenzzeile in `claude-license`.
- [x] AC-13 — Gegeben eine zurückgestellte Zone, wenn `/compare-template` läuft, dann
  nimmt der Analyst ihren Eintrag als Quelle „Rückstellung": Kategorie zurückgestellt,
  mit Datum und Grund. Negativfall: Ohne Eintrag bleibt die Zone ohne Beleg „offen". —
  belegt: Probelauf `/compare-template`: Die zurückgestellten Zonen stehen mit ihrem
  Grund und der Herkunft „Rückstellung `CLAUDE.md.deferred-zones`“ im Bericht.

### Randfälle

- EC-1 — Zurückgestellte Zone, die das Template später streicht → `zones` meldet nichts;
  der nächste `snapshot` nimmt den Eintrag nicht mehr auf.
- EC-2 — Zurückgestellte Zone, von Hand mit Markern eingefügt → `identical` oder
  `differs`; der Eintrag fällt beim nächsten `snapshot`.
- EC-3 — Zurückgestellte Zone, deren Text ohne Marker dasteht → `deferred`; einsetzen
  legt nur die Marker darum.
- EC-4 — Datei ganz ohne Marker, alle Zonen „diesmal nicht" → nächster Lauf `deferred`
  für alle, nicht `opted-out`; der Ablauf aus AC-11 wird wieder angeboten.
- EC-5 — Migration ohne Seed-Basis, `unconfirmed` „diesmal nicht" → Basis und Eintrag;
  nächster Lauf `deferred`.
- EC-6 — `claude-conventions` abgewählt → die vier neuen Zonen kommen als `new` hinter
  `claude-startup`.
- EC-7 — Übersetzte Überschriften (etwa „## Überblick") → die Regel aus AC-7 findet keine;
  Nachfolger-Zone oder Dateiende wie heute, der Skill zeigt die Stelle, AC-8 korrigiert.
- EC-8 — Mehrere neue Zonen nacheinander (Teilung) → in der Reihenfolge des Renders, jede
  hinter der vorigen.
- EC-9 — Zwei Zonen auf dieselbe Stelle → in der Reihenfolge des Renders davor.
- EC-10 — Kit-Zone zurückgestellt, das Kit ändert sie danach → Hinweis beim Session-Start,
  G3 meldet sie weiter als `deferred`.
- EC-11 — Der Grund ist freier Text und landet im versionierten `.claude/template-base/` →
  der Skill fragt ihn ohne private Angaben ab, wie bei zurückgestellten Hunks; Tab und
  Zeilenumbruch lehnt `snapshot` ab.

### Nicht-Ziele

- Weitere Zonen teilen (README, INDEX, Kit-Regeln) — nur `claude-conventions`.
- Rückstellung oder Override je Zeile innerhalb einer Zone; getrennte Zonen lösen das.
- Toolchain-Zeilen neutral formulieren — die Toolchain ist der Vertrag.
- Eigene Lizenzpolitik eines Projekts → F-077 (nutzt `claude-license`).
- Projekte anhand des Vergleichs angleichen → F-107.
- Überschriften sprachunabhängig erkennen — die Stelle auf Wunsch (AC-8) deckt übersetzte
  Dateien ab.
- Bestehende Projekte migrieren — das macht der Nutzer je Projekt per
  `/coding-kit:update-conventions`.

### Tests

- AC-1: Gruppe `render` (fünf Zonen je Host, Text ohne Marker gleich dem bisherigen),
  Validator in `just check` (Inventar, ein Fall mit fehlender und überzähliger Zone).
- AC-2, AC-4, AC-7, AC-8: Gruppe `zones` — Teilung gegen eine Basis der alten Fassung,
  mit Override; `deferred` vor jedem anderen Zustand, mit Text ohne Marker, ohne Eintrag,
  veralteter Eintrag; Überschrift vorhanden, übersetzt, nur in einer Zone; Stelle für neue
  und vorhandene Zone, Verweigerungen; unter dash und bash, mit System-awk und mawk.
- AC-3, AC-6: Gruppen `zones` bzw. `global` — Eintrag, Datum bleibt, Eintrag fällt,
  Verweigerungen; `--snapshot` für die Kit-Regeln und Hook ohne Hinweis.
- AC-9: Validator (Tabelle mit unbekannter Zone und Datei).
- AC-5, AC-9 bis AC-11: manuell — ein Abgleich mit `--plugin-dir` an einer Kopie eines
  Projekts im Scratchpad: Migration mit `unconfirmed` und `unmarked`, „diesmal nicht",
  zweiter Lauf mit `deferred`; Teilung; zurückgestellte `mise.toml`; eigener deutscher
  Languages-Block.
- AC-12, AC-13: manuell — `/choose-license` und `/compare-template` an derselben Kopie.

### Einbettung

- Template: `core/CLAUDE.md` (Teilung).
- MANIFEST § Seed sections (Inventar, Abhängigkeiten, Zustand `deferred`, Platzierung,
  Stelle auf Wunsch) und § Base snapshot (Datei der zurückgestellten Zonen neben der
  Basis, nicht `<Ziel>.deferred`, die gehört den Hunks).
- `scripts/validate.py`: Inventar wie bisher, neu die Tabelle der Abhängigkeiten.
- `template-sync.sh`: `zones` (Zustand `deferred`, Überschrift als Anker, Stelle auf
  Wunsch und Verschieben) und `snapshot` (Name und Grund je zurückgestellter Zone),
  Kopf-Doku beider Befehle.
- Skills: update-conventions (A2 Schritte 6, 7, 9 und Protokoll, A3 Schritte 3 und 4, G3,
  G6), choose-license (Schritt 4), compare-template mit dem Agenten deviation-analyst
  (Quelle der Gründe).
- CHANGELOG mit `### Template`, Plugin-Version; README des Kits, wo es Zonen beschreibt.
- Folgen: F-077 nutzt `claude-license`; F-107 kann zurückgestellte Zonen anbieten.
- Kein Widerspruch zu Zielen, Nicht-Zielen oder Rahmenbedingungen: POSIX-Shell und awk;
  Zonen setzt und verschiebt weiter nur das Skript.

### Offene Fragen

Keine blockierende.

### Entscheidungen

- 2026-12-16 — Teilung: jeder Punkt eine Zone. `claude-conventions` behält Überschrift und
  Languages-Block, damit die Überschrift in bestehenden Projekten nicht verloren geht und
  die Teilung als `differs` plus `new` kommt statt als Umzug. Verworfen: nur Lizenz und
  Toolchain heraus (der doppelte Languages-Block bliebe), Umbenennen in
  `claude-languages` (Umzug ohne Gewinn).
- 2026-12-16 — Zurückstellen gilt für jede fehlende Zone (`new`, `unconfirmed`, `bare`,
  `unmarked`), im Projekt und in Teil G; das Skript merkt sich Datum und Grund, der
  nächste Lauf meldet `deferred`. Verworfen: ohne Eintrag (die Zone käme als `new` mit
  falschem Grund), nur `unconfirmed` und `unmarked` (die neuen Zonen der Teilung wären
  nicht zurückstellbar).
- 2026-12-16 — Mechanismus: Die Basis bleibt der Render, der Eintrag entscheidet. Die
  Skizze wollte die Zone aus der Basis weglassen; das brächte bei den Kit-Regeln den
  Session-Start-Hinweis in jeder Session und änderte die Bedeutung der Basis. Wie bei
  Hunks gilt ein Eintrag nur für den Lauf, der ihn setzt: Jeder Lauf entscheidet neu.
- 2026-12-16 — Platzierung: Überschrift des Renders als zusätzlicher Anker, dazu eine
  Stelle auf Ansage, die auch vorhandene Zonen verschiebt. Verworfen: ohne Verschieben
  (falsch gesetzte alte Zonen müsste der Nutzer von Hand korrigieren), nur die Regel
  (übersetzte Überschriften blieben ungelöst).
- 2026-12-16 — Abhängigkeiten stehen als Tabelle im MANIFEST, der Validator prüft sie.
  Verworfen: nur im Skill-Text (zwei Stellen ohne Prüfung), automatisch mitzurückstellen
  (nimmt die Entscheidung ab).
- 2026-12-16 — Teilung als ein Angebot und Languages-Block-Erkennung macht der Skill, nicht
  das Skript: Gleichwertigkeit in einer anderen Sprache erkennt kein Textvergleich.

## Plan

**Größe:** L — es ändert die Zonen der CLAUDE.md jedes Projekts und die Migration; dazu
zwei Befehle in `template-sync.sh`, update-conventions an sieben Stellen, choose-license,
compare-template mit seinem Agenten, Template, MANIFEST, Validator und drei Testgruppen.

**Ansatz:** Die Mechanik liegt im Skript, die Entscheidungen trifft der Nutzer im Skill —
wie im Abgleich bisher.
- Zurückstellen: `snapshot` bekommt die wiederholbare Option `--defer-zone NAME GRUND`. Sie
  schreibt neben die Basis die Datei `<Ziel>.deferred-zones`, je Zone ein Eintrag im
  Format der zurückgestellten Hunks (`## <Datum> — <Grund>`, dann `section:<Name>`). Ohne
  die Option fällt die Datei weg. `zones` liest sie aus dem Snapshot-Ordner, auch mit
  `--snapshot`, meldet `deferred` und legt den Eintrag für den Skill nach
  `.zones/section/<Name>.deferred`.
- Platzierung: Die Einsetz-Logik von `zones` bekommt zwischen Vorgänger- und
  Nachfolger-Zone einen Schritt: die erste Überschrift, die der Zone im Render außerhalb
  aller Zonen folgt und in der Datei außerhalb aller Zonen und des Slots wörtlich steht.
  Die Stelle auf Ansage ist die wiederholbare Option `zones --at NAME ZEILE`; steht die
  Zone schon in der Datei, wird sie verschoben.
- Teilung: Template und MANIFEST; die Tabelle der Abhängigkeiten steht in § Seed sections,
  der Validator prüft die Zonen und Ziele darin.
- Die Skills kommen nach den Skript-Teilen, damit ihr Text gegen das fertige Verhalten
  geschrieben und im Probelauf geprüft wird.
- Verworfen: die Zone aus der Basis weglassen (Hinweis beim Session-Start in jeder
  Session, die Basis verlöre ihre Bedeutung); Verschieben durch Claude per Edit (Zonen setzt
  und verschiebt nur das Skript); die Languages-Block-Erkennung im Skript (kein
  Textvergleich erkennt eine Übersetzung).

### F-075a — Zonen zurückstellen im Skript

- `snapshot --defer-zone` mit `--seeds` und mit `--snapshot`, Datei
  `<Ziel>.deferred-zones`, Datum bleibt bei erneuter Rückstellung, Prüfungen vor dem
  Schreiben.
- `zones`: Zustand `deferred` vor allen anderen Zuständen einer fehlenden Zone, Einsetzen
  nur per Name, Text ohne Marker wird umschlossen, Eintrag nach
  `.zones/section/<Name>.deferred`.
- MANIFEST § Base snapshot und § Seed sections, Kopf-Doku beider Befehle; Version über dem
  gepushten Stand mit CHANGELOG-Eintrag.
- Tests: Gruppen `zones` und `global` (mit Session-Start ohne Hinweis).
- Erfüllt AC-3, AC-4, AC-6; EC-1 bis EC-5, EC-10, EC-11 (Skript-Teil).

### F-075b — Platzierung und Stelle auf Ansage

- `zones`: die Überschrift des Renders als Anker; Option `--at NAME ZEILE` für neue und
  vorhandene Zonen; Prüfungen vor jeder Ausgabe.
- MANIFEST § Seed sections, Kopf-Doku; CHANGELOG.
- Tests: Gruppe `zones`.
- Erfüllt AC-7, AC-8 (Skript-Teil); EC-7 bis EC-9.

### F-075c — claude-conventions nach Themen teilen

- `core/CLAUDE.md`: fünf Zonen; MANIFEST: Inventar und Tabelle der Abhängigkeiten;
  `scripts/validate.py` prüft die Tabelle.
- choose-license Schritt 4 auf `claude-license`.
- CHANGELOG mit `### Template`, die Teilung als eigener Punkt, damit der Abgleich sie im
  Update-Fenster nennt.
- Tests: Gruppen `render` und `zones` (Teilung gegen eine Basis der alten Fassung, mit
  Override); Gegenprobe des Validators an einer Kopie des Repos im Scratchpad.
- Erfüllt AC-1, AC-2 (Skript-Teil), AC-9 (Validator), AC-12 (Text); EC-6.

### F-075d — Skills und Probelauf

- update-conventions: A2 Schritte 6, 7 und 9 und das Protokoll (zurückstellen,
  `deferred`, Stelle zeigen und auf Ansage, Teilung als ein Schritt, Abhängigkeiten,
  Languages-Block), A3 Schritte 3 und 4 (Ablauf für `unmarked`), G3 und G6.
- compare-template und Agent deviation-analyst: `<Ziel>.deferred-zones` als Quelle
  „Rückstellung".
- README des Kits, wo es Zonen beschreibt; CHANGELOG vervollständigen.
- Probelauf mit `--plugin-dir` an einer Kopie eines Projekts im Scratchpad: Migration mit
  `unconfirmed` und `unmarked`, „diesmal nicht", zweiter Lauf mit `deferred`, Teilung,
  zurückgestellte `mise.toml`, eigener deutscher Languages-Block; dazu
  `/choose-license` und `/compare-template`.
- Erfüllt AC-2, AC-5, AC-8 bis AC-11, AC-13 (Skill-Teil) und den Beleg für AC-12.

**Erkennung:** entfällt — keine neuen Frameworks, Dependencies, Sprachen oder Toolchains.
**Neue Config:** keine Env-Vars, Endpunkte oder Dependencies. Neu sind die Optionen
`snapshot --defer-zone` und `zones --at`, die Datei `<Ziel>.deferred-zones` unter
`.claude/template-base/`, der Zustand `deferred`, vier Zonen und die Tabelle der
Abhängigkeiten im MANIFEST.

## Verlauf

### F-075a — fertig 2026-12-17

**Umgesetzt:**
- `template-sync.sh snapshot --defer-zone NAME GRUND`, beliebig oft: stellt eine Zone
  zurück, die der Datei fehlt. Die Basis bleibt der Render; daneben steht
  `<Ziel>.deferred-zones` mit einem Eintrag je Zone (`## <Datum> — <Grund>`, dann
  `section:<Name>`). Eine erneut zurückgestellte Zone behält ihr Datum, ein Snapshot ohne
  die Option lässt den Eintrag fallen. Alle Prüfungen laufen, bevor etwas geschrieben
  wird.
- `zones` liest die Einträge aus dem Snapshot-Ordner, auch mit `--snapshot` für die
  Kit-Regeln, mit `--base` nicht; so rechnet `compare` weiter ohne Rückstellungen. Eine
  fehlende Zone mit Eintrag meldet es als `deferred`, vor jedem anderen Zustand, und legt
  den Eintrag nach `.zones/section/<Name>.deferred`. Eingesetzt wird sie nur mit ihrem
  Namen; steht ihr Text ohne Marker da, legt das Skript nur die Marker darum.
- Die Prüfungen von Grund und Blockname liegen in gemeinsamen Funktionen, die `defer`,
  `zones` und `--defer-zone` nutzen.
- MANIFEST § Base snapshot und § Seed sections, Kopf-Doku und Aufruf-Hilfe des Skripts,
  Version 3.23.0 mit CHANGELOG-Eintrag; Tests in den Gruppen `zones`, `global` und
  `hook`.

**Entscheidungen:**
- 2026-12-17 — In einer Datei ganz ohne Zonen-Marker lässt sich eine zurückgestellte Zone
  nur einsetzen, wo ihr Text wörtlich steht. Sonst lehnt `zones` mit dem Hinweis ab,
  zuerst die Marker zu setzen (A3 Schritt 4). Ohne diese Grenze hinge der Template-Text
  am Dateiende (EC-4).

**Abweichung vom Plan:** `snapshot` gibt zusätzlich je zurückgestellter Zone eine Zeile mit
Name und Datum aus, damit der Skill das gültige Datum zeigen kann.

**Funde:**
- Unabhängiges Review, zwei Befunde, beide am Code bestätigt und behoben: Die Tests „vor
  bare“ und „vor unmarked“ prüften nur den Vorrang vor `opted-out`; jetzt gibt es eigene
  Fälle mit einer Basis ohne die Zone und Gegenprobe. Die Meldung beim Einsetzen einer
  zurückgestellten Zone in einer Datei ohne Marker zählte `deferred` zu den einsetzbaren
  Zuständen; jetzt hat dieser Fall eine eigene Meldung.
- Gegenprobe mit zwei eingebauten Fehlern (Zustand `deferred` abgeschaltet, Datum nicht
  übernommen): beide entdeckt.
- Keine vorhandenen Fehler im berührten Code.

### F-075b — fertig 2026-12-17

**Umgesetzt:**
- `zones` setzt eine neue Zone nach ihrem nächsten Nachbarn im Render:
  - hinter die nächste Zone davor, die die Datei hat oder die mit eingesetzt wird,
    solange keine Überschrift der Datei dazwischen liegt;
  - sonst vor die erste Überschrift oder Zone, die ihr folgt und in der Datei steht;
  - sonst ans Ende.

  Überschriften zählen außerhalb von Zonen, Slot und Code-Blöcken. Rückwärts- und
  Vorwärtssuche sind eigene Funktionen.
- `zones --at NAME ZEILE`, beliebig oft: setzt eine Zone, die der Lauf einsetzt, vor die
  genannte Zeile, oder verschiebt eine Zone der Datei dorthin, unverändert oder mit der in
  diesem Lauf übernommenen Fassung. Zonen, deren Anker verschoben wird, gehen mit.
  Abgelehnt wird, bevor etwas geschrieben wird; die Liste steht in der Kopf-Doku.
- `zones` schreibt Ergebnis und Zeilen erst, wenn alle Prüfungen bestanden sind; eine
  Ablehnung lässt OUT leer.
- MANIFEST § Seed sections, Kopf-Doku und Aufruf-Hilfe, CHANGELOG; Tests in der Gruppe
  `zones`, darunter ein echter Render der Projekt-CLAUDE.md, dem `claude-graphiti` und
  `claude-startup` fehlen.

**Entscheidungen:**
- 2026-12-17 — Es zählt der nächste Nachbar (Entscheidung des Nutzers): Eine
  Vorgänger-Zone zählt nur, wenn keine Überschrift der Datei zwischen ihr und der neuen
  Zone liegt; nach vorn gilt die erste Überschrift oder Zone, die folgt. Nach dem Wortlaut
  von AC-7 wäre eine fehlende `claude-startup` hinter eine mit eingesetzte
  `claude-graphiti` unter den Titel geraten. AC-7 ist entsprechend präzisiert.
- 2026-12-17 — `--at` sagt nur, wohin. Welche Zonen übernommen werden, bestimmen wie
  bisher die Namen; eine fehlende Zone, die der Lauf nicht einsetzt, lehnt `--at` mit der
  Bitte ab, sie zu nennen.

**Abweichung vom Plan:** `zones` schreibt zuerst in seinen Arbeitsordner und erst am Ende
nach OUT, damit eine Ablehnung ohne Ausgabe bleibt (AC-8). Das gilt auch für die
bisherigen Ablehnungen.

**Funde:**
- Unabhängiges Review, sieben Befunde.
  - Vier Fehler, am Code bestätigt und mit Tests behoben: Eine vor den Slot gesetzte Zone
    ging verloren, wenn neue Fragmente den Platzhalter ersetzten. `--at` mitten in Text,
    der an Ort und Stelle Marker bekommt, ergab verschachtelte Marker (jetzt abgelehnt).
    `--at` änderte eine Datei mit `skip`-Zeile (jetzt abgelehnt). Die Vorwärtssuche nahm
    eine neue Zone nicht mit, wenn ihr Nachfolger verschoben wird.
  - Zwei Lesbarkeitsbefunde behoben: eigene Namen für die Option in awk; die Suchen als
    Funktionen statt sechs Ebenen Verschachtelung.
  - Einer verworfen: Die Abweichung von AC-7 ist die Entscheidung des Nutzers.
- Gegenprobe: vier eingebaute Fehler in der Platzierung und je einer zu den vier
  Korrekturen, alle entdeckt.
- AC-8 bleibt offen, bis F-075d den Skill-Teil baut (Stelle zeigen, auf Ansage anbieten).
  Der Skript-Teil ist in der Gruppe `zones` belegt.
- Keine vorhandenen Fehler im berührten Code.

### F-075c — fertig 2026-12-17

**Umgesetzt:**
- `core/CLAUDE.md`: Die Konventionen stehen in fünf Zonen hintereinander,
  `claude-conventions` (Überschrift und Languages-Block), `claude-git`, `claude-license`,
  `claude-toolchain` und `claude-privacy`. Dazugekommen sind nur Marker-Zeilen, der Text
  ist unverändert.
- MANIFEST § Seed sections: Das Inventar nennt die neuen Zonen. Eine Tabelle nennt, welche
  Zone von welchen Dateien abhängt (`claude-license`, `claude-toolchain`,
  `readme-getting-started`). Der Validator prüft, dass jede Zone darin im Inventar und
  jede Datei unter den Core-Dateien steht.
- choose-license, Schritt 4, arbeitet mit `claude-license` (über `/add-skill`).
- CHANGELOG mit `### Template`; Tests in den Gruppen `render` (fünf Zonen je Host) und
  `zones` (Teilung gegen eine Basis der alten Fassung, mit Override-Zeile, abgewählte alte
  Zone).

**Entscheidungen:**
- 2026-12-17 — Übernimmt ein bestehendes Projekt die Teilung, stehen zwischen den fünf
  Zonen Leerzeilen, die ein frisches Projekt nicht hat: `zones` setzt wie bisher vor jede
  eingesetzte Zone eine Leerzeile. Der Text ist derselbe; Markdown und der Vergleich mit
  dem Template zählen Leerzeilen nicht, deshalb bleibt die Logik für Leerzeilen, wie sie
  ist.

**Abweichung vom Plan:** keine.

**Funde:**
- Unabhängiges Review, vier Befunde, alle am Text bestätigt und behoben:
  - Der Verweis von choose-license auf die Teilung galt auch für eine abgewählte oder
    zurückgestellte `claude-license`.
  - Der Override-Fall prüfte nur eine der vier neuen Zonen.
  - Das Update-Fenster verschwieg die Leerzeilen.
  - Vorhandener Fehler: Ohne Antworten-Datei rief choose-license den Zonenabgleich ohne
    Render auf.
- Gegenproben: Die neue Render-Prüfung lehnt die alte Fassung des Templates ab. Der
  Validator meldet an einer Kopie des Repos eine unbekannte Zone und Datei, eine Zeile ohne
  Datei sowie eine fehlende und eine überzählige Zone im Inventar.
- Belegt, noch nicht abgehakt:
  - Der Skript-Teil von AC-2 (Gruppe `zones`, Fälle „split: …“).
  - Der Validator-Teil von AC-9 (die Gegenprobe oben).
  - Der Text von AC-12.
  - EC-6 (Fall „split: the new zones behind claude-startup“).

  Den Skill-Teil und den Probelauf bringt F-075d.

### F-075d — fertig 2026-12-17

**Umgesetzt:**
- update-conventions, A2 Schritt 7: „diesmal nicht“ mit Grund für jede fehlende Zone;
  der Zustand `deferred` mit einsetzen, weiter zurückstellen und abwählen; die Stelle
  einer neuen Zone aus dem Ergebnis zeigen, das kopiert würde, und auf Ansage mit `--at`
  setzen; die Teilung als ein Schritt, je nach Zustand der alten Zone; der Hinweis auf
  abhängige Zonen; der eigene Languages-Block. Schritt 6 nennt `deferred` und `--at`,
  Schritt 9 gibt die zurückgestellten Zonen mit `--defer-zone` an `snapshot`.
- A3 Schritt 4: der Ablauf in vier Schritten für Dateien ohne Marker. G3 und G6: dasselbe
  Zurückstellen für die Kit-Regeln.
- Agent deviation-analyst: `<Ziel>.deferred-zones` als Quelle „Rückstellung“.
  compare-template gibt ihm den Ordner schon mit.
- README (update-conventions), CHANGELOG mit einem Punkt unter `### Template` für die
  neue Datei in Projekten; über `/add-skill`.
- Probelauf mit dem Arbeitsstand des Plugins an Testkopien im Scratchpad, mit begrenzten
  Rechten: ein Projekt aus dem Template von 3.22.0 (Migration mit `unconfirmed` und
  `unmarked`, eigener deutscher Languages-Block, `mise.toml` diesmal nicht), ein zweiter
  Lauf mit `deferred`, `/choose-license`, `/compare-template`, ein Projekt mit
  Override-Zeile und Teil G mit Stellvertreter-Ordner.

**Entscheidungen:**
- 2026-12-17 — Zurückgestellt werden nur Zonen, die der Datei fehlen; „diesmal nicht“
  bei `differs` bleibt ohne Eintrag, weil `snapshot` eine Zone ablehnt, die in der Datei
  steht.
- 2026-12-17 — Eine Zone, die eingesetzt werden sollte, deren Kopieren ins Projekt aber
  abgelehnt wurde oder scheiterte, stellt Schritt 9 zurück, statt sie als abgewählt
  gelten zu lassen.

**Abweichung vom Plan:** Teil G zusätzlich mit einem Stellvertreter-Ordner geprobt, weil
AC-5 auch G3 nennt.

**Funde:**
- Probelauf: Für eine Zone, die angenommen, aber nicht ins Projekt kopiert wurde, fehlte
  eine Anweisung — behoben (Entscheidung oben). Was die begrenzten Rechte des
  Testaufbaus sperrten (Kopieren, Stempel, `just check`), meldete der Lauf als offen;
  das sind Grenzen des Testaufbaus.
- Unabhängiges Review, fünf Befunde, alle am Text bestätigt und behoben:
  - Die Stelle einer Zone, die das Skript nur per Name einsetzt, zeigte der Diff nicht.
  - Die Teilung setzte eine geänderte alte Zone voraus und verschwieg doppelte Zeilen,
    wenn die alte Zone „diesmal nicht“ bekommt.
  - G3 verlangte nicht überall einen Grund und bot bei `unmarked` kein „diesmal nicht“
    an.
  - G6 sagte nicht, wie ein Apostroph im Grund maskiert wird.
  - Vorhandener Fehler: Der Analyst prüfte bei einem unveränderten Fund ohne Grund nur
    neue Protokolle, nicht die Rückstellungen.

  Beim Nachprüfen mitbehoben: Schritt 9 und G6 hätten auch eine `differs`-Zone an
  `--defer-zone` gegeben.
