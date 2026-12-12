---
id: F-114
title: Rulesets und unveränderliche Releases für GitHub-Repos einrichten
type: feature
status: DONE
size: L
created: 2026-12-11
done: 2026-12-12
depends-on:
superseded-by:
---

# F-114 — Rulesets und unveränderliche Releases für GitHub-Repos einrichten

## Erfassung

**Problem:** Auf `github` richtet das Kit Merge-Methode, Branch-Aufräumen und Secret
Scanning ein, aber keinen Schutz für Refs und Releases. Jeder mit Schreibrecht — ein
Versehen oder ein gestohlener Token genügt — kann den Standard-Branch per Force-Push
überschreiben oder löschen, Release-Tags verschieben oder löschen und ein veröffentlichtes
Release austauschen. Bestandsprojekte bekommen keine Repo-Einstellungen nachgereicht, und
das Kit-Repo selbst hat weder Rulesets noch unveränderliche Releases.

**Ziel:** Als Maintainer eines Projekts auf `github` möchte ich, dass das Kit den
Standard-Branch und die Release-Tags per Ruleset schützt, unveränderliche Releases
einschaltet und in der `CONTRIBUTING.md` den Notfallweg nennt, damit weder ein Versehen
noch ein fremder Token die Historie oder ein veröffentlichtes Release unbemerkt ändert.

**Lösungsskizze:**
- Zwei Rulesets ohne Ausnahmen (`bypass_actors` leer): Standard-Branch (`~DEFAULT_BRANCH`)
  mit `deletion` und `non_fast_forward`; Tags `refs/tags/v*` mit `deletion` und `update`,
  Anlegen bleibt erlaubt. Dazu unveränderliche Releases
  (`PUT repos/{owner}/{repo}/immutable-releases`). So in einem Downstream-Projekt
  eingerichtet und mit Gegenproben belegt.
- Ort: new-project direkt nach dem Anlegen des Repos (§ 4a), go-public nach dem
  Übergang, update-conventions für Bestandsprojekte. Auf GitHub Free bekommen nur
  öffentliche Repos Rulesets; ein privat angelegtes Projekt bekommt den Schutz — als
  Paket — erst mit go-public. Vorher den Ist-Stand lesen, danach zurücklesen.
- MANIFEST § Hosts: Die `github`-Zeile nennt in „Repository settings“ die Rulesets und
  die unveränderlichen Releases.
- Template-`CONTRIBUTING.md`: kurzer, projektneutraler Abschnitt zum Schutz mit dem
  Notfallweg — Ruleset abschalten, handeln, wieder einschalten und prüfen; ein kaputtes
  Release mit der nächsten Patch-Version beheben. Ein optionaler Block
  `repo-protection`, gesteuert über `OPTIONAL`.
- update-conventions: Bestandsprojekten auf `github` dasselbe als bestätigten Schritt
  anbieten, nach Abgleich mit den vorhandenen Rulesets.
- Dogfooding im Kit-Repo: Rulesets und unveränderliche Releases einschalten, den
  Notfallweg in die `CONTRIBUTING.md` des Kits und in den Release-Ablauf der `CLAUDE.md`;
  einmal Gegenproben mit einem Probe-Tag, ausgeführt vom Nutzer.
- Nicht Teil: Gegenproben in jedem Projekt (Zurücklesen genügt), ein Platzhalter für das
  Tag-Muster, Changelog-Prüfung im Release-Workflow und ein Abschnitt „Releases“ (gehören
  zu F-104), Container-Images per Digest pinnen (anderes Thema; das Template
  veröffentlicht keine Images).

**Abhängigkeiten:** keine. Berührt F-104 (Release-Workflow: erst Entwurf, dann
veröffentlichen — passt zu unveränderlichen Releases), F-063 (Fork-Projekte) sowie
F-053 und F-054 (GitLab und Forgejo haben eigene Schutzmechanismen).

**Noch zu analysieren:** In der Spezifikation geklärt (Entscheidungen, EC-1, EC-2, EC-5).

## Spezifikation

**Begriffe:** *Schutz* ist das Paket aus zwei Rulesets ohne Ausnahmen
(`coding-kit-default-branch`: `~DEFAULT_BRANCH` mit `deletion` und `non_fast_forward`;
`coding-kit-release-tags`: `refs/tags/v*` mit `deletion` und `update`, Anlegen erlaubt)
und den unveränderlichen Releases. *Verfügbar* ist er, wenn GitHub die Rulesets des Repos
lesen lässt — ein privates Repo im Free-Plan antwortet mit 403.

**Regeln und Beispiele:**

- R1 — Schutz nur als Paket. Beispiel: öffentliches Repo im Free-Plan → beide Teile;
  privates Repo mit Pro → beide Teile. Gegenbeispiel: privates Repo im Free-Plan → keiner,
  auch keine unveränderlichen Releases; er kommt mit go-public.
- R2 — Der Block `repo-protection` in der `CONTRIBUTING.md` steht nur bei eingerichtetem
  Schutz. Beispiel: Zurücklesen ergibt aktiv → Block. Gegenbeispiel: Einrichten scheitert →
  kein Block. Bewusste Ausnahme: go-public nimmt den Block schon in den Nachzug, vor dem
  Übergang.
- R3 — Gefragt wird bis zur Entscheidung. Beispiel: Schutz verfügbar, fehlt, keine
  Ablehnung → Frage in jedem Lauf. Gegenbeispiele: Rules-Zeile `setting:repo-protection`
  → keine Frage; nicht verfügbar → nur ein Hinweis.
- R4 — Das Kit ändert nur seine eigenen Rulesets, erkannt am Namen. Beispiel: eigenes
  Ruleset abgeschaltet → Wiederherstellen anbieten. Gegenbeispiel: ein Ruleset mit
  anderem Namen → nur aufgelistet, nie geändert.

**Abnahmekriterien:**

- [x] AC-1 — Gegeben ein GitHub-Repo, wenn `repo-protection.sh check` läuft, dann meldet
  es je Ruleset `active`, `missing` oder `differs` (mit dem, was abweicht: Durchsetzung,
  Ausnahmen, Regeln, Muster), die unveränderlichen Releases als `enabled`, `enforced`
  (vom Besitzer erzwungen) oder `disabled`, je fremdes Ruleset seinen Namen und als
  Summe `active`, `missing`, `partial` oder `unavailable` (403 beim Lesen der Rulesets,
  mit der Meldung von GitHub). Negativfall: `check` schreibt nie — der nachgebaute `gh`
  sieht keinen schreibenden Aufruf; eine 404 bei den unveränderlichen Releases zählt wie
  `enabled: false`; andere Fehler von `gh` enden mit Exit 1, ohne zu raten. — belegt:
  Testgruppe `protection` (jeder Zustand, 403, 404, `enforced`, unerwartete Antwort,
  Fehler von `gh`, kein Schreibaufruf bei `check`), per Sabotage bewiesen; die echten
  Abfragen belegt AC-7.
- [x] AC-2 — Gegeben die Summe `missing` oder `partial`, wenn `repo-protection.sh apply`
  läuft, dann legt es fehlende eigene Rulesets an, bringt abweichende auf den Sollstand,
  schaltet die unveränderlichen Releases ein (nicht bei `enforced`), liest zurück und
  endet nur bei Summe `active` mit Exit 0. Negativfall: Bei `unavailable` schreibt es
  nichts und endet mit Exit 1; fremde Rulesets fasst es nie an; ein zweiter Lauf bei
  `active` schreibt nichts. — belegt: Testgruppe `protection` (anlegen, wiederherstellen,
  fremde Rulesets unberührt, `unavailable` ohne Schreiben, zweiter Lauf ohne Schreiben,
  Abbruch und Fortsetzen, `enforced`, Endstand nicht aktiv → Exit 1), per Sabotage
  bewiesen; die echten Abfragen belegt AC-7.
- [x] AC-3 — Gegeben ein neues Projekt auf `github`, wenn new-project das Repo angelegt
  hat, dann richtet es den Schutz direkt danach ein, sofern er verfügbar ist und der Plan
  ihn nicht abwählt, und nimmt `repo-protection` nur bei Summe `active` in `OPTIONAL`.
  Negativfall: nicht verfügbar → übersprungen, der Abschlussbericht nennt go-public;
  im Plan abgewählt → Rules-Zeile `setting:repo-protection` mit Grund, kein Block;
  `azure` und `git` → übersprungen wie die anderen Repo-Settings. — belegt: new-project
  Schritt 3 (Plan nennt den Schutz, abwählbar), § 4a (`apply` direkt nach dem Anlegen;
  `OPTIONAL` nur bei `protection active`; `unavailable` und Fehler übersprungen), § 4b
  (abgewählt → Rules-Zeile), Abschlussbericht; Azure und Git ausgenommen (Absatz unter
  Host `github`). Nicht mit `claude --plugin-dir` durchgespielt, weil der Skill nach
  außen wirkt; Prüfung am Text laut Tests.
- [x] AC-4 — Gegeben go-public (Fall A oder B), wenn der Nachzug läuft, dann fragt der
  Abgleich mit der Prämisse `public` nach dem Schutz (Default ja); bei Ja steht
  `repo-protection` im Nachzug-Commit, nach dem Übergang richtet go-public den Schutz
  ein und liest zurück, der Abschluss-Check prüft ihn. Negativfall: Scheitert das
  Einrichten, meldet go-public das; der nächste Abgleich bietet Wiederherstellen oder
  Entfernen des Blocks an. Die Anleitung zum Umschreiben der Historie nennt den
  Notfallweg. — belegt: go-public § 1 (Fall C), § 2 (Anleitung mit Notfallweg und den
  Tags unveränderlicher Releases), § 3 (Frage über die Prämisse `public`, Block im
  Nachzug-Commit), § 4 (`apply` nach dem Übergang, in Fall C nach dem Nachzug-Commit,
  Fehlerfall gemeldet), § 5 (Abschluss-Check); die Prämisse in update-conventions aus
  F-114c. Nicht durchgespielt (wirkt nach außen); Prüfung am Text.
- [x] AC-5 — Gegeben ein Bestandsprojekt auf `github` mit angemeldetem `gh`, wenn
  update-conventions die Antworten prüft (A2 Schritt 2), dann gilt: verfügbar, fehlt,
  kein Block, keine Ablehnung → Frage mit Ja / dauerhaft nein / diesmal nicht (Default);
  Ja → `apply`, bei `active` `repo-protection` in `OPTIONAL`; dauerhaft nein →
  Rules-Zeile; Block gesetzt, Schutz `missing` oder `partial` → zeigen, was fehlt, und
  Wiederherstellen anbieten; Block gesetzt, `unavailable` → Entfernen des Blocks
  anbieten; `active` ohne Block → den Block anbieten. Jede Entscheidung steht im
  Protokoll des Laufs. Negativfall: Modus `status` meldet nur; `unavailable` ohne Block →
  nur ein Hinweis; mit Rules-Zeile keine Frage. — belegt: Abschnitt Repo-Schutz in A2
  Schritt 2 von update-conventions (Entscheidungstabelle, Frage, Einrichten nur bei
  `active`, Exit 1 übersprungen, Prämisse `public`), Schritt 10 und Modus `status`;
  nachgestellter Abgleich eines 3.16.0-Projekts (ohne Block `identical`, mit Block
  `template-only`, Zone `overrides-head` angeboten). Das Fragen selbst ist nicht mit
  `claude --plugin-dir` durchgespielt.
- [x] AC-6 — Gegeben die Vorlage, wenn `OPTIONAL` `repo-protection` enthält, dann
  enthält die gerenderte `CONTRIBUTING.md` einen englischen, projektneutralen Abschnitt:
  was geschützt ist, der Notfallweg (Ruleset abschalten, die eine Handlung, wieder
  einschalten, prüfen), ein kaputtes Release wird mit der nächsten Patch-Version
  behoben, beim Umschreiben der Historie erst das Secret rotieren. Negativfall: ohne
  `repo-protection` fehlt der Abschnitt; MANIFEST nennt den Block in § Markers, den
  Schutz in § Hosts, `repo-protection` in § Answers und die Rules-Zeile in § Deviation
  registry, der Validator ist grün. — belegt: Render-Tests in
  `tests/template-sync/render.sh` (mit Block: Abschnitt und Verweis, keine Marker, keine
  doppelte Leerzeile; ohne Block fehlt beides), per Sabotage bewiesen; Validator (Block
  in § Markers); MANIFEST § Hosts, § Markers, § Answers, § Deviation registry.
- [x] AC-7 — Gegeben das Kit-Repo, wenn F-114 fertig ist, dann ist der Schutz aktiv
  (Zurücklesen, dazu die wirksamen Regeln von `main`), der Release-Workflow startet nur
  bei `vX.Y.Z`, und `CONTRIBUTING.md` sowie der Release-Ablauf der `CLAUDE.md` nennen den
  Notfallweg. Gegenprobe durch den Nutzer: `v0.0.0-probe` anlegen gelingt, verschieben
  und löschen werden abgelehnt, kein Release-Lauf startet; das Aufräumen über den
  Notfallweg endet wieder mit `active`. Negativfall: Der Auslöser passt laut GitHub-Doku
  weiter auf jedes `vX.Y.Z` (Muster `v[0-9]+.[0-9]+.[0-9]+`, wie das Beispiel der Doku),
  actionlint ist grün; das Release 3.17.0 bestätigt es danach. — belegt: `check` nach
  `apply` und unabhängig zurückgelesen (beide Rulesets ohne Ausnahmen, wirksame Regeln
  `deletion` und `non_fast_forward` auf `main`, unveränderliche Releases an); Filter nach
  dem Muster der GitHub-Doku, actionlint mit shellcheck ohne Befund; Gegenprobe des
  Nutzers (Anlegen gelang, Verschieben und Löschen mit GH013 abgelehnt, kein Lauf),
  Aufräumen über den Notfallweg endete mit `protection active`; Notfallweg in
  `CONTRIBUTING.md` und `CLAUDE.md`.
- [x] AC-8 — Gegeben die Versionsregel, dann steht die Arbeit unter 3.17.0
  („— unveröffentlicht“) mit `### Template`, `just version-rule --since origin/main` und
  `just check` sind grün. — belegt: Abschnitt 3.17.0 „— unveröffentlicht“ mit
  `### Template` im CHANGELOG, `plugin.json` 3.17.0;
  `just version-rule --since origin/main` OK; `just check` grün (8925 Prüfungen).

**Randfälle:**

- EC-1 — Privates Repo im Free-Plan → `unavailable`; keine Frage, ein Hinweis auf
  go-public oder Pro.
- EC-2 — Ein öffentliches Repo wird in den GitHub-Settings privat gestellt (Free) → die
  Rulesets wirken nicht mehr; der nächste Abgleich meldet die Sichtbarkeit wie heute und
  `unavailable` und bietet an, den Block zu entfernen. Bis dahin stimmt die Datei nicht —
  das Umschalten läuft am Kit vorbei. Wird das Repo wieder öffentlich, prüft der nächste
  Lauf neu.
- EC-3 — Ein eigenes Ruleset ist nach einem Notfall abgeschaltet geblieben → `differs`
  mit Durchsetzung; der Abgleich bietet Wiederherstellen an.
- EC-4 — Das Projekt hat eigene Rulesets → aufgelistet, nie geändert; die des Kits
  kommen dazu (Rulesets wirken zusammen, die strengste Regel gilt).
- EC-5 — Die Organisation erzwingt unveränderliche Releases (`enforced_by_owner`) →
  `enforced`, zählt als eingeschaltet, kein Schreibversuch.
- EC-6 — `gh` nicht angemeldet oder Host nicht `github` → Schritt übersprungen mit Grund;
  kein Lauf scheitert daran.
- EC-7 — Releases von vor dem Einschalten bleiben änderbar (GitHub schützt nur künftige)
  → der Bericht sagt das einmal.
- EC-8 — `apply` bricht mittendrin ab (etwa Netz) → Summe `partial`, kein Block; ein
  neuer Lauf setzt fort, ohne Doppeltes anzulegen.

**Nicht-Ziele:**

- Gegenproben in jedem Projekt — Zurücklesen genügt; die Probe läuft einmal im Kit-Repo.
- Ein Platzhalter für das Tag-Muster `v*`.
- Changelog-Prüfung im Release-Workflow und ein Abschnitt „Releases“ (→ F-104).
- Container-Images per Digest pinnen (anderes Thema).
- Forks (→ F-063); Schutz auf GitLab und Forgejo (→ F-053, F-054); Azure bekommt nie
  eine Branch-Policy.
- Regeln für Pull-Requests oder Pflicht-Checks — direkte Pushes auf `main` bleiben der
  Arbeitsweg.
- Rulesets der Organisation anlegen oder auswerten — sie werden nur aufgelistet.
- Unveränderliche Releases ohne Rulesets (Paket-Entscheidung).

**Tests:**

- AC-1, AC-2: Tests mit nachgebautem `gh` (wie `publish-release`) in einer neuen Gruppe:
  je Zustand, 403, 404, Fehler von `gh`, kein Schreibaufruf bei `check`, fremde Rulesets
  unberührt, zweiter `apply` ohne Schreibaufruf; per Sabotage bewiesen. Die echten
  GitHub-Abfragen belegt AC-7.
- AC-3, AC-4, AC-5: manuell — der Diff der drei Skills gegen die Kriterien; AC-5
  zusätzlich ein nachgestellter Abgleich (Antworten mit und ohne Block, Rules-Zeile).
- AC-6: Render-Test (Block mit und ohne `repo-protection`), Validator (`just check`).
- AC-7: Ausgabe von `check` am Kit-Repo, Abfrage der wirksamen Regeln von `main`,
  Protokoll der Gegenprobe durch den Nutzer, Workflow-Lint und das Muster der
  GitHub-Doku; das Release 3.17.0 bestätigt danach.
- AC-8: `just version-rule --since origin/main`, `just check`.

**Einbettung:**

- Berührt: neues Skript `plugins/coding-kit/scripts/repo-protection.sh` mit Tests;
  new-project (Plan, § 4a, Abschlussbericht), go-public (§ 2 Anleitung zum Umschreiben,
  § 3, § 4, § 5), update-conventions (A2 Schritt 2, Schritt 10, Modus `status`); MANIFEST
  (§ Hosts, § Markers, § Answers, § Deviation registry); Template-`CONTRIBUTING.md`;
  im Kit-Repo `release.yml`, `CONTRIBUTING.md`, `CLAUDE.md`; CHANGELOG, `plugin.json`,
  ggf. README und `HOW-TO-CODE-WITH-CLAUDE.md`, wo sie die Repo-Settings beschreiben.
  Skill-Änderungen über `/add-skill`.
- Die Beschreibung von update-conventions hat 1530 von 1536 Zeichen — sie bleibt
  unverändert; der Schutz gehört zur Prüfung der Antworten.
- F-104: Mit unveränderlichen Releases muss ein Release mit Dateien erst als Entwurf
  entstehen, dann die Dateien bekommen, dann veröffentlicht werden. Das Release-Skript
  des Kits lädt keine Dateien hoch und bleibt, wie es ist.
- F-082 (Bedienung von update-conventions): höchstens eine Frage mehr, und nur bis zur
  Entscheidung.
- Der Absatz zur Commit-E-Mail in der Template-`CONTRIBUTING.md` (Umschreiben mit
  Force-Push) verweist auf den Notfallweg, wenn der Block da ist.

**Alternativen (verworfen):**

- Aufrufe als Text in den Skills statt Skript — kein Test, dreifach wiederholt.
- Teile einzeln statt Paket — Teilzustände, zwei Blöcke, mehr Fragen.
- update-conventions meldet nur — Bestandsprojekte bekämen den Schutz nur von Hand.
- Block bei go-public erst nach dem Übergang in eigenem Commit — das Repo ginge kurz
  unvollständig online.
- Release-Auslöser lassen (ein roter Lauf je Probe) oder keine Probe (Tag-Wirkung und
  Notfallweg nie echt erprobt).

**Offene Fragen:** keine blockierende. Ob GitHub die Rulesets beim Umschalten auf privat
aufbewahrt und beim Zurückschalten wieder anwendet, sagt die Doku nicht; EC-2 trägt
beides.

**Entscheidungen:**

- 2026-12-12 — Eigenes Skript `repo-protection.sh` mit `check` und `apply` für alle vier
  Stellen.
- 2026-12-12 — Der Schutz ist ein Paket: beide Teile oder keiner.
- 2026-12-12 — update-conventions fragt bis zur Entscheidung (Default diesmal nicht);
  dauerhaft nein ist die Rules-Zeile `setting:repo-protection`.
- 2026-12-12 — Block `repo-protection` über `OPTIONAL`; go-public nimmt ihn in den
  Nachzug und richtet den Schutz nach dem Übergang ein.
- 2026-12-12 — Release-Auslöser des Kits auf `vX.Y.Z` eingeengt; die Probe mit
  `v0.0.0-probe` räumt über den Notfallweg auf; `main` wird ohne Force-Push über die
  wirksamen Regeln geprüft.
- 2026-12-12 — Eigene Rulesets heißen `coding-kit-default-branch` und
  `coding-kit-release-tags`; das Kit erkennt sie am Namen.
- 2026-12-12 — In new-project kommt der Schutz direkt nach dem Anlegen des Repos (§ 4a),
  damit der Render in § 4b den Block nur bei aktivem Schutz enthält.
- 2026-12-12 — Der Negativfall von AC-7 wird vor dem Abschluss belegt (Muster der
  GitHub-Doku, actionlint); das Release 3.17.0 bestätigt ihn danach. Grund: Ein
  Kriterium, das erst nach dem Release beobachtbar ist, ließe F-114 nie vor dem Release
  auf DONE.

## Plan

**Größe:** L — rund 15 Dateien und über 500 Zeilen; ein neues Skript mit GitHub-Aufrufen
und eigener Testgruppe, drei Skills, die Vorlage und das Kit-Repo selbst; es berührt den
Schutz jedes GitHub-Repos, das das Kit anlegt oder abgleicht.

**Ansatz:** Ein Skript `plugins/coding-kit/scripts/repo-protection.sh` kennt den Sollstand
des Schutzes und ist die einzige Stelle, die GitHub dazu befragt oder ändert: `check`
liest nur, `apply` richtet ein und liest zurück. Es nimmt das Projekt als Ordner, holt
das Repo über `gh repo view`, liest Antworten über `gh api --jq` (das jq in `gh`, kein
weiteres Werkzeug) und hält die beiden Rulesets als festen Text in sich. new-project,
go-public und update-conventions rufen es auf und entscheiden nur, wann gefragt und was
in `OPTIONAL` und in die Registry geschrieben wird. Zuerst entsteht das Skript, dann
wird es am Kit-Repo echt erprobt, erst danach bauen die Skills darauf. Verworfen: die
Aufrufe als Text in den Skills (Spezifikation, Alternativen).

### F-114a — Skript `repo-protection.sh` mit Tests

- Neues Skript, POSIX-Shell: `check PROJECT` und `apply PROJECT`, Ausgabe zeilenweise mit
  Tabs wie die übrigen Skripte (je Ruleset, unveränderliche Releases, fremde Rulesets,
  Summe); Exit 0, 1 (Fehler von `gh`, `apply` ohne Endstand `active`), 2 (Aufruf). Kopf-
  kommentar mit Zweck, Aufruf, Zeilen und Exit-Codes.
- Neue Testgruppe `tests/template-sync/protection.sh` mit nachgebautem `gh`, der Aufrufe
  protokolliert; Eintrag in `run.sh` und, falls nötig, in `scripts/script-tests.sh`.
  Fälle: jeder Zustand, 403, 404, `enforced`, Fehler von `gh`, kein Schreibaufruf bei
  `check`, fremde Rulesets unberührt, `apply` legt an und stellt wieder her, zweiter
  `apply` ohne Schreibaufruf, `apply` bei `unavailable`. Per Sabotage bewiesen.
- `plugin.json` 3.17.0, CHANGELOG-Abschnitt 3.17.0 „— unveröffentlicht“.
- Erfüllt AC-1, AC-2, Teil von AC-8.

### F-114b — Schutz im Kit-Repo einschalten und erproben

- `.github/workflows/release.yml`: Auslöser nur noch für `vX.Y.Z` (Syntax der
  Tag-Filter vorher per Context7 prüfen), Kommentar nachziehen; Workflow-Lint grün.
- Nach deinem ausdrücklichen OK: `apply` am Kit-Repo, danach `check` und die wirksamen
  Regeln von `main` zeigen.
- Gegenprobe durch dich, Schritt für Schritt vorgegeben: `v0.0.0-probe` pushen,
  verschieben, löschen; kein Release-Lauf; Aufräumen über den Notfallweg; zum Schluss
  `check` mit `active`.
- `CONTRIBUTING.md` des Kits: Abschnitt zum Schutz mit dem Notfallweg (englisch);
  Release-Ablauf der `CLAUDE.md`: Tags und Releases sind unveränderlich, ein Fehler wird
  mit der nächsten Patch-Version behoben, Verweis auf den Notfallweg.
- Erfüllt AC-7.

### F-114c — Vorlage und update-conventions

- Template-`CONTRIBUTING.md`: Block `repo-protection` (englisch, projektneutral) und der
  Verweis im Absatz zur Commit-E-Mail; MANIFEST § Hosts, § Markers, § Answers,
  § Deviation registry (Rules-Zeile `setting:repo-protection`).
- Render-Test: Block mit und ohne `repo-protection` in `OPTIONAL`.
- update-conventions über `/add-skill`: A2 Schritt 2 (Prüfung mit `check`, Entscheidungs-
  tabelle aus AC-5, Prämisse `public` für go-public), Schritt 10 (Rules-Zeile nur
  auflisten; eine Ablehnung bei aktivem Schutz zum Austragen anbieten), Modus `status`;
  Beschreibung bleibt unverändert. Ein nachgestellter Abgleich wie bei F-115.
- CHANGELOG 3.17.0 mit `### Template`.
- Erfüllt AC-5, AC-6, Teil von AC-8.

### F-114d — new-project und go-public

- new-project über `/add-skill`: der Schutz im Plan (abwählbar), Einrichten in § 4a
  direkt nach dem Anlegen, `OPTIONAL` nur bei `active`, abgewählt → Rules-Zeile;
  Abschlussbericht mit übersprungenem Schutz und Verweis auf go-public.
- go-public über `/add-skill`: § 2 Anleitung zum Umschreiben der Historie mit dem
  Notfallweg; § 3 Nachzug mit der Frage (über update-conventions mit Prämisse); § 4
  `apply` nach dem Übergang; § 5 Abschluss-Check mit `check`.
- README und `HOW-TO-CODE-WITH-CLAUDE.md`, wo sie die Repo-Settings beschreiben;
  CHANGELOG 3.17.0.
- Erfüllt AC-3, AC-4, Rest von AC-8.

**Erkennung:** entfällt — keine neuen Frameworks, Dependencies, Sprachen oder
Toolchains; `gh` nutzen die Skills schon. **Neue Endpunkte, Config, Dependencies:**
keine im Projekt. Das Skript nutzt die GitHub-API für Rulesets (lesen, anlegen, ändern)
und unveränderliche Releases (lesen, einschalten); im Kit-Repo zusätzlich die Abfrage der
wirksamen Regeln eines Branches.

## Verlauf

### F-114a — fertig 2026-12-12

**Umgesetzt:** Neues Skript `plugins/coding-kit/scripts/repo-protection.sh` mit `check`
und `apply`. Es holt das Repo über `gh repo view` und prüft dessen Namen. Dann liest es
die Rulesets: Die eigenen erkennt es an Name und Quelle `Repository`, die übrigen listet
es als `other`. Die eigenen vergleicht es in Ziel, Durchsetzung, Ausnahmen, Muster und
Regeltypen mit dem Sollstand. Die Antwort zu den unveränderlichen Releases nimmt es nur
in einer der vier bekannten Formen an. Ein 403 beim Lesen der Rulesets ergibt
`unavailable`. `apply` legt fehlende Rulesets an, bringt abweichende eigene an Ort und
Stelle zurück, schaltet die unveränderlichen Releases ein und liest zurück. JSON liest
das Skript über `gh api --jq`. Getestet wird es in der Testgruppe `protection`
(`tests/template-sync/protection.sh`) mit einem nachgebauten `gh`, der den Zustand
ändert wie GitHub; per Sabotage bewiesen an zwölf Stellen. Version 3.17.0, CHANGELOG.

**Entscheidungen:**
- Den HTTP-Status liest das Skript aus der Fehlermeldung von `gh` („(HTTP NNN)“),
  nachgesehen am Kit-Repo und an einem privaten Repo. Bei einem Fehler gibt `gh api`
  die rohe JSON-Antwort aus, ohne `--jq` anzuwenden.
- Verglichen werden die Regeltypen, nicht ihre Parameter: Beim Zurücklesen nennt GitHub
  den Parameter der `update`-Regel eines Tag-Rulesets nicht.
- Ein Ruleset der Organisation mit dem Namen eines Kit-Rulesets zählt nicht als eigenes.

**Abweichung vom Plan:** `scripts/script-tests.sh` blieb unverändert, weil es die neue
Testdatei schon über ihren Namen zuordnet.

**Funde:** Das unabhängige Review fand drei Befunde, alle behoben: Eine unbekannte
Antwort zu den unveränderlichen Releases galt still als „aus“ (jetzt Exit 1); kein Test
deckte ab, dass `apply` ohne aktiven Endstand scheitert; der Test zu zwei Repo-Zeilen
belegte die Prüfung nicht. Keine neuen Aufgaben.

### F-114b — fertig 2026-12-12

**Umgesetzt:** Der Release-Workflow des Kits startet nur noch bei `vX.Y.Z` mit Ziffern
(`.github/workflows/release.yml`). Am Kit-Repo hat `repo-protection.sh apply` nach
Freigabe beide Rulesets angelegt und die unveränderlichen Releases eingeschaltet. `check`
und ein unabhängiges Zurücklesen bestätigen den Schutz; damit sind die `--jq`-Abfragen
des Skripts an echten GitHub-Daten belegt. Der Nutzer hat die Gegenprobe gemacht:
`v0.0.0-probe` anlegen gelang, Verschieben und Löschen lehnte GitHub mit GH013 ab, und
kein Lauf startete. Aufgeräumt wurde über den Notfallweg, danach meldete `check` wieder
`protection active`. Die `CONTRIBUTING.md` (Abschnitt „Repository protection“) und der
Release-Ablauf der `CLAUDE.md` beschreiben Schutz und Notfallweg.

**Entscheidungen:**
- Das Probe-Tag zeigte auf einen alten Commit ohne Release-Workflow und ohne CI bei
  Tags. So startete sicher kein Lauf, auch bevor der eingeengte Auslöser gepusht ist.
- Unveränderlich sind die Releases ab 3.17.0, die älteren nicht; die Doku sagt das
  ausdrücklich.
- Der Negativfall von AC-7 wird vorab belegt (Entscheidungen der Spezifikation).

**Abweichung vom Plan:** Das Probe-Tag zeigte auf einen alten Commit statt auf den
aktuellen Stand (Grund unter Entscheidungen). Es gibt keinen CHANGELOG-Eintrag, weil
sich kein Plugin-Inhalt geändert hat.

**Funde:** Das unabhängige Review fand zwei Befunde, beide behoben: Die Doku nannte an
drei Stellen alle Releases unveränderlich, auch die von vor dem Einschalten; ein
englischer Satz vertauschte Subjekt und Objekt. Keine neuen Aufgaben.

### F-114c — fertig 2026-12-12

**Umgesetzt:** Die Template-`CONTRIBUTING.md` hat einen optionalen Block
`repo-protection`: den Abschnitt „Repository protection“ mit Notfallweg und einen Verweis
beim Umschreiben der Historie. Ohne Block bleibt die Datei gleich. Das MANIFEST
beschreibt den Repo-Schutz in § Hosts, den Block in § Markers und § Answers und die
Rules-Zeile `setting:repo-protection` in § Deviation registry; die Zone `overrides-head`
der Registry erklärt die Zeile ebenfalls. update-conventions prüft in A2 Schritt 2 auf
GitHub den Schutz mit `repo-protection.sh check` und entscheidet nach einer Tabelle aus
`protection` und Block: Block anbieten, wiederherstellen, Block entfernen, nur ein
Hinweis, oder die Frage mit drei Antworten. Eingetragen wird der Block nur, wenn `apply`
aktiv zurückliest. Endet `check` mit Exit 1, wird der Schritt übersprungen. Mit der
Prämisse `public` gilt die Frage dem Schutz nach dem Übergang. Schritt 10, `status` und
`revise` berichten. Dazu kommen die Render-Tests in `tests/template-sync/render.sh` und
ein nachgestellter Abgleich eines 3.16.0-Projekts, außerdem README,
`HOW-TO-CODE-WITH-CLAUDE.md` und der CHANGELOG mit `### Template`.

**Entscheidungen:**
- Eine Ablehnung bei aktivem Schutz behandelt Schritt 2 vor dem Render, nicht erst
  Schritt 10; sonst käme der Block in diesem Lauf nicht mehr in die Datei.
- Mit der Prämisse `public` hängt die Frage nicht an `check`: Der Schutz entsteht erst
  nach dem Übergang, auch bei einem privaten Repo mit Pro oder ohne Repo (go-public
  Fall B).
- Der Notfallweg spricht von den blockierenden Rulesets in der Mehrzahl, denn ein
  Umschreiben der Historie verschiebt auch Tags.
- Der MANIFEST-Absatz nennt vorerst nur update-conventions; new-project und go-public
  kommen mit F-114d.

**Abweichung vom Plan:** README und `HOW-TO-CODE-WITH-CLAUDE.md` wurden schon hier
angepasst statt in F-114d, weil die Checkliste von `/add-skill` sie im Commit der
Skill-Änderung verlangt.

**Funde:** Aus F-114a fehlte `repo-protection.sh` in der Repo-Struktur der README;
nachgeholt. Das unabhängige Review fand vier Befunde, alle behoben: Exit 1 von `check`
war ungeregelt; die Prämisse `public` griff nur bei `unavailable`, sodass go-public
Fall B und private Repos mit Pro herausfielen; eine Ablehnung bei aktivem Schutz wurde
in Schritt 2 übergangen und in Schritt 10 zu spät behandelt; der Notfallweg sprach von
einem Ruleset, obwohl ein Umschreiben beide braucht (mitbehoben in `CONTRIBUTING.md` und
`CLAUDE.md` des Kits). Keine neuen Aufgaben.

### F-114d — fertig 2026-12-12

**Umgesetzt:** new-project nennt den Repo-Schutz im Plan, vorgewählt und abwählbar. Auf
GitHub richtet es ihn in § 4a direkt nach dem Anlegen mit `repo-protection.sh apply` ein.
`repo-protection` kommt nur bei `protection active` in `OPTIONAL`, sodass der Render in
§ 4b den Abschnitt nur dann schreibt. Abgewählt wird der Schutz zur Rules-Zeile
`setting:repo-protection`, und der Abschlussbericht nennt den Stand. go-public fragt im
Nachzug über die Prämisse `public` nach dem Schutz und nimmt den Abschnitt in den
Nachzug-Commit. Es richtet den Schutz nach dem Übergang ein (in Fall C nach dem
Nachzug-Commit) und prüft ihn im Abschluss-Check. Die Anleitung zum Umschreiben der
Historie nennt den Notfallweg und die Releases, deren Tags die alte Historie halten.
MANIFEST § Hosts nennt alle drei Skills und die Ausnahme von go-public; README,
Template-`HOW-TO-CODE-WITH-CLAUDE.md` und CHANGELOG 3.17.0 ziehen nach.

**Entscheidungen:**
- Der Schutz steht im Plan von new-project statt als eigene Frage in Schritt 2: Er ist
  vorgewählt, und wer ihn nicht will, wählt ihn bei der Plan-Bestätigung ab.
- Ein gescheitertes Einrichten bricht weder new-project ab noch nimmt es den Übergang in
  go-public zurück. Der Schritt wird gemeldet, und der nächste Abgleich nimmt ihn wieder
  auf.

**Abweichung vom Plan:** keine. README und HOW-TO hatte F-114c schon teilweise
angepasst; hier kamen new-project und go-public dazu.

**Funde:** Aus F-114c fehlte in der README-Liste „teils“ der Repo-Schutz bei
update-conventions, und der CHANGELOG-Punkt zur Template-`CONTRIBUTING.md` sprach noch
von einem Ruleset; beides nachgezogen. Das unabhängige Review fand vier Befunde, alle
behoben: Die Anleitung zum Umschreiben nannte nur Releases, die den Fund selbst
enthalten, nicht alle unveränderlichen, deren Tags die alte Historie halten; § 4 von
go-public sagte nach dem Einrichten nichts zu älteren Releases und fremden Rulesets; § 1
schloss für Fall C den Repo-Schutz aus; das MANIFEST verschwieg die Ausnahme von
go-public beim Block. Keine neuen Aufgaben.
