---
id: F-100
title: Doppellizenzen für Projekte unterstützen
type: feature
status: DONE
size: L
created: 2026-12-01
done: 2026-12-02
depends-on:
superseded-by:
---

# F-100 — Doppellizenzen für Projekte unterstützen

## Erfassung

**Problem:** Das Kit geht überall von einer Lizenz in einer Datei `LICENSE` aus. Ein
Projekt mit zwei Lizenzen zur Wahl, etwa `MIT OR Apache-2.0`, lässt sich zwar rendern,
aber seine Texte und Dateien passen nicht zusammen. Auch die Skills kennen nur eine
Lizenz.

**Ziel:** Als Nutzer möchte ich ein Projekt unter zwei Open-Source-Lizenzen zur Wahl
anbieten, damit andere die passende nehmen können und Lizenzdateien, Texte, Paketangaben
und Skills dazu stimmen.

**Stand heute** (mit `MIT OR Apache-2.0`):
- **Im Render geprüft:**
  - README und CONTRIBUTING nennen beide Lizenzen, verweisen aber auf eine `LICENSE`, in
    der nur der Apache-Text steht.
  - Das Python-Modul übernimmt den Ausdruck richtig in die `pyproject.toml`.
  - Gibt es statt `LICENSE` zwei Dateien, bietet die Zonen-Prüfung des Abgleichs keine
    neue `LICENSE` an.
- **Laut Skill-Text, nicht ausgeführt:**
  - `choose-license` bietet keine Doppellizenz an, und `go-public` verlangt eine
    `LICENSE`.
  - Muss `update-conventions` fehlende Antworten rekonstruieren, setzt es ohne `LICENSE`
    „TBD“. CONTRIBUTING würde dann sagen, dass noch keine Lizenz gewählt ist (dieser
    Text ist im Render geprüft).

**Lösungsskizze:**
- Doppellizenz ist genau `MIT OR Apache-2.0` oder `Apache-2.0 OR MIT`, für alle Module.
  Andere Ausdrücke behandelt der Render wie heute.
- Eine Datei je Lizenz und keine `LICENSE`: `LICENSE-MIT` und `LICENSE-APACHE`, wie bei
  serde, rust, anyhow und regex. Beide Texte liegen in der Vorlage, der Render legt sie
  an. Bei „TBD“ entsteht keine Lizenzdatei.
- Die Urheberzeile im MIT-Text heißt `Copyright (c) The <Projektname> contributors`, ohne
  Jahr und Personennamen.
- README und CONTRIBUTING verweisen auf beide Dateien. Sie sagen, dass Nutzer eine der
  beiden Lizenzen wählen können; laut CONTRIBUTING stehen Beiträge unter beiden.
- `pyproject.toml` bekommt `license-files`, auch bei nur einer Lizenz, weil die Vorlage
  bisher keine Lizenzdatei ins Python-Paket legt. Bei „TBD“ lässt der Render diese Zeile
  und `license` in `pyproject.toml` und `Cargo.toml` weg.
- Die `MODULE.md` von rust und ts-node nennt die Einträge, mit denen Cargo- und
  npm-Pakete beide Texte enthalten und keine fremden Dateien.
- Die Skills kennen beide Varianten:
  - `choose-license` bietet die Doppellizenz an, `new-project` übernimmt die Dateien aus
    dem Render.
  - `go-public` akzeptiert eine `LICENSE` oder beide Dateien.
  - `update-conventions` erkennt beide Dateien, setzt dann nicht „TBD“ und fragt bei
    unklaren Kombinationen nach.
- Ein Projekt kann auch später zwischen einer und zwei Lizenzen wechseln.
  - Vorhandene Lizenzdateien werden nur nach Rückfrage überschrieben oder gelöscht.
  - Haben auch andere beigetragen, weist `choose-license` darauf hin, dass eine Zustimmung
    nötig sein kann.
- Standard bleibt Apache-2.0. Für Rust-Bibliotheken, die veröffentlicht werden sollen,
  empfiehlt `choose-license` `MIT OR Apache-2.0`.
- Verworfen:
  - Bei einer Lizenz bleiben: Für ein eigenständiges Programm reicht das meist, für
    Bibliotheken fehlt die Wahl. Apache-2.0 allein ist zum Beispiel nicht mit GPLv2
    vereinbar.
  - Beliebige Lizenzpaare: mehr Regeln und Platzhalter, Texte aus dem Internet und noch
    kein zweiter echter Fall.
  - Von Hand je Projekt: Die Lücken in den Skills bleiben.
  - Beide Texte in einer `LICENSE`: weniger Umbau, weicht aber vom üblichen Aufbau ab.
  - In F-099 aufnehmen: Es betrifft alle Module.

**Grenzen:**
- Wer MIT wählt, bekommt nicht die ausdrückliche Patentlizenz von Apache-2.0.
- GitHub zeigt in seinem Lizenzfeld womöglich nur eine Lizenz an. So war es am
  2026-12-01 bei allen fünf geprüften Projekten (serde, rust, anyhow, regex, ripgrep).

**Nicht-Ziele:**
- Open Source plus kostenpflichtige Lizenz.
- Mehr als zwei Lizenzen und Kombinationen mit `AND`.
- Die Lizenzen der Abhängigkeiten: Sie prüft `license-policy.txt`, den Parser dafür
  ändert F-099.

**Abhängigkeiten:** keine. Beide ändern `choose-license`, deshalb kommt F-099 zuerst.
F-063 übernimmt bei Forks die Lizenz des Originals und kann die Erkennung nutzen.

**Noch zu analysieren (Websuche):**
- Wie das Template die zweite Datei erzeugt. Heute bringt der Core nur eine `LICENSE`
  mit dem Apache-Text mit.
- Welche Lizenzpaare erlaubt sind und wie die Dateien bei anderen Paaren heißen. ripgrep
  nutzt zum Beispiel `UNLICENSE` und `LICENSE-MIT`.
- Wie bestehende Projekte die Änderung bekommen. Der Abgleich ändert den Lizenzabschnitt
  der README nicht, weil er in keiner Zone steht.
- Ob Pakete beide Lizenzdateien enthalten (Cargo, npm, uv) und ob dafür Angaben in der
  Paketdatei nötig sind.
- Worauf `choose-license` bei einem Lizenzwechsel hinweist, wenn schon andere Personen
  zum Projekt beigetragen haben.

## Spezifikation

Grundlage sind der Code-Stand vom 2026-12-01 (nach F-099), eine Recherche in den
offiziellen Dokus und echte Pakete aus Wegwerf-Projekten:
- **Python:** Die Vorlage legt heute keine Lizenzdatei ins Paket, auch nicht bei einer
  Lizenz. Mit `license-files = ["LICENSE*"]` sind alle in Wheel und sdist. Passt keine
  Datei, bricht `uv build` ab.
- **npm und pnpm:** Ohne `files` sind beide Lizenzdateien im Paket. Mit `files` kommen nur
  `LICENSE` und `LICENSE.*` von selbst mit, `LICENSE-MIT` nicht. `LICENSE-*` als Muster
  nahm mit pnpm auch `license-policy.txt` mit.
- **Cargo:** Ohne `include` sind beide im Paket, mit `include` nur, wenn sie darin stehen.
  Ein Muster ohne `/` am Anfang gilt in jedem Ordner: `README.md` nahm auch
  `private/README.md` mit.
- **Jahr:** Keine Vorlagendatei nutzt heute `YEAR`, bestehende Projekte haben den Wert
  deshalb vielleicht nicht. Ein fehlender Wert lässt den Render abbrechen.

### Stories (nach Priorität)

1. Als Nutzer lege ich ein Projekt unter `MIT OR Apache-2.0` an, und Lizenzdateien, Texte
   und Paketangaben passen sofort zusammen.
2. Als Nutzer wechsle ich in einem bestehenden Projekt zwischen einer und zwei Lizenzen,
   ohne dass eine Datei ungefragt überschrieben oder gelöscht wird.
3. Als Nutzer liefern meine Pakete die Lizenztexte mit. Wo eine Dateiliste sie
   ausschließen kann, sagt mir die Moduldoku, was ich eintragen muss.
4. Als Nutzer mit offener Lizenz („TBD“) bekomme ich gültige Paketdateien, ohne dass ein
   Skill etwas von Hand entfernen muss.

### Regeln mit Beispielen

**R1 — Lizenzart.** Sie ergibt sich nur aus `LICENSE_SPDX`:
- **Doppellizenz:** genau `MIT OR Apache-2.0` oder `Apache-2.0 OR MIT`
- **Offen:** genau `TBD`
- **Eine Lizenz:** alles andere, auch ein fehlender Wert; das Verhalten bleibt wie heute.
  Dazu gehören auch `MIT or Apache-2.0`, `MIT AND Apache-2.0`, `MPL-2.0 OR MIT` und
  `MIT OR Apache-2.0 OR ISC`. Der Render lehnt sie nicht ab, damit bestehende Projekte
  sich weiter abgleichen lassen.

**R2 — Lizenzdateien.** Der Render legt an (alle `seed`):

| Lizenzart | Dateien |
|-----------|---------|
| Doppellizenz | `LICENSE-MIT` und `LICENSE-APACHE`, keine `LICENSE` |
| Eine Lizenz | `LICENSE` mit dem Apache-Text; bei einer anderen Lizenz ersetzt der Skill ihn wie heute |
| Offen | keine |

- `LICENSE-MIT` ist der offizielle Text mit der Zeile
  `Copyright (c) The <Projektname> contributors`, ohne Jahr und Personennamen.
- `LICENSE-APACHE` ist derselbe Text wie die Apache-`LICENSE` der Vorlage.
- Für ein Projekt nur unter MIT nimmt der Skill den MIT-Text der Vorlage mit derselben
  Zeile.

**R3 — Texte.** README und CONTRIBUTING passen zur Lizenzart:
- **Doppellizenz:** Beide verweisen auf beide Dateien und sagen, dass man eine der beiden
  Lizenzen wählen kann. CONTRIBUTING sagt, dass Beiträge unter beiden stehen, wenn nichts
  anderes ausdrücklich angegeben ist, ohne zusätzliche Bedingungen.
- **Eine Lizenz:** beide Texte wie heute.
- **Offen:** In der README steht „License: TBD“, CONTRIBUTING bleibt wie heute.

**R4 — Paketangaben.** Der Render schreibt bei einer Lizenz und bei der Doppellizenz
`license` in `pyproject.toml` und `Cargo.toml`, dazu in `pyproject.toml`
`license-files = ["LICENSE*"]`. Bei „TBD“ fehlen diese Zeilen. Dafür gibt es
`template:optional`-Blöcke auch als `#`-Kommentar, weil TOML keine HTML-Kommentare kennt.

**R5 — Wechsel.** `choose-license` nimmt die Lizenzdateien und Texte aus dem Render:
- Es legt fehlende Dateien an. Vorhandene überschreibt oder löscht es nur nach Rückfrage.
- Die Paketangaben passt es nach R4 an. Es ergänzt fehlende Felder, entfernt bei „TBD“
  auch `license-files` und prüft vorhandene Dateilisten (`files`, `include`).
- Haben laut Git auch andere zum Projekt beigetragen, weist es darauf hin, dass ihre
  Zustimmung oder die ihres Arbeitgebers nötig sein kann. Es nennt weder Namen noch
  E-Mail-Adressen, entscheidet die Rechtsfrage nicht und fragt, ob es weitermachen soll.

**R6 — Erkennung.** `update-conventions` leitet die Lizenz aus den Dateien ab:

| Gefunden | Ergebnis |
|----------|----------|
| `LICENSE-MIT` und `LICENSE-APACHE`, keine `LICENSE` | `MIT OR Apache-2.0` |
| nur `LICENSE` | Lizenz aus dem Text, wie heute |
| keine der drei | `TBD`, wie heute |
| nur eine der beiden Dateien oder sie zusammen mit `LICENSE` | nachfragen, nichts raten |

### Abnahmekriterien

- [x] AC-1 — Gegeben eine Doppellizenz in einer der beiden Reihenfolgen, wenn man mit
  `--seeds` rendert, dann entstehen für jedes volle Modul auf `github`, `azure` und `git`
  die Dateien nach R2. Das gelingt auch ohne `YEAR` in den Antworten. Negativ: Bei „TBD“
  entsteht keine Lizenzdatei. Alle Gegenbeispiele aus R1 ergeben genau eine `LICENSE`.
  — belegt: Skript-Tests in `render.sh` („dual license: …“ für fünf Module auf drei
  Hosts, „dual license reversed: …“, „TBD license: …“, „one license …: only LICENSE“,
  „the test answers have no YEAR“); `just check`.
- [x] AC-2 — Gegeben diese Antworten, wenn man README und CONTRIBUTING liest, dann passen
  sie zu R3, und jede verlinkte oder genannte Lizenzdatei gibt es. Negativ: Bei einer
  Lizenz sind beide Byte für Byte wie vorher. Es bleibt keine Blockmarke übrig.
  — belegt: Skript-Tests in `render.sh` („… the texts name …“, „README line“, „license
  sentence“, „no block markers left“); Vergleich mit dem Render von 3.9.0 und dem Stand
  vor F-100a (siehe Verlauf F-100a).
- [x] AC-3 — Gegeben die Vorlage, wenn man ihre Lizenztexte mit den offiziellen vergleicht,
  dann stimmt der MIT-Text bis auf die Urheberzeile überein und der Apache-Text ganz.
  Einrückung und Zeilenumbrüche zählen dabei nicht. `LICENSE-APACHE` ist gleich der
  Apache-`LICENSE`. Negativ: Kein Lizenztext enthält einen Personennamen oder einen
  offenen Platzhalter. — belegt: Vergleich mit der Lizenz-Schnittstelle von GitHub (siehe
  Verlauf F-100d); Skript-Tests in `render.sh` („LICENSE-APACHE is the Apache LICENSE“,
  „copyright line“, „no owner in the license files“, „no placeholder left“).
- [x] AC-4 — Gegeben die Module python und rust, wenn man mit einer Lizenz, mit der
  Doppellizenz und mit „TBD“ rendert, dann passen die Paketangaben zu R4. In allen drei
  Fällen ist `just check` grün, und `uv build` läuft. Negativ: Bei „TBD“ fehlen `license`
  und `license-files`. Sonst ändert sich `pyproject.toml` nur um die Zeile
  `license-files`, und `Cargo.toml` bleibt gleich. — belegt: Skript-Tests in `render.sh`
  (Lizenzfelder je Lizenzart); sechs erzeugte Projekte mit `just check`, die drei
  Python-Projekte auch mit `uv build`, und der Vergleich mit dem Render vor F-100 (siehe
  Verlauf F-100d).
- [x] AC-5 — Gegeben echte Pakete eines Projekts mit Doppellizenz, dann enthalten Wheel,
  sdist und das Cargo-Paket beide Texte, npm- und pnpm-Pakete ebenso. Das gilt bei Cargo,
  npm und pnpm auch mit den Dateilisten aus der `MODULE.md`. Mit einer Lizenz enthalten
  Wheel und sdist die `LICENSE`. Negativ: Mit diesen Listen fehlen `private/README.md` und
  `license-policy.txt`. — belegt: `uv build`, `cargo package --list`, `npm pack` und
  `pnpm pack` mit gelistetem Inhalt (siehe Verlauf F-100d).
- [x] AC-6 — Gegeben `choose-license`, wenn man den Skill liest, dann bietet er
  `MIT OR Apache-2.0` an, empfiehlt es für Rust-Bibliotheken zum Veröffentlichen und folgt
  R5. Standard bleibt Apache-2.0. Negativ: Bei einem anderen Paar sagt er, dass das Kit
  es nicht unterstützt, und bietet unterstützte Lizenzen an. Er überschreibt oder löscht
  keine Lizenzdatei ohne Rückfrage. — belegt: `choose-license` § 2 (Empfehlung, Absatz
  „Doppellizenz“) und § 3 Schritte 1 bis 6 gegen R5 gelesen; `just check`.
- [x] AC-7 — Gegeben `new-project` und `choose-stack`, wenn man sie liest, dann übernehmen
  sie Lizenzdateien (`new-project`) und Paketangaben aus dem Render. `new-project` setzt
  nur bei einer anderen einzelnen Lizenz als Apache-2.0 selbst einen Text ein. Negativ:
  Keiner der beiden Skills entfernt bei „TBD“ Dateien oder Felder von Hand. — belegt:
  `new-project` § 4b Schritte 2 und 3 und `choose-stack` Modus B Schritt 2 gelesen; die
  Suche über alle Skills findet keine Anweisung mehr, bei „TBD“ etwas zu entfernen;
  `just check`.
- [x] AC-8 — Gegeben `go-public` und `update-conventions`, wenn man sie liest, dann
  verlangt `go-public` die Dateien nach R2, und `update-conventions` folgt R6. Passen
  Antworten und Dateien nicht zusammen, meldet es das, bevor es CONTRIBUTING übernimmt,
  und bietet `choose-license` an. Negativ: Zwei vorhandene Lizenzdateien führen nie zu
  „TBD“, und bei „TBD“ bleibt der Wechsel auf öffentlich gesperrt. — belegt: `go-public`
  Schritt 3 und `update-conventions` A2 Schritt 2 (Abschnitt „Lizenz“) und A3 Schritt 1
  gegen R2 und R6 gelesen; `just check`.
- [x] AC-9 — Gegeben Projekte vom Stand 3.9.0 mit einer Lizenz, mit „TBD“, mit
  `MIT OR Apache-2.0` und nur einer `LICENSE` sowie mit `MPL-2.0 OR MIT`, wenn man sie
  abgleicht, dann gibt es keinen Konflikt und keinen Abbruch, auch ohne `YEAR`. Beim
  Projekt mit Doppellizenz ändert sich CONTRIBUTING nach R3. Negativ: Bei den anderen
  bleibt CONTRIBUTING gleich. Der Abgleich verändert weder Lizenz- noch Paketdateien.
  — belegt: `merge` und `zones` mit vier Projekten vom Stand 3.9.0 ohne `YEAR` (siehe
  Verlauf F-100d).
- [x] AC-10 — Gegeben das Kit, wenn `just check-all` läuft, dann ist es grün. Der Validator
  prüft auch `#`-Blockmarken: ob ihr Name im MANIFEST steht und ob sie paarweise sind.
  MANIFEST, README, Skill-Übersicht und die `MODULE.md` von python, rust und ts-node sind
  angepasst. Der CHANGELOG hat `### Template` mit den Schritten für bestehende Projekte.
  Negativ: Eine unbekannte oder eine nicht geschlossene `#`-Marke ist ein Fund.
  — belegt: `just check-all` (6.111 Skript-Tests) und
  `just version-rule --since origin/main`; Gegenproben des Validators (siehe Verlauf
  F-100b und F-100d); Dateien in F-100a bis F-100c angepasst.

### Randfälle

**Daten**
- EC-1 — Reihenfolge `Apache-2.0 OR MIT` → gleiche Dateien; `LICENSE_SPDX` und die
  Paketangaben behalten die gewählte Schreibweise.
- EC-2 — Mehrere Leerzeichen oder kleingeschriebenes `or` in `LICENSE_SPDX` → gilt als eine
  Lizenz wie heute; die Skills schreiben immer die Form aus R1.
- EC-3 — Das Projekt heißt später anders → Die Urheberzeile bleibt, weil die Datei `seed`
  ist.

**Zustände**
- EC-4 — Wechsel von einer Lizenz zur Doppellizenz → Beide Dateien entstehen, `LICENSE`
  wird nur nach Rückfrage gelöscht. Bleibt sie, sagt der Skill, dass drei Lizenzdateien
  verwirren und auch ins Python-Paket kommen.
- EC-5 — Wechsel zurück zu einer Lizenz → `LICENSE` entsteht, die beiden anderen werden nur
  nach Rückfrage gelöscht.
- EC-6 — Von „TBD“ zu einer Lizenz oder zur Doppellizenz → Dateien, README, CONTRIBUTING
  und Paketangaben kommen dazu.
- EC-7 — Eine Lizenzdatei gibt es schon mit eigenem Text (etwa anderer Urheberzeile) → Der
  Skill zeigt den Unterschied und behält sie, solange der Nutzer nicht zustimmt.

**Fehler**
- EC-8 — Antworten und Dateien passen nicht zusammen → `update-conventions` fragt nach und
  rät nichts; `go-public` stoppt.
- EC-9 — `license-files` ist gesetzt, aber es gibt keine `LICENSE*` → `uv build` bricht ab.
  Vom Kit kommt dieser Zustand nicht; der CHANGELOG nennt die Zeile nur für Projekte mit
  Lizenzdatei.

**Sicherheit und Datenschutz**
- EC-10 — Personendaten → Keine Lizenzdatei und keine Antwort enthält einen Personennamen,
  auch nicht aus den Git-Einstellungen. Der Hinweis auf andere Beitragende nennt nur ihre
  Anzahl.
- EC-11 — Dateilisten für Pakete → Die Vorschläge in `MODULE.md` beginnen bei Cargo mit `/`
  und nennen bei npm die genauen Dateinamen, damit keine fremden Dateien mitkommen.

**Migration**
- EC-12 — Bestehendes Python-Projekt → `pyproject.toml` ist `seed` und bleibt gleich. Der
  CHANGELOG nennt die Zeile zum Nachtragen.
- EC-13 — Bestehendes Projekt mit Doppellizenz und nur einer `LICENSE` → Der Abgleich
  meldet das vor der Übernahme von CONTRIBUTING; die Dateien legt `choose-license` an.
- EC-14 — Antworten ohne `YEAR` → Der Render läuft, weil der MIT-Text kein Jahr braucht.
- EC-15 — Ein Projekt gleicht mit `OPTIONAL=license-dual` ab → Der Render lehnt das ab wie
  heute `license` und `license-tbd`, weil er die Lizenzblöcke ableitet.

### Nicht-Ziele

- Andere Lizenzpaare, `AND`-Kombinationen, mehr als zwei Lizenzen und kostenpflichtige
  Zweitlizenzen.
- Eine eigene Urheberzeile je Projekt als Frage oder Einstellung; sie lässt sich in der
  Datei ändern.
- Vereinbarungen mit Beitragenden (CLA), NOTICE-Dateien und Rechtsberatung.
- Vorhandene Lizenz- oder Paketdateien in bestehenden Projekten automatisch ändern.
- Die Lizenzanzeige von GitHub beeinflussen.
- Forks (→ F-063); dort kommt die Lizenz aus dem Original.
- Die Lizenzprüfung der Abhängigkeiten (F-099).

### Tests

- AC-1, AC-2 → Skript-Tests in `render.sh`: beide Reihenfolgen, alle Lizenzarten und
  Gegenbeispiele aus R1, Antworten ohne `YEAR`, jedes volle Modul und jeder Host. Dazu ein
  Vergleich mit dem Render von 3.9.0 bei einer Lizenz.
- AC-3 → Skript-Test: `LICENSE-APACHE` ist gleich der Apache-`LICENSE`, die Urheberzeile
  stimmt und es gibt keine offenen Platzhalter. Dazu manuell: Vergleich mit den
  offiziellen Texten aus der Lizenz-Schnittstelle von GitHub.
- AC-4 → Skript-Tests für die Felder. Dazu ein Durchlauf mit echten Werkzeugen in allen
  drei Lizenzarten und ein Vergleich mit dem bisherigen Render.
- AC-5 → manuell: `uv build`, `cargo package --list`, `npm pack` und `pnpm pack`, ohne und
  mit den Dateilisten aus der `MODULE.md`; der Inhalt der Pakete wird gelistet.
- AC-6, AC-7, AC-8 → Check: Skill-Texte gegen R5 und R6 lesen, dazu der Validator. Den
  Wechsel zwischen den Lizenzarten spiele ich mit den Skript-Befehlen aus `choose-license`
  durch. Einen eigenen Skill-Lauf gibt es nicht, der erste ist das neue Rust-Projekt.
- AC-9 → Durchlauf mit `merge` gegen den Stand 3.9.0 in den vier Fällen.
- AC-10 → Check: `just check-all`, `just version-rule` und Gegenproben des Validators mit
  einer unbekannten und einer nicht geschlossenen `#`-Marke.

### Einbettung

- **Core:** neu `LICENSE-MIT`; README, CONTRIBUTING und die Skill-Übersicht in
  `HOW-TO-CODE-WITH-CLAUDE.md`.
- **MANIFEST:** die Lizenzdateien mit einer Bedingung (`license:single`, `license:dual`),
  die Lizenzblöcke und die Marken als `#`-Kommentar. `license` gilt für jede gewählte
  Lizenz, neu sind `license-single` und `license-dual`, und `license-tbd` bleibt.
- **Skripte und Tests:** `template-sync.sh` (Lizenzart, Bedingung, `#`-Marken), Validator
  (`#`-Marken) und Skript-Tests.
- **Module:** `pyproject.toml` und `Cargo.toml.tmpl` mit Blöcken; die `MODULE.md` von
  python, rust und ts-node mit den Dateilisten.
- **Skills** (über `/add-skill`): `choose-license`, `new-project`, `choose-stack`,
  `go-public` und `update-conventions`.
- **Doku und Version:** README und CHANGELOG. Die Version bleibt 3.10.0, weil sie noch
  nicht veröffentlicht ist.
- **Bestehende Projekte:** Mit einer Lizenz oder „TBD“ kommt von F-100 nur die
  Skill-Übersicht an. Mit Doppellizenz ändert sich auch CONTRIBUTING.
- **Rückweg:** `choose-license` wechselt jederzeit zurück (EC-5). Hat das Projekt schon
  Nutzer, kann ein Lizenzwechsel rechtliche Folgen haben.
- **Andere Features:** F-063 kann die Erkennung aus R6 nutzen. Neue Aufgaben entstehen
  nicht.
- **Ziele:** F-100 dient dem Ziel, Projekte mit einem Befehl aufzusetzen, und widerspricht
  keinem Nicht-Ziel. Das Kit hat keine ADRs.

### Offene Fragen

Keine.

### Entscheidungen

- 2026-12-01 — Nur MIT und Apache-2.0 statt beliebiger Paare wie bei der Aufnahme. Grund:
  Beide Texte liegen fest in der Vorlage, Dateinamen und Render sind vollständig testbar,
  und es gibt noch keinen zweiten echten Fall. Verworfen: beliebige Paare (Namensregel,
  mehr Platzhalter, Texte aus dem Internet). Entscheidung des Nutzers nach Empfehlung.
- 2026-12-01 — Die fehlenden Lizenzdateien in Python-Paketen werden hier behoben, auch bei
  nur einer Lizenz. Entscheidung des Nutzers.
- 2026-12-01 — Urheberzeile mit Projektname und „contributors“. Zuletzt empfohlen war eine
  Frage je Projekt mit dem GitHub-Namen als Vorschlag, weil der Nutzer zunächst als
  Rechteinhaber genannt sein wollte. Entschieden: die neutrale Zeile, weil der Klarname
  nicht erscheinen soll, später andere mitarbeiten können und KI am Code beteiligt ist.
  Verworfen: immer der GitHub-Name (fehlt auf `azure` und `git`) und keine Zeile (der
  MIT-Text verweist auf sie).
- 2026-12-01 — Die Urheberzeile hat kein Jahr. Grund: Um die Rechte zu behalten, ist die
  Zeile laut Linux Foundation nicht nötig. Für Projekte mit vielen Beitragenden nennt sie
  Formen ohne Jahr, und auch die Zeile von Rust hat keins. Ein automatisch gesetztes Jahr
  wäre das der Anlage und nicht unbedingt das der ersten Veröffentlichung. Nachteil: Im
  US-Recht gehört dieses Jahr zur vorgesehenen Form des Hinweises. Ohne Jahr kann ein
  Vorteil vor Gericht entfallen. Verworfen: das Jahr eintragen, wenn es in den Antworten
  steht. Ein fehlendes `YEAR` ließe sich so abfangen, aber das Jahr könnte falsch sein.
- 2026-12-01 — Bei „TBD“ lässt der Render die Lizenzzeilen weg, statt sie per
  Skill-Anweisung zu entfernen. Grund: `choose-stack` fehlte diese Anweisung bis F-099d.
  Im Render gibt es nur eine Regel, und sie ist testbar.
- 2026-12-01 — Andere Ausdrücke lehnt der Render nicht ab (R1). Grund: Bestehende Projekte
  ließen sich sonst nicht mehr abgleichen.

## Plan

**Größe:** L. Die Änderungen betreffen die Vorlage für alle Projekte, fünf Skills und mehr
als 15 Dateien. Einen Spike braucht es nicht, weil die Pakettests für die Spezifikation
die größte Unsicherheit geklärt haben.

**Ansatz:** Zuerst lernt der Render die drei Lizenzarten, danach die Paketangaben. Dann
folgen die Skills, die sich darauf verlassen, und am Ende der Durchlauf. Jeder Teilschritt
läuft für sich, hat einen eigenen Commit und endet mit grünem `just check`. Alle teilen
sich mit F-099 die unveröffentlichte Version 3.10.0. Die Commits bleiben bis zum Release
lokal; der Release gehört nicht zu F-100.

Verworfen:
- Die Skills legen die Lizenzdateien an: Das lässt sich nicht automatisch testen, und der
  MIT-Text müsste aus dem Internet kommen.
- Der Render löscht bei „TBD“ die Zeilen nach einem Textmuster: In der Vorlage wäre das
  nicht zu sehen. Blockmarken zeigen dort, welche Zeilen wegfallen.
- Eine eigene Vorlagendatei `LICENSE-APACHE`: Zwei Kopien desselben Textes könnten
  auseinanderlaufen. Stattdessen hat `core/LICENSE` im MANIFEST zwei Ziele, wie schon die
  Vorlage für Pull Requests.

### F-100a — Lizenzarten, Dateien und Texte im Render

- `template-sync.sh` leitet die Lizenzart nach R1 ab. Die Core-Tabelle im MANIFEST bekommt
  die Bedingungen `license:single` und `license:dual`. `core/LICENSE` wird damit zu
  `LICENSE` oder `LICENSE-APACHE`, das neue `core/LICENSE-MIT` zu `LICENSE-MIT`. Bei „TBD“
  trifft keine der Bedingungen zu.
- Die Blöcke: `license` gilt für jede gewählte Lizenz, neu sind `license-single` und
  `license-dual`, `license-tbd` bleibt. In `OPTIONAL` lehnt der Render alle vier ab, weil
  er sie ableitet.
- README und CONTRIBUTING bekommen die Texte nach R3. Das MANIFEST beschreibt
  Lizenzarten, Bedingungen und Blöcke.
- Tests: alle Lizenzarten und Gegenbeispiele aus R1, beide Reihenfolgen, ohne `YEAR`,
  jedes volle Modul und jeder Host. Sie prüfen auch die Urheberzeile, offene Platzhalter
  und Blockmarken, dass die Verweise auf vorhandene Dateien zeigen und dass
  `LICENSE-APACHE` der Apache-`LICENSE` gleicht. Bei einer Lizenz bleiben README und
  CONTRIBUTING Byte für Byte wie in 3.9.0 (manueller Vergleich).
- CHANGELOG mit `### Template`.
- Erfüllt AC-1, AC-2 und die Skript-Tests von AC-3.

### F-100b — Paketangaben und Dateilisten

- `template-sync.sh` erkennt Blockmarken auch als `#`-Kommentar auf einer eigenen Zeile.
  Der Validator prüft deren Namen gegen das MANIFEST. Ob die Blöcke paarweise und nicht
  verschachtelt sind, prüft er künftig auch bei HTML-Marken; das merkt heute erst der
  Render.
- `pyproject.toml` und `Cargo.toml.tmpl` bekommen einen Block `license` um ihre
  Lizenzzeilen, `pyproject.toml` dazu `license-files = ["LICENSE*"]`.
- Die `MODULE.md`:
  - python nennt `license-files` und „TBD“.
  - rust nennt eine `include`-Liste mit `/` am Anfang jedes Eintrags und mit `/LICENSE*`.
  - ts-node nennt die genauen Dateinamen für `files`.
- Tests: die Felder bei einer Lizenz, der Doppellizenz und „TBD“ und keine Marke im
  Ergebnis.
- MANIFEST und CHANGELOG mit der Zeile zum Nachtragen für bestehende Python-Projekte.
- Erfüllt die Skript-Tests von AC-4 und den Validator-Teil von AC-10.

### F-100c — Skills und Doku

- Über `/add-skill`:
  - `choose-license` bietet die Doppellizenz an und folgt R5, auch mit dem Hinweis auf
    andere Beitragende. Andere Paare nennt es nicht unterstützt. Für ein Projekt nur
    unter MIT nimmt es den Text der Vorlage.
  - `new-project` übernimmt Dateien und Angaben aus dem Render. Nur bei einer anderen
    einzelnen Lizenz als Apache-2.0 setzt es selbst einen Text ein, bei MIT den der
    Vorlage. Die Schritte für „TBD“ von Hand fallen weg.
  - `choose-stack` verliert die Anweisung zu „TBD“.
  - `go-public` verlangt die Dateien nach R2, `update-conventions` folgt R6 und meldet
    Unstimmigkeiten, bevor es CONTRIBUTING übernimmt.
- README, die Skill-Übersicht in `HOW-TO-CODE-WITH-CLAUDE.md`, die Hinweise zu „TBD“ in
  der `MODULE.md` von python und rust und der CHANGELOG ziehen nach.
- Erfüllt AC-6, AC-7 und AC-8.

### F-100d — Durchlauf

- Die Lizenztexte mit den offiziellen vergleichen (AC-3).
- Python und Rust in allen drei Lizenzarten: `just check`, bei Python auch `uv build`; dazu
  der Vergleich mit dem bisherigen Render (AC-4).
- Echte Pakete mit uv, Cargo, npm und pnpm, ohne und mit den Dateilisten aus der
  `MODULE.md`; der Inhalt wird gelistet (AC-5).
- Den Wechsel zwischen den Lizenzarten mit den Skript-Befehlen aus `choose-license`
  durchspielen, auch EC-4 bis EC-7.
- Vier Projekte vom Stand 3.9.0 mit `merge` abgleichen, auch ohne `YEAR` (AC-9).
- `just check-all`, `just version-rule` und die Gegenproben des Validators (AC-10).
- Fehler aus dem Durchlauf werden hier behoben.
- Erfüllt AC-5, AC-9 und AC-10 und schließt AC-3 und AC-4 ab.

**Erkennung (Schritt 2a):** entfällt. Es kommen keine Sprachen, Frameworks oder Werkzeuge
dazu.

**Neue Abhängigkeiten, Endpunkte und Konfiguration:** keine. Auch die Antworten eines
Projekts bekommen keinen neuen Schlüssel.

## Verlauf

### F-100a — fertig 2026-12-02

**Umgesetzt:**

- `template-sync.sh render` leitet die Lizenzart aus `LICENSE_SPDX` ab (R1) und behält
  danach die Blöcke `license` und `license-single` oder `license-dual`, bei „TBD“
  `license-tbd`. `core_rows` liest die neue Bedingung `license:KIND` aus der
  Core-Tabelle, und die Render-Schleife überspringt Zeilen einer anderen Lizenzart. Eine
  unbekannte Bedingung stoppt den Render, auch ohne `--seeds`.
- Vorlage: neues `core/LICENSE-MIT` mit dem offiziellen Text von GitHub, nur die
  Urheberzeile ist anders. `core/LICENSE` hat im MANIFEST zwei Ziele, `LICENSE`
  (`license:single`) und `LICENSE-APACHE` (`license:dual`). README und CONTRIBUTING haben
  je einen Block für eine Lizenz, die Doppellizenz und „TBD“. Der Satz zu Beiträgen folgt
  der Formulierung, die in Rust-Projekten üblich ist. Das MANIFEST beschreibt Lizenzart,
  Bedingungen und Blöcke, der CHANGELOG hat `### Template`.
- Tests in `render.sh` (`run_license_kind_cases`): die Doppellizenz für jedes volle Modul
  auf jedem Host mit abwechselnder Schreibweise und einmal umgekehrt verglichen. Eine
  Lizenz und „TBD“ prüfen sie mit jedem vollen Modul und auf jedem Host, dazu sechs
  Gegenbeispiele, einen fehlenden Wert, die vier Blöcke in `OPTIONAL` und eine unbekannte
  Bedingung. Sie prüfen auch, dass jede genannte Lizenzdatei existiert. 630 Prüfungen
  mehr, zusammen 6.036; die Gruppe `render` läuft etwa doppelt so lange.
- Belege über die Tests hinaus:
  - Bei einer Lizenz sind README und CONTRIBUTING Byte für Byte wie im Render von 3.9.0
    (vier Module, drei Hosts, sechs Werte). Rust gibt es in 3.9.0 nicht; gegen den Stand
    vor F-100a ist der ganze Render bei einer Lizenz für alle fünf Module gleich. Bei
    „TBD“ fehlt nur `LICENSE`, und die README sagt „License: TBD“.
  - Sieben absichtlich eingebaute Fehler fanden die Tests alle, zum Beispiel nur eine
    Schreibweise der Doppellizenz oder ein fehlender Filter für die Lizenzdateien.
  - Vergleich mit der Lizenz-Schnittstelle von GitHub: Der Apache-Text ist gleich,
    Leerraum nicht gezählt, der MIT-Text weicht nur in der Urheberzeile ab. F-100d nimmt
    das als Beleg für AC-3.

**Entscheidungen:**

- In `OPTIONAL` lehnt der Render jeden Namen ab, der mit `license-` beginnt, wie bei
  `host-`.
- Der Block `license` steht erst ab F-100b in der Liste „used“ des MANIFEST. Der
  Validator erlaubt dort nur Blöcke, die eine Vorlagendatei nutzt, und vor
  `pyproject.toml` und `Cargo.toml` nutzt ihn keine.
- Auf Nachfrage des Nutzers bestätigt: Die Lizenztexte bleiben in der Vorlage und werden
  nicht bei jedem Anlegen geladen. Zu einer SPDX-Id gehört ein fester Text, und der
  Render bleibt so offline und testbar.

**Abweichung vom Plan:** keine.

**Funde:**

- Unabhängiges Review mit zwei Befunden, beide am Code bestätigt und behoben:
  - Der CHANGELOG versprach Tests für jede Lizenzart mit jedem Modul auf jedem Host,
    geprüft war das nur für die Doppellizenz. Jetzt kommt jede Lizenzart mit jedem vollen
    Modul und auf jedem Host vor, auch ts-node mit einer Lizenz und „TBD“ mit allen fünf
    Modulen, und der Satz sagt genau das. Alle Kombinationen hat nur die Doppellizenz;
    bei einer Lizenz und „TBD“ deckt sie der Vergleich mit dem Stand vor F-100a ab.
  - Eine Leerzeile mitten in der Liste unter `### Template` machte daraus eine lockere
    Liste mit Absatzabstand. Sie ist entfernt.

### F-100b — fertig 2026-12-02

**Umgesetzt:**

- `finalize` in `template-sync.sh` erkennt Blockmarken auch als `#`-Kommentar auf einer
  eigenen Zeile. Beide Schreibweisen laufen durch denselben Zweig. Ein Block, der nicht
  schließt oder in einem anderen öffnet, stoppt den Render wie bisher.
- `pyproject.toml` und `Cargo.toml.tmpl` haben einen Block `license` um ihre
  Lizenzzeilen, `pyproject.toml` dazu `license-files = ["LICENSE*"]`. Das MANIFEST nennt
  die `#`-Form, und `license` steht in der Liste „used“.
- Der Validator liest die Marken beider Schreibweisen zeilenweise (`optional_markers`).
  `check_optional_pairs` prüft, dass jede allein auf ihrer Zeile steht und einen
  gültigen Namen hat und dass die Blöcke geschlossen und nicht verschachtelt sind. Die
  globalen Kit-Regeln nutzen dieselbe Prüfung, dort zählt nur die HTML-Form.
- `MODULE.md`: python erklärt `license-files` und „TBD“, rust nennt
  `include = ["/src/**", "/README.md", "/LICENSE*"]`, ts-node die genauen Dateinamen für
  `files`. Der CHANGELOG nennt die Zeile, die bestehende Python-Projekte mit
  Lizenzdatei nachtragen.
- Tests in `render.sh`: die Felder bei einer Lizenz, der Doppellizenz und „TBD“ für
  python und rust, die `#`-Marken in den Quellen und keine im Ergebnis, ein nicht
  geschlossener und ein verschachtelter `#`-Block. `filled_plainly` lässt die
  Markenzeilen der Quelle weg und vergleicht sonst weiter Byte für Byte. 75 Prüfungen
  mehr, zusammen 6.111.
- Belege über die Tests hinaus:
  - Gegen den Stand nach F-100a (fünf Module, drei Hosts, sechs Werte) unterscheidet sich
    der Render nur so: `license-files` in `pyproject.toml` bei gewählter Lizenz, und bei
    „TBD“ fehlt `license = "TBD"` in `pyproject.toml` und `Cargo.toml`.
  - `tomllib` liest die Paketdateien von python und rust in allen drei Lizenzarten.
  - Elf Gegenproben des Validators in Wegwerf-Kopien ergeben je einen Fund, darunter
    eine unbekannte und eine nicht geschlossene `#`-Marke (AC-10).
  - Drei absichtlich eingebaute Fehler fanden die Tests: der Render ohne `#`-Form,
    `license-files` fehlt, `Cargo.toml.tmpl` ohne Block.

**Entscheidungen:**

- Der Kommentar zu `include` in `Cargo.toml.tmpl` bleibt, damit `Cargo.toml` bei
  gewählter Lizenz gleich bleibt (AC-4). Die genaue Liste steht in der `MODULE.md`.
- In den globalen Kit-Regeln ist eine `#`-Marke ein Fund, weil `render-global` dort die
  Blocknamen nur in der HTML-Form prüft.

**Abweichung vom Plan:** Die Hinweise zu „TBD“ in der `MODULE.md` von python und rust
sind schon hier angepasst statt in F-100c, weil sich das Verhalten mit diesem Schritt
ändert.

**Funde:**

- Unabhängiges Review mit zwei Befunden, beide am Code bestätigt und behoben:
  - Eine HTML-Marke mit ungültigem Namen, etwa `Graphiti` oder `-x`, meldete der
    Validator nicht, eine `#`-Marke schon. Diese Lücke bestand bei HTML-Marken schon
    vor F-100b. Jetzt gilt für beide Formen dieselbe Regel: Eine Marke mit gültigem
    Namen irgendwo in einer anderen Zeile ist ein Fund, ebenso eine Zeile, die wie eine
    Marke beginnt, aber einen ungültigen Namen hat.
  - Der Kommentar zu den Ausdrücken versprach eine Suche in der ganzen Zeile, der
    `#`-Ausdruck prüfte nur den Zeilenanfang. Eine `#`-Marke hinter einem Wert ist jetzt
    auch ein Fund, und der Kommentar beschreibt die Ausdrücke genau.
- AC-4 und AC-10 bleiben offen: `just check` und `uv build` in erzeugten Projekten folgen
  in F-100d, README und Skill-Übersicht in F-100c.

### F-100c — fertig 2026-12-02

**Umgesetzt:**

- `choose-license` bietet `MIT OR Apache-2.0` an und empfiehlt sie für Rust-Bibliotheken
  zum Veröffentlichen; andere Paare nennt er nicht unterstützt. Im Bestandsprojekt (§ 3)
  zählt er zuerst die anderen Autoren-Adressen, rendert mit der neuen Lizenz in ein
  Temp-Verzeichnis und gleicht dann Lizenzdateien, README-Abschnitt, die Zone
  `claude-conventions` der Projekt-CLAUDE.md, Paketangaben und die managed Dateien ab.
  Lizenzdateien legt er an, überschreibt oder löscht sie aber nur nach Rückfrage. Bei
  MIT nimmt er den MIT-Text der Vorlage. Die Antworten-Datei schreibt er erst nach der
  Bestätigung, bis dahin rechnet er mit einer Kopie in `<tmp>`.
- `new-project` übernimmt Lizenzdateien, Texte und Paketangaben aus dem Render. Einen
  eigenen Text setzt er nur bei einer anderen einzelnen Lizenz als Apache-2.0 ein. Die
  Schritte für „TBD“ von Hand und die Anweisung in `choose-stack` sind weg.
- `go-public` verlangt die Lizenzdateien nach R2 und stoppt, wenn sie fehlen oder nicht
  zu den Antworten passen.
- `update-conventions` erkennt die Lizenz nach der Tabelle aus R6, auch beim Anlegen der
  Antworten (A3). Passen Antworten und Dateien nicht zusammen, meldet er das vor dem
  Merge und bietet `choose-license` an. Lizenzdateien legt er nie an.
- README mit dem Absatz „Lizenz des Projekts“ und der Zeile für `choose-license`,
  Skill-Übersicht in `HOW-TO-CODE-WITH-CLAUDE.md`. Im CHANGELOG ersetzen die Punkte zu den
  Skills die beiden aus F-099d zu `choose-license` und `choose-stack`.

**Entscheidungen:**

- Ohne Antworten-Datei rendert `choose-license` nicht, weil der Render sonst an fehlenden
  Werten abbricht. Die Texte kommen dann direkt aus der Vorlage, mit gefüllten
  Platzhaltern.
- Hat der kanonische Text einer anderen einzelnen Lizenz eine Urheberzeile mit
  Platzhaltern (etwa BSD oder ISC), setzen `choose-license` und `new-project` dort wie
  bei MIT `The <Projektname> contributors` ein.
- Adressen mit `[bot]` zählt `choose-license` gesondert, entscheidet aber nicht, ob sie
  zählen.
- Bei einer Unstimmigkeit bietet `update-conventions` außer `choose-license` an, die
  Antworten an die Dateien anzugleichen oder es für diesen Lauf zu lassen.

**Abweichung vom Plan:** Die Hinweise zu „TBD“ in der `MODULE.md` von python und rust
waren schon in F-100b erledigt.

**Funde:**

- Unabhängiges Review mit sechs Befunden, fünf am Text bestätigt und behoben, einer
  teils:
  - Ohne Antworten-Datei nannte `choose-license` die Platzhalter in `LICENSE-MIT` und im
    README-Block nicht. Eine `LICENSE-MIT` hätte so `{{PROJECT_NAME}}` behalten können.
  - Ein Pfad zur Vorlage stand ohne `${CLAUDE_PLUGIN_ROOT}/`.
  - Teils: `choose-license` schrieb die Antworten-Datei vor der Bestätigung. Jetzt rendert
    es aus der Kopie in `<tmp>` und kopiert sie erst danach. Der zweite Render bleibt, weil
    `merge` nur managed Ziele vergleicht und ein Render mit `--seeds` auch README und
    Lizenzdateien enthielte.
  - Vorhandener Fehler: Die Lizenzzeile der Projekt-CLAUDE.md blieb nach einem Wechsel
    alt, bis `/update-conventions` die Zone `claude-conventions` anbot. `choose-license`
    bietet die Zone jetzt selbst über `zones` an.
  - Für andere einzelne Lizenzen war die Urheberzeile nicht geregelt (EC-10).
  - Der CHANGELOG schrieb `choose-stack` auch Lizenzdateien und Texte zu; es übernimmt
    nur die Paketangaben.

### F-100d — fertig 2026-12-02

**Umgesetzt:** Durchlauf mit echten Werkzeugen in Wegwerf-Projekten. Er fand keinen
Fehler, am Kit änderte sich nichts.

- **Lizenztexte (AC-3):** Gegen die Lizenz-Schnittstelle von GitHub ist der Apache-Text
  gleich, Leerraum nicht gezählt. Der MIT-Text weicht nur in der Urheberzeile ab; ihr
  Platzhalter `{{PROJECT_NAME}}` ist der einzige, und der Render füllt ihn.
- **Paketangaben (AC-4):** python und rust je mit einer Lizenz, der Doppellizenz und
  „TBD“: `just check` ist in allen sechs Projekten grün, `uv build` läuft in den drei
  Python-Projekten. Gegen den Render vor F-100 hat `pyproject.toml` nur `license-files`
  mehr, `Cargo.toml` bleibt gleich, und bei „TBD“ fehlt `license = "TBD"`.
- **Pakete (AC-5):** Bei der Doppellizenz enthalten Wheel und sdist, `cargo package`,
  `npm pack` und `pnpm pack` beide Texte, auch mit den Listen aus der `MODULE.md`. Mit
  ihnen fehlen `private/README.md` und `license-policy.txt`. Mit einer Lizenz enthalten
  Wheel und sdist die `LICENSE`, und die Metadaten nennen den Ausdruck als
  `License-Expression`.
- **Abgleich vom Stand 3.9.0 (AC-9):** vier Python-Projekte ohne `YEAR`, angelegt wie mit
  `new-project` 3.9.0, mit `merge` und `zones`: kein Konflikt, kein Abbruch.
  `CONTRIBUTING.md` ändert sich nur beim Projekt mit Doppellizenz. Lizenz- und
  Paketdateien bleiben, und `zones` bietet keine Lizenzdatei an.
- **Wechsel nach `choose-license` § 3** mit dessen Skript-Befehlen: eine Lizenz →
  Doppellizenz → eine Lizenz, „TBD“ → Doppellizenz → „TBD“. Danach gleicht das Projekt
  jeweils einem neuen mit dieser Lizenz. Die Zählung nannte zwei andere Adressen, davon
  ein Bot. Eine behaltene `LICENSE` ergab drei Lizenzdateien (EC-4), eine eigene
  Urheberzeile blieb mit gezeigtem Unterschied (EC-7), und `CONTRIBUTING.md` kam ohne
  Konflikt.
- **Gesamt (AC-10):** `just check-all` grün, `just version-rule --since origin/main` OK.
  Eine unbekannte und eine nicht geschlossene `#`-Marke sind je ein Fund des Validators.

**Entscheidungen:** keine.

**Abweichung vom Plan:** keine.

**Funde:**

- Unabhängiges Review mit einem Befund, bestätigt und behoben: Der Beleg zu AC-4 nannte
  `uv build` für alle sechs Projekte, es lief nur in den drei Python-Projekten.
- Ohne die Dateilisten packen Cargo, npm und pnpm auch `license-policy.txt` und
  `private/README.md` ein. Die `MODULE.md` empfiehlt die Listen, und die Vorlagen sperren
  das Veröffentlichen (`publish = false`, `private`); eine neue Aufgabe entsteht nicht.
