---
name: update-conventions
description: Konventionen vom mitgelieferten Template in Projekte verteilen — ausschließlich abwärts. Managed Dateien per Drei-Wege-Merge gegen den Basis-Snapshot (Projektzusätze bleiben, nur echte Überschneidungen werden Konflikte; Dateien ohne Basis zieht er verlustfrei um), Diff und Bestätigung je Datei, je Standards-Fragment und je seed-Zone (section:NAME); Abweichungs-Registry (skip, keep, adapt); erkennt per Signal, wofür das Template inzwischen Module oder Fragmente hat und welche Tools es nicht kennt, und fragt offene Eigenschaften ab; Migration für Projekte ohne Snapshot und für das Dokumentmodell vor 2.0.0 (Argument `features`); erkennt entfernte/umbenannte Dateien. Ohne Argument das Projekt im aktuellen Ordner, `alle` für alle; Modi `status` (nur Bericht) und `revise` (Registry prüfen). Projektlokale Fragmente und Tools ohne Vorlage bietet er dem Template an (propose-to-template). Mit `global` — und einmal in jedem anderen Lauf — gleicht er die globalen Kit-Regeln auf dem Rechner ab (`~/.claude/rules/coding-kit.md`; Ersteinrichtung, Diff je Abschnitt, Migration einer alten Kit-Kopie); nur mit `global` bietet er zwei Settings an und prüft, ob mise in jeder Shell aktiv ist. Überträgt die Auto-Memory des Projekts in Graph oder docs/notes.md. Trägt bei Bestandsprojekten den Git-Host ein; `host` wechselt ihn. Führt je Lauf ein Protokoll und die Kit-Vorschläge in `private/template-migration/` und bietet danach den vollständigen Vergleich mit dem Template an (compare-template). Nichts wird ungefragt überschrieben.
argument-hint: "[Projekt | alle | global [Ordner] | features | host] [status | revise] [Stufe <stufe>]"
disable-model-invocation: true
user-invocable: true
---

# Konventions-Sync (Template → Projekte)

**Grundsätze:** Vererbung fließt **ausschließlich abwärts** — Konventionen werden immer
zuerst in der Vorlage geändert und von dort verteilt, in die Projekte wie auf den Rechner
(Teil G); dieser Skill schreibt nie ins Template und nie in die Kit-Datei. Nichts
ungefragt überschreiben, nie automatisch committen. **Nie ohne Diff:** Weicht ein
Ergebnis vom Projekt ab, wird es erst übernommen, nachdem der Diff Projekt → Ergebnis
gezeigt wurde — bei jeder Klasse. Seed-Dateien (lebende Doku) werden **nie als Ganzes**
ersetzt — nur markierte `section:NAME`-Zonen (A2 Schritt 7). **Rendern, Mergen,
Vergleichen — auch von Zonen, Fragmenten und Lock-Datei — und den Snapshot setzt das
Skript** deterministisch; du zeigst die Ergebnisse, berätst bei Konflikten und führst den
Dialog — managed Dateien, Zonen und Fragmente nie selbst zusammenführen, einsetzen oder
aus dem Template abschreiben. Zwei Ausnahmen schreibst du selbst, nach `<tmp>`: die
Auflösung eines Konflikts und den Vorschlag beim Umzug einer Datei ohne Basis auf das
Template (A2 Schritt 5); den Vorschlag prüft das Skript Zeile für Zeile
(`result-check`).

**Argumente** (optional, kombinierbar):

- **ohne Projektangabe:** nur das Projekt im aktuellen Arbeitsverzeichnis (Kit-Projekt =
  `.claude/template-version`, `features/INDEX.md` oder — altes Format vor 2.0.0 —
  `PROGRESS.md` mit FEATURE-INDEX). Ist es keins: fragen
  (Pfad, `alle` oder `global`) — nie von selbst Projektordner durchsuchen.
- **Projektpfad oder -name:** genau dieses Projekt.
- **`alle`:** alle Projekte (A1).
- **`global`:** nur die globalen Kit-Regeln auf diesem Rechner (Teil G), auch außerhalb
  eines Projekts; richtet sie beim ersten Mal ein und prüft die Aktivierung von mise
  (G8). Folgt ein Ordner (`global <ordner>`), gilt er als Claude-Config-Ordner — für
  Tests, das echte `~/.claude` bleibt unberührt.
- **`status`:** nur Bericht — nichts im Projekt schreiben (keine Antworten, kein
  Snapshot, keine Registry, kein Stempel) und nichts im Config-Ordner.
- **`revise`:** nur die Registry-Revision (A2 Schritt 10), ohne A5.
- **`host`:** den Git-Host des Projekts im aktuellen Ordner wechseln (A6) — auch von
  „nur Git" auf einen Host oder zurück; danach der Abgleich (A2) für die Host-Dateien.
- **`Stufe <stufe>`:** die Abhängigkeits-Updates des Projekts auf `none`, `alerts`,
  `security` oder `all` wechseln — ein Abgleich mit dieser Stufe (A2 Schritt 2, Stufe
  ändern). Nur mit dem Wort „Stufe" davor: Ein einzelnes Wort ist ein Projektname, und
  `alle` meint alle Projekte.
- **`features`:** nur die Migration des Dokumentmodells (A4) für das Repo im aktuellen
  Ordner — auch für eines ohne Template-Antworten (etwa das coding-kit selbst); kein
  Abgleich, keine globalen Regeln.
- Ein Aufrufer kann eine **Sichtbarkeits-Prämisse** übergeben (z. B.
  `/coding-kit:go-public` vor dem Übergang: „behandle als public") — sie gilt für diesen
  Lauf als `VISIBILITY` (A2 Schritt 2).

## 0. Template, Vertrag, Skript

- Template wie `/choose-stack` § 0 unter `${CLAUDE_PLUGIN_ROOT}/template`. `MANIFEST.md`
  lesen; **`manifest-format` prüfen** (dieser Skill kann Format `2` — sonst abbrechen und
  auf ein Kit-Update verweisen). Version (`${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json`)
  und CHANGELOG (`${CLAUDE_PLUGIN_ROOT}/CHANGELOG.md`) merken.
- MANIFEST §§ Answers, Base snapshot, Deviation registry, Standards fragments (mit dem
  Fragment-Katalog `modules/standards/README.md`), Detection und Seed sections lesen.
- **Skript:** `${CLAUDE_PLUGIN_ROOT}/scripts/template-sync.sh`, in Shell-Befehlen mit dem
  aufgelösten Pfad über `sh` aufrufen; sein Kopf beschreibt Befehle, Ausgabezeilen und
  Klassen.
- **Globale Regeln (Teil G):** Kit-Datei `${CLAUDE_PLUGIN_ROOT}/global/coding-kit.md`;
  der Stand des letzten Abgleichs liegt als Basis unter
  `${CLAUDE_PLUGIN_DATA}/global-base` (Claude Code setzt den Pfad im Skill-Text ein; in
  Shell-Befehlen den aufgelösten Pfad verwenden). Render- und Merge-Ergebnisse gehören in ein frisches Temp-Verzeichnis
  (`mktemp -d`, im Folgenden `<tmp>`), nie ins Projekt.
- Schreibzugriffe unter `.claude/` (Antworten, Snapshot, Registry, Stempel,
  `.claude/README.md`) stuft Claude Code als sensibel ein und fragt sie einzeln ab — das
  ist erwartet, nie umgehen. Ohne Freigabe die Dateien in `<tmp>` vorbereiten und den
  Kopierbefehl nennen.
  Die folgenden Schritte rechnen dann mit dem vorbereiteten Stand: Die Skript-Befehle
  nehmen ihn per Option — `--answers <tmp>/…` (`detect`, `recipe-check`; `render` bekommt
  den Pfad ohnehin), `--registry <tmp>/…` und `--snapshot <tmp>/…` (Kopf des Skripts).
  Für den Snapshot den vorhandenen Ordner erst nach `<tmp>` kopieren, dann `snapshot --snapshot`
  dorthin schreiben lassen. Nie das Skript oder eine Kopie davon anpassen und keine
  Spiegelkopie des Projekts bauen.

## Kontext-Recovery

Bei Wiederaufnahme: zuerst das Protokoll dieses Laufs lesen (Protokoll des Laufs) — den
Pfad, den `log-start` genannt hat. Ist er nicht mehr bekannt, nicht raten: Ein Protokoll
mit `state: running` kann auch von einem früheren, unterbrochenen Lauf stammen. Dann die
Protokolle mit `state: running` in `private/template-migration/` des Projekts nennen und
fragen, welches zu diesem Lauf gehört. Was dort steht, ist entschieden und wird nicht neu
gefragt; ohne Protokoll die behandelten Projekte und Dateien aus dem Verlauf übernehmen.
`git status` im Projekt prüfen; ist `<tmp>` weg, ab Schritt 3 neu rendern und mergen
(Teil G: ab G1) — das Ergebnis ist dasselbe; zurückgestellte Hunks (A2 Schritt 5) dann
erneut zurückstellen, wie das Protokoll sie nennt, ohne Protokoll neu wählen. Beim ersten
offenen Punkt weitermachen.

---

## Ablauf — Template → Projekte

**Sitzungsmarke für den Stop-Hook:** Der Stop-Hook des Plugins erinnert an
`/coding-kit:step-done`, sobald ein Projekt ungesicherte Änderungen hat — mitten im
Abgleich passt das nicht. Deshalb vor dem ersten Schreiben in ein Projekt (A2 bis A6)
`sh <hook> mark-sync <projekt> ${CLAUDE_SESSION_ID}` — `<hook>` ist
`${CLAUDE_PLUGIN_ROOT}/hooks/stop-reminder.sh`, in Shell-Befehlen der aufgelöste Pfad.
Solange die Marke gilt (diese Sitzung, bis zum nächsten Commit), zeigt der Hook nur eine
Notiz, dass die Commit-Frage am Ende kommt. Am Ende des Laufs für dieses Projekt — nach
der Commit-Frage, wie auch immer sie ausgeht, und bei Abbruch —
`sh <hook> clear-sync <projekt>`. Scheitert `mark-sync` (Exit 1 oder 2, etwa weil die
Sitzungs-ID nicht eingesetzt wurde), ohne Marke weiter: Der Hook erkennt den Abgleich
dann erst an Snapshot und Stempel. Keine Marke setzen die Modi `status` (schreibt
nichts) und `revise` (endet ohne Commit-Frage); Teil G schreibt nicht in Projekte.

**Protokoll des Laufs:** Jeder Lauf, der ein Projekt bearbeitet — A2 bis A6 und
`revise` —, führt ein Protokoll in `private/template-migration/` des Projekts; `status`
und Teil G führen keins, bei `alle` hat jedes Projekt sein eigenes. Git ignoriert es, der
Skill schreibt es ohne eigene Frage. Es hält fest, was der Lauf getan hat und warum, und
übersteht eine Verdichtung des Kontexts (Kontext-Recovery).

1. **Öffnen**, sobald A1 das Projekt bestimmt hat, vor seinem ersten Schritt:
   `sh <skript> log-start <projekt> <art>` — `<art>` sind die Teile des Laufs aus A1,
   kommagetrennt: `sync` (A2), `migration` (A3), `features` (A4), `host` (A6), `revise`.
   Die Zeile `log` nennt den Pfad des Protokolls (`<log>`); ihn für den ganzen Lauf
   behalten. Nennt die Zeile `previous` den Zustand `running`, wurde der vorige Lauf
   unterbrochen — das in einem Satz sagen. `not-ignored` → in einem Satz sagen, dass
   dieser Lauf kein Protokoll bekommt, weil Git den Ordner nicht ignoriert (die
   `.gitignore` der Vorlage enthält `private/*`), und ohne Protokoll weitermachen.
   Nur mit Protokoll: Liegt dort eine `proposals.md`, jeden Vorschlag darin gegen die
   CHANGELOG-Einträge über seiner `kit-version` halten: Enthält das Kit ihn inzwischen,
   den Abschnitt entfernen — sonst bleibt die Datei, wie sie ist — und im Protokoll
   nennen.
2. **Schreiben** — in der Antwortsprache, nur unten anhängen: nie mitten in der Datei
   einsortieren, nie den Kopfblock ändern (den setzt das Skript). Erreicht der Lauf einen
   Schritt, kommt eine Überschrift mit ihm dazu (etwa `## A2.5 Dateien`). Jede
   Entscheidung kommt gleich nach ihr hinein, nicht gesammelt am Ende, als eine Zeile:
   Ort (Ziel, Zone oder Fragment), Klasse bzw. Zustand, Aktion (übernommen, Projekt
   behalten, zusammengeführt, umgezogen, Hunks zurückgestellt, angelegt, entfernt,
   diesmal nicht, dauerhaft abgelehnt, übersprungen), wer entschieden hat (Nutzer,
   Default, Skript) und der Grund. Dazu die Tabellen von `merge` und `zones` ohne die
   `identical`-Zeilen wörtlich als Codeblock, Warnungen und Verweigerungen der Skripte,
   die Ergebnisse der Prüfungen (`result-check`, `recipe-check`, `lock-check`,
   `just check`), der Ausgang der Commit-Frage, abgebrochene Schritte und offene Fragen.
   Nicht hinein: Empfehlungen, Diffs, Dateiinhalte, Werte von Secrets — nur Pfade, Namen,
   Klassen, Zählungen und Gründe.
3. **Kit-Vorschläge** — mit Protokoll startet der Lauf propose-to-template (A2 Schritte
   2, 5 und 6) im Dateimodus mit `private/template-migration/proposals.md` des
   Projekts; ohne Protokoll (`not-ignored`) gibt er den Vorschlag wie bisher im Chat aus.
   Merkt der Lauf, dass eine Anweisung dieses Skills nicht passt oder ein Skript des
   Plugins sich falsch verhält, startet er propose-to-template ebenso, mit der Art
   „Fehler im Kit“ (Skill und Schritt bzw. Skript und Befehl, was geschah, was zu
   erwarten war). Jeder Vorschlag kommt mit Titel ins Protokoll, auch einer, der schon
   eingetragen war. Teil G gehört zu keinem Projekt — seine Vorschläge bleiben im Chat.
4. **Schließen** nach der Commit-Frage (A2 Schritt 11; mit dem Argument `features` A4
   Schritt 8), wie auch immer sie ausgeht, mit `revise` nach Schritt 10 und bei jedem
   Abbruch des Laufs — der Nutzer hält an, der Wechsel mit dem Argument `host` scheitert
   (A6 Schritt 4), ein Fehler beendet den Lauf. Ein Schritt, der scheitert, während der
   Lauf weitergeht (etwa ein Umzug aus A2 Schritt 2), ist ein abgebrochener Schritt: Er
   kommt ins Protokoll, das offen bleibt.
   Zuerst die **Übersicht** anhängen, gebildet aus den Einträgen der Datei, nicht aus
   dem Gedächtnis: Konkretisierungen (`template:adapt`, Platzhalter, optionale Blöcke),
   neue, geänderte und ausgetragene Registry- und Override-Zeilen, „diesmal nicht“,
   offene Fragen und abgebrochene Schritte — bei Abbruch mit dem Stand bis dahin. Dann
   `sh <skript> log-end --proposals <projekt> <log> <complete|aborted> <check>`:
   `<check>` ist das Ergebnis des letzten `just check` dieses Laufs (`green`, `red`) —
   ohne justfile das der eigenen Checks des Projekts (A2 Schritt 11) —, ohne eines
   `not-run`; liegen die Antworten noch in `<tmp>` (§ 0), zusätzlich
   `--answers <tmp>/…`. `--proposals` gehört in jeden Lauf, denn jeder prüft die
   Vorschläge (Punkt 1): Es setzt den Kopfblock der `proposals.md` mit Datum, Lauf und
   Zahl; ohne die Datei meldet es `proposals missing`. Danach `clear-sync`.
5. **Vergleich anbieten** — nach dem Schließen eines Laufs, der vollständig endet
   (`complete`; nach einem Abbruch nicht), und am Ende des Modus `status`; `global`
   allein fragt nicht. Vorher
   `git -C <projekt> check-ignore -q private/template-migration/comparison.md`: Scheitert
   das, entfällt die Frage, denn compare-template könnte den Bericht nicht schreiben.
   - **Frage** ohne Vorauswahl und ohne empfohlene Antwort: ob das Projekt jetzt
     vollständig mit dem aktuellen Template verglichen werden soll — unabhängig von
     Snapshot und früheren Läufen, mit dem Bericht in
     `private/template-migration/comparison.md`; der erste Vergleich eines Projekts dauert
     länger. Nur auf ein ausdrückliches Ja startet Claude compare-template, mit dem
     Projekt, `<log>` und — hat der Lauf sie nicht ins Projekt geschrieben — den Antworten
     und der Registry aus `<tmp>`. Ohne Ja kein Vergleich.
   - **`alle`:** nicht je Projekt, sondern einmal nach dem letzten (A1): eine Frage mit
     Auswahl der bearbeiteten Projekte, für die die Bedingungen oben gelten (Lauf
     vollständig, Git ignoriert den Pfad), keins vorausgewählt; gilt das für keins,
     entfällt die Frage. Danach je gewähltes Projekt ein Vergleich mit seinem `<log>` und
     seinem `<tmp>`. Bei leerer Auswahl kein Vergleich und kein Wort mehr dazu.

### A1. Projekte bestimmen

- **Standard:** das Projekt im aktuellen Ordner (siehe Argumente).
- **`alle`:** GitHub-Discovery über das Marker-Topic
  (`gh search repos "user:$(gh api user --jq .login) topic:coding-kit" --json name`) —
  nur mit angemeldetem `gh` (`gh auth status`), sonst als übersprungen ausweisen (Hinweis
  `gh auth login`) — plus lokale Ordner unter `$CODING_KIT_PROJECTS_DIR` mit
  `.claude/template-version`, `features/INDEX.md` oder (altes Format) `PROGRESS.md` mit
  FEATURE-INDEX. Liste zeigen, Auswahl bestätigen lassen; nur lokale Checkouts bearbeiten
  (fehlt einer: klonen anbieten).
- Je Projekt: Liegen `.claude/template-answers` **und** `.claude/template-base/` vor →
  A2. Sonst zuerst A3 (Migration), dann A2. Hat das Projekt noch das **alte
  Dokumentmodell** (`PROGRESS.md` mit FEATURE-INDEX, keine `features/INDEX.md`), gehört
  A4 in den Lauf: nach A2 Schritt 5 (der Merge bringt `scripts/features-index.sh` und
  `features/F-000-template.md`), vor Schritt 6. Die Skills ab 2.0.0 arbeiten erst danach
  wieder mit dem Projekt. Diese Teile sind die Art des Laufs im Protokoll (Protokoll des
  Laufs).
- **Nach dem letzten Projekt:** die Frage nach dem Vergleich (Protokoll des Laufs,
  Punkt 5) — bei `alle` einmal für alle bearbeiteten Projekte —, dann Teil G, sofern die
  globalen Kit-Regeln eingerichtet sind oder eine alte Kit-Kopie da ist (G1); sonst kein
  Wort dazu. `revise` lässt G aus.

### A2. Abgleich

1. **Stand zeigen:** Stempel (`.claude/template-version`) und das **Update-Fenster** aus
   dem CHANGELOG: von jedem Release über dem Stempel bis zur aktuellen Version nur den
   Abschnitt `### Template`; Stempel unter 1.0.0 nehmen zusätzlich die Einträge über dem
   Stempel aus dem eingefrorenen Abschnitt „project-template bis 0.16.0" — den Abschnitt
   „coding-kit-Plugin bis 0.20.0" nie lesen, seine Nummern gehören zu einer anderen Reihe.
   **Kein Abbruch bei aktuellem Stempel:** Antworten können sich geändert haben (z. B.
   eine Lizenz gewählt), deshalb laufen Rendern und Merge immer.
2. **Antworten prüfen:** `.claude/template-answers` lesen und mit dem Projekt
   abgleichen — Sichtbarkeit (nur auf einem Host mit Sichtbarkeit und angemeldeter CLI,
   `${CLAUDE_PLUGIN_ROOT}/template/MANIFEST.md` § Hosts: auf `github`
   `gh repo view --json visibility`; ohne Remote `private`; bei `git` oder ohne Anmeldung
   gilt der Wert der Antworten, der Abgleich ist ausgewiesen übersprungen; auf `azure`
   immer `private` — Azure DevOps hat keine öffentlichen Projekte, der Renderer lehnt
   `public` dort ab; eine Prämisse des Aufrufers gilt vor allem), Languages-Block der
   Projekt-CLAUDE.md (`LANG_*`), Lizenz (Lizenzdateien, siehe unten), Modul
   (justfile-Kopf, `mise.toml`), Graphiti-Block der CLAUDE.md (`OPTIONAL` enthält
   `graphiti`), Fragmente im Slot (`FRAGMENTS` = die Fragmente im Slot ohne das
   Modul-Fragment und ohne die im `MODULE.md` deklarierten; fehlt der Slot, sagt er
   darüber nichts, und `FRAGMENTS` bleibt, wie es ist — siehe Erkennung).
   Unterschiede zeigen und je Wert fragen, welcher gilt; die Antworten-Datei nur nach
   Bestätigung ändern. Die Prämisse eines Aufrufers rendert nur diesen Lauf, sie ändert
   die Datei nicht.

   **Host** (`sh <skript> host <projekt>`, `MANIFEST.md` § Hosts):
   - Fehlt `HOST` und schlägt der Remote `github` vor → `HOST=github` eintragen, ohne
     eigene Frage, und im Bericht nennen; am Render ändert sich nichts.
   - Fehlt `HOST` und schlägt der Remote `azure` vor → `HOST=azure` eintragen, ohne
     eigene Frage, und im Bericht nennen. Steht `VISIBILITY=public` in den Antworten,
     den Unterschied zeigen: Azure DevOps hat keine öffentlichen Projekte — nach
     Bestätigung `VISIBILITY=private` (die public-only-Dateien kommen in Schritt 4 als
     `removed`), sonst bleibt `HOST` leer und die Frage kommt beim nächsten Lauf wieder.
     Die Azure-Dateien (`azure-pipelines.yml`, `.azuredevops/pull_request_template.md`)
     kommen in Schritt 4 als `new` und werden je Datei bestätigt; die GitHub-Dateien, die
     das Projekt als Alt-Projekt bisher hatte, kommen als `removed`. Der Bericht nennt die Schritte im
     Web wie `/coding-kit:new-project` im Abschlussbericht (Pipeline registrieren, Agent,
     Renovate).
   - Fehlt `HOST` sonst → fragen: **bei Git bleiben** (`HOST=git`; Empfehlung, wenn
     `unsupported` einen erkannten, noch nicht unterstützten Host meldet — mit dem
     Hinweis, dass er später kommt) oder **umziehen** auf einen Host aus § Hosts → A6.
     Bei Git bleiben heißt: Die GitHub-Dateien, die das Projekt bisher hatte, kommen in
     Schritt 4 als `removed` und werden je Datei zum Entfernen angeboten.
   - Meldet `host` einen Widerspruch (`mismatch`) → anbieten, `HOST` dem Remote
     anzugleichen: auf den Host, den der Remote vorschlägt (ein noch nicht unterstützter
     oder fremder Server zählt als `git`) — nach A6, Fall „Remote schon umgezogen";
     ohne Zustimmung bleibt `HOST`.
   - Scheitert der Umzug oder bricht der Nutzer ab, bleibt `HOST` leer — die Frage kommt
     beim nächsten Lauf wieder. Mit `status` nur berichten.

   **Lizenz** — aus den Lizenzdateien im Projektordner (`MANIFEST.md` § Policies):

   | Gefunden | Lizenz |
   |----------|--------|
   | `LICENSE-MIT` und `LICENSE-APACHE`, keine `LICENSE` | `MIT OR Apache-2.0`; `Apache-2.0 OR MIT` in den Antworten gilt als gleich |
   | nur `LICENSE` | die Lizenz ihres Texts |
   | keine der drei | `TBD` |
   | nur eine der beiden Dateien, oder sie neben einer `LICENSE` | nicht raten: zeigen und fragen |

   Zwei vorhandene Lizenzdateien ergeben nie `TBD`. Passt die Lizenz aus den Dateien nicht
   zu `LICENSE_SPDX` — etwa `MIT OR Apache-2.0` in den Antworten, aber nur eine
   `LICENSE` —, das hier melden, also bevor der Merge `CONTRIBUTING.md` nach den Antworten
   anbietet, und fragen: `/coding-kit:choose-license` (legt die Lizenzdateien an oder
   wechselt die Lizenz; danach diesen Lauf fortsetzen), die Antworten an die Dateien
   angleichen, oder für diesen Lauf so lassen — dann verweist `CONTRIBUTING.md` womöglich
   auf Lizenzdateien, die fehlen. Lizenzdateien legt dieser Skill nie an und löscht sie
   nie.

   **Repo-Schutz** — zwei Rulesets ohne Ausnahmen für den Standard-Branch und die Tags
   `v*` und unveränderliche Releases (`MANIFEST.md` § Hosts, Absatz Repository
   protection). Nur auf `github` mit angemeldetem `gh`; sonst als übersprungen ausweisen
   (ohne Anmeldung mit dem Hinweis `gh auth login`). `sh <schutz> check <projekt>` liest
   nur — `<schutz>` ist `${CLAUDE_PLUGIN_ROOT}/scripts/repo-protection.sh`, in
   Shell-Befehlen der aufgelöste Pfad. Endet es mit Exit 1 — kein Repo oder Remote, ein
   Fehler von `gh`, eine unerwartete Antwort —, die Meldung zeigen, den Repo-Schutz als
   übersprungen ausweisen und weitermachen; der Lauf scheitert daran nie (Ausnahme: die
   Prämisse `public`, unten). Sonst entscheiden die Zeile `protection` und der Block
   `repo-protection` in `OPTIONAL`:

   | `protection` | Block in `OPTIONAL` | Der Lauf |
   |--------------|---------------------|----------|
   | `active` | ja | nichts zu tun |
   | `active` | nein | bietet den Block an _(Default: aufnehmen)_; steht eine Rules-Zeile `setting:repo-protection` da, sagt er, dass der Schutz trotz Ablehnung aktiv ist, und bietet an, die Zeile auszutragen und den Block aufzunehmen — hier, damit der Render ihn schon enthält |
   | `missing`, `partial` | ja | zeigt, was fehlt oder abweicht (die Zeilen `ruleset` und `immutable-releases`, etwa ein nach einem Notfall abgeschaltetes Ruleset), und bietet an: **wiederherstellen** _(Default)_, **Block entfernen** oder **diesmal nicht** |
   | `missing`, `partial` | nein | mit Rules-Zeile `setting:repo-protection` nichts; sonst die Frage unten |
   | `unavailable` | ja | zeigt GitHubs Meldung — etwa ein Repo, das in den Settings privat gestellt wurde, im Free-Plan — und bietet an: **Block entfernen** _(Default)_ oder **diesmal nicht** |
   | `unavailable` | nein | nur ein Hinweis: Der Schutz kommt mit go-public oder einem bezahlten Plan |

   **Die Frage** (Schutz fehlt, kein Block, keine Ablehnung): in einfachen Worten sagen,
   was der Schutz bewirkt — niemand kann den Standard-Branch löschen oder per Force-Push
   überschreiben und keinen Tag `v*` verschieben oder löschen; ein veröffentlichtes
   Release lässt sich nicht austauschen; die `CONTRIBUTING.md` bekommt den Notfallweg —
   und drei Antworten anbieten _(Default: diesmal nicht — es speichert nichts)_. **Ja** →
   einrichten (unten). **Dauerhaft nein** → Rules-Zeile `setting:repo-protection` mit
   Grund; danach fragt kein Lauf mehr. **Diesmal nicht** → nichts speichern, der nächste
   Lauf fragt wieder.

   **Einrichten** (Ja oder wiederherstellen — ein Schritt nach außen, die Antwort ist
   seine Freigabe): `sh <schutz> apply <projekt>`. Nur wenn es mit `protection active`
   endet (Exit 0), kommt `repo-protection` in `OPTIONAL`; sonst die Ausgabe zeigen und
   nichts eintragen. Beim ersten Einrichten einmal sagen, dass Releases von vorher
   änderbar bleiben — GitHub schützt nur künftige. Zeilen `other` (Rulesets, die nicht
   vom Kit sind) nur nennen: Das Skript ändert sie nie.

   **Prämisse `public`** (go-public vor dem Übergang): Der Schutz entsteht erst nach dem
   Übergang, deshalb gilt die Tabelle nur, wenn `check` `active` meldet. In jedem anderen
   Fall — `unavailable`, `missing`, `partial`, oder Exit 1, weil es noch kein Repo gibt —
   gilt: Steht der Block schon in `OPTIONAL`, bleibt er; mit Rules-Zeile nichts; sonst
   die Frage nach dem Schutz nach dem Übergang _(Default: ja)_. Ja → `repo-protection` in
   `OPTIONAL`, ohne `apply` — go-public richtet den Schutz nach dem Übergang ein;
   dauerhaft nein → die Rules-Zeile; diesmal nicht → nichts.

   Jede Entscheidung ist eine Zeile im Protokoll des Laufs. Mit `status` nur berichten.

   **Abhängigkeits-Updates** — die Stufe `DEPENDENCY_UPDATES` der Antworten
   (`MANIFEST.md` § Answers und § Hosts, Absatz Dependency updates), nach dem Host oben.
   `sh <updates> check <projekt>` liest, ob sie greift, und ändert nichts — `<updates>`
   ist `${CLAUDE_PLUGIN_ROOT}/scripts/dependency-updates.sh`, in Shell-Befehlen der
   aufgelöste Pfad; sein Kopf beschreibt Zeilen und Exit-Codes. Liegen die Antworten noch
   in `<tmp>` (§ 0), gehört `--answers <tmp>/…` vor `check` bzw. `apply`. Die Zeilen
   `host` und `level` stehen vorn, auch wenn `check` danach scheitert. Der Ausgang, in
   dieser Reihenfolge:

   - **Stufe abgelehnt** (Exit-Code 1 ohne Zeile `level`; die Meldung sagt, dass der Host
     die Stufe der Antworten nicht bietet — etwa nach einem Host-Eintrag oben) → nach
     einer Stufe des Hosts fragen — Vorschlag: die höchste, die nicht über der bisherigen
     liegt — und sie nach Bestätigung eintragen, vor dem Rendern; sonst lehnt auch der
     Render ab. Dann `check` erneut.
   - **Stufe fehlt** (Zeile `level … default`: Schlüssel fehlt oder ist leer), wie auch
     immer `check` danach ausgeht → eine Stufe vorschlagen: Liegt `renovate.json` im
     Projekt → `all`; sonst nach den Schaltern aus `check`, sofern es sie lesen konnte —
     Sicherheitsupdates an (`on` oder `paused`) → `security`, Warnungen an → `alerts`;
     sonst die Vorauswahl `sh <skript> default-updates <config>/coding-kit.env
     <host>` (`<config>` wie G1); auf `git` nur `none`. Eine Renovate-Konfiguration unter
     anderem Namen (`.renovaterc`, `.renovaterc.json`, `renovate.json5`,
     `.github/renovate.json` …) zählt dabei nicht; der Bericht nennt sie. Angeboten werden
     nur die Stufen des Hosts, je mit einem Satz wie in `/coding-kit:new-project`
     Schritt 2.2. Nach Bestätigung `DEPENDENCY_UPDATES` eintragen, vor dem Rendern, und
     `check` erneut; ohne Bestätigung bleibt der Schlüssel leer, der Render bleibt wie
     bisher (`all` auf `github` und `azure`, `none` auf `git`), und der nächste Lauf
     fragt wieder.
   - **Exit-Code nicht 0** (jeder andere Fehler, etwa kein Remote oder ein Fehler von
     `gh`) → die Meldung zeigen und die Prüfung als übersprungen ausweisen; der Lauf geht
     weiter.
   - **`result skipped gh-login`** → übersprungen, mit dem Hinweis `gh auth login`.
   - **`result ok`** → nichts zu tun.
   - **`result unknown`** (Azure ohne Branches `renovate/`) → keine Frage: Mit Freigabe im
     Dashboard entstehen keine Branches. Der Bericht nennt, woran man Renovate im Web
     erkennt, wie `/coding-kit:new-project` im Abschlussbericht.
   - **`result mismatch ASPEKTE`** → je Aspekt fragen:
     - `alerts=off`, `security-updates=…` → **angleichen** _(Default)_:
       `sh <updates> apply <projekt>` — ein Schritt nach außen, die Antwort ist seine
       Freigabe; es setzt die Schalter auf den Stand der Stufe und liest zurück —,
       **Stufe ändern** oder **diesmal nicht**.
     - `renovate=inactive` (Stufe `all`, Renovate läuft nicht) → die zwei möglichen
       Gründe und den Weg zu den App-Einstellungen wie `/coding-kit:new-project` § 4f,
       Renovate prüfen; dann **erneut prüfen**, **Stufe ändern** oder **diesmal nicht**.
       Sind die Sicherheitsupdates dabei an, ist das der Übergang: kein Angebot, sie
       abzuschalten, bis Renovate läuft; der Bericht nennt es.
     - `renovate=active`, `onboarding` (eine andere Stufe als `all`, aber die
       Renovate-App erfasst das Repo) → **angleichen** heißt hier: den Onboarding-PR
       ungemergt schließen bzw. das Repo in den App-Einstellungen abwählen — die Schritte
       nennen, das macht der Nutzer, nie das Kit; danach erneut prüfen. Sonst **Stufe
       ändern** (etwa auf `all`) oder **diesmal nicht**.
   - **Stufe ändern** — aus einer der Fragen oder ohne Anlass mit dem Argument
     `Stufe <stufe>`: nur Stufen des Hosts; `DEPENDENCY_UPDATES` nach Bestätigung
     ändern, vor dem Rendern. Schritt 4 bietet `renovate.json` dann als `new` (Wechsel auf
     `all`) bzw. `removed` (Wechsel weg von `all`) an; nach Schritt 5 auf `github` `apply`
     und `check`. Beim Wechsel weg von `all` vorher sagen: Erfasst die Renovate-App das
     Repo, öffnet sie ohne `renovate.json` einen Onboarding-PR — das Repo deshalb in den
     App-Einstellungen abwählen, einen solchen PR ungemergt schließen.
   - **`.github/dependabot.yml`** im Projekt → der Bericht nennt sie; bei `all` mit dem
     Hinweis, dass Dependabot und Renovate dann doppelte Pull Requests öffnen können.
     Dependabot statt Renovate für alle Updates ist keine Stufe des Kits.
   - **Berichtszeile** (jeder Lauf, auch `status`): Stufe und Zustand (`ok`, die
     Abweichungen, unbekannt, übersprungen mit Grund, der Übergang); auf `github` bei
     laufendem Renovate das Datum der letzten Dashboard-Änderung, die wartenden
     Freigaben (`pending`) und die offenen Warnungen (`open-alerts`) — die beiden nur,
     wenn mehr als null. Nennt die Zeile `renovate` `stale` (Dashboard oder Update-PRs
     seit mehr als 30 Tagen unverändert): empfehlen, im Dashboard das Kästchen für einen
     neuen Lauf anzuhaken; ändert es sich danach nicht, erfasst die App das Repo
     vermutlich nicht mehr. Bei `none` steht dort nur die Stufe.

   Jede Entscheidung ist eine Zeile im Protokoll des Laufs. Mit `status` nur berichten:
   keine Frage, kein Eintrag, kein `apply`.

   **Erkennung** (jeder Lauf, nach den Antworten, vor dem Rendern): `sh <skript> detect
   <template> <projekt>` gleicht die Signale des Projekts mit den Modulen und dem
   Fragment-Katalog des aktuellen Templates ab (`MANIFEST.md` § Detection) — so kommt
   an, wofür das Template inzwischen Vorlagen hat, auch für längst Genutztes. `covered`
   nur zählen, `declined` nur auflisten (Schritt 10).

   **Zuerst der Slot:** Beginnt die Ausgabe mit `slot <datei> missing` oder `broken`,
   fehlt in der `CODING-STANDARDS.md` der Platz für die Fragmente (das Markerpaar
   `module:coding-standards`) oder einer der beiden Marker. Ohne ihn erreicht kein Fragment
   das Projekt, auch keins, das sein Modul mitbringt; der Merge fragt dazu nichts, die
   Datei ist dort oft `project-only`. Das sagen und vor jeder Frage zu einem Fragment
   fragen, ob der Slot repariert werden soll _(Default: ja)_:
   - **Ja** → repariert wird in Schritt 6, nach dem Merge, denn der bringt den Slot
     manchmal schon zurück. Fragmente, die das Modul deklariert oder die schon in
     `FRAGMENTS` stehen, kommen damit von selbst — nicht einzeln danach fragen; alle
     übrigen wie unten.
   - **Nein** → speichert nichts, der nächste Lauf fragt wieder. In diesem Lauf kommt kein
     Fragment in `FRAGMENTS`: die fehlenden und die offenen Eigenschaften nur nennen.
   - Nimmt eine `skip`-Zeile der Registry die Datei aus dem Abgleich: nicht fragen, sonst
     wie bei Nein.

   Je `missing`:
   - **Fragment:** anhängen anbieten. Bei Zustimmung kommt es in `FRAGMENTS` der
     Antworten, sofern das `MODULE.md` es nicht selbst deklariert, damit der Render es
     enthält und Schritt 6 es anhängt — samt Begleithandlung (`/choose-stack`
     § Begleithandlungen). **Dauerhaft ablehnen** →
     Rules-Zeile `fragment:NAME` mit Grund; **diesmal nicht** → nichts speichern, der
     nächste Lauf bietet wieder an.
   - **Modul:** Module wechselt dieser Skill nicht — nach dem Lauf
     `/coding-kit:choose-stack` empfehlen. **Als Werkzeugsprache dauerhaft ablehnen** →
     Rules-Zeile `module:NAME` (was das Projekt stattdessen tut, mit Grund) und
     `keep`-Zeilen für die managed Dateien der handgebauten Toolchain; **diesmal nicht**
     → nichts speichern.

   Je `characteristic`-Zeile `open` (ein Eigenschafts-Fragment, über das das Projekt noch
   nicht entschieden hat — kein Fund, sondern eine Frage): die Eigenschaft aus der Zeile
   fragen, mit dem Namen des Fragments, und drei Antworten anbieten _(Default: diesmal
   nicht — es speichert nichts)_. **Ja** → wie ein fehlendes Fragment oben: in
   `FRAGMENTS`, Schritt 6 hängt es an, samt Begleithandlung. **Dauerhaft nein** →
   Rules-Zeile `fragment:NAME` mit Grund; danach meldet die Erkennung es als `declined`.
   **Diesmal nicht** → nichts speichern, der nächste Lauf fragt wieder. Jede Antwort ist
   eine Zeile im Protokoll des Laufs, auch die zum Slot.

   Je `workspace`-Zeile `uncovered` (das Projekt ist ein Workspace, also mehrere Pakete in
   einem Repo, und das Modul aus der Zeile deckt ihn nicht ab): nur melden, mit allen
   Fundorten — keine Frage, keine Rules-Zeile, kein Vorschlag ans Template, denn das Kit
   kennt die Grenze. Dazu, was es heißt: Die Rezepte des Moduls sind für das Paket im Root
   gemacht, nur sein Lizenz-Gate prüft alle Pakete. Auch das gilt nur, wenn das Projekt
   dieses Modul hat und der Fundort die Bedingung in der Zeile `Not covered:` von
   `<template>/modules/<modul>/MODULE.md` erfüllt; sonst sagen, dass es diese Pakete nicht
   prüft.

   Je `tool`-Zeile `unknown` (das Template hat für das Tool weder Modul noch Fragment):
   melden und anbieten — **dem Template vorschlagen** → den Hintergrund-Skill
   `propose-to-template` mit dem Fund starten (Art Tool, Name, mise-Datei; mit Protokoll
   im Dateimodus, Protokoll des Laufs Punkt 3);
   **dauerhaft ablehnen** (das Tool braucht keine Konvention) → Rules-Zeile `tool:NAME`
   mit Grund; **diesmal nicht** → nichts speichern. Ins Projekt kommt dadurch nichts.
3. **Template rendern:** `sh <skript> render <template>
   <projekt>/.claude/template-answers <tmp>/render`.
4. **Mergen:** `sh <skript> merge <projekt> <tmp>/render <tmp>/out` — die Tabelle zeigen
   (nur Zeilen, die nicht `identical` sind, dazu deren Anzahl; nach einem Wechsel der
   Abhängigkeits-Updates in Schritt 2 steht `renovate.json` dort als `new` bzw.
   `removed`), eine Warnung des Skripts mit ihr (etwa: Projekt unterhalb der Wurzel
   seines Repos, dann fehlen die `unignored`-Zeilen aus Schritt 5). Das fünfte Feld
   zählt die Hunks, die ein früherer Lauf zurückgestellt hat: Der Merge bietet sie
   wieder an, und Schritt 5 zeigt dazu ihre Einträge aus
   `.claude/template-base/<Ziel>.deferred` (je Hunk Datum, Grund und Hunk).
   Bietet er einen davon nicht mehr an, hat das Template die Änderung zurückgenommen oder
   das Projekt sie übernommen; Schritt 9 räumt den Eintrag dann weg. Hat das Template die
   Stelle erneut geändert, bietet der Merge die neue Fassung an — den alten Eintrag dazu
   als Hinweis zeigen. **Zuerst `ignored`:** Git ignoriert die Projektfassung, und sie
   weicht vom Template ab — sie enthält vermutlich private Inhalte (etwa Notizen in
   `private/README.md`). Nie übernehmen oder überschreiben, vor Schritt 5 je Datei klären:
   **umbenennen** auf einen Namen, den die `.gitignore` weiter ignoriert (etwa
   `private/notes.md`; nach OK mit `mv`), dann diesen Schritt mit einem frischen
   `<tmp>/out` wiederholen — **oder** als `skip` vormerken (Schritt 10), wenn das Projekt
   die Datei bewusst ignoriert und das Template sie nicht anlegen soll.
5. **Je Datei entscheiden.** Das Ergebnis liegt in `<tmp>/out/<Ziel>`; übernehmen heißt,
   es von dort ins Projekt zu kopieren. Hält der Nutzer die Projektfassung für besser als
   das Template: `propose-to-template` mit dem Fund starten (managed Datei, Ziel, Diff;
   mit Protokoll im Dateimodus, Protokoll des Laufs Punkt 3).
   **Registry-Zeilen:** Wo dieser Skill eine Zeile anbietet (hier und in Schritt 10), sagt
   er dazu, was sie bewirkt: Eine Zeile mit leerer Art oder `adapt` ändert keine Datei und
   nicht den Merge, sie dokumentiert nur den Grund; `keep` lässt das Projekt bei
   Konflikten gewinnen, `skip` nimmt die Datei aus dem Abgleich. Dauerhaft abgelehnt wird
   eine Template-Änderung durch den Snapshot (Schritt 9), nicht durch die Zeile.
   **Hunks zurückstellen** — wenn der Nutzer einen Teil einer Template-Änderung jetzt
   will und einen Teil noch nicht; bei `template-only`, `merged`, `kept` und `conflict`
   nach der Auflösung, nicht bei `two-way` (ohne Basis verweigert `defer`).
   `sh <skript> hunks <projekt> <tmp>/out <Ziel>` zeigt die Hunks des Diffs Projekt →
   Ergebnis nummeriert. Der Nutzer nennt die Nummern, die warten sollen, und einen Grund
   in einer Zeile; dann `sh <skript> defer <projekt> <tmp>/render <tmp>/out <Ziel>
   '<Grund>' <Nummern…>` (in der Migration mit
   `--base <tmp>/base`, Stellvertreter wie § 0; ein Apostroph im Grund wird `'\''`). Es
   schreibt das Ergebnis ohne diese Hunks nach `<tmp>/out/<Ziel>` und bereitet die Basis
   vor, die Schritt 9 setzt — danach den Diff Projekt → neues Ergebnis zeigen und
   übernehmen. Zurückgestellt ist nicht abgelehnt: Der nächste Lauf bietet die Hunks mit
   Datum und Grund wieder an; eine Registry-Zeile braucht es dafür nicht. Verweigert
   `defer` (ein Hunk grenzt an eine eigene Änderung des Projekts, oder der nächste Merge
   brächte das Ergebnis nicht zurück), die Meldung zeigen und übernehmen oder die ganze
   Datei **diesmal nicht** anbieten. Anders wählen: Schritt 4 in ein frisches `<tmp>/out`
   wiederholen und dort auch die Rückstellungen der anderen Ziele dieses Laufs neu
   treffen — Schritt 9 nimmt die vorbereiteten Basen nur aus diesem einen Verzeichnis.
   - `unignored` (keine Datei des Templates): Git ignoriert die Datei heute, mit dem
     Ergebnis der `.gitignore` nicht mehr — `git add -A` nähme sie mit. Die Liste zeigen,
     **bevor** die `.gitignore` angeboten wird; bei einem `conflict` der `.gitignore` gilt
     sie für die Auflösung zugunsten des Templates, bei `missing` für die
     wiederhergestellte Template-Fassung. Je Datei: **verschieben** an einen
     weiter ignorierten Ort (etwa nach `private/`; nach OK mit `mv`), **bewusst sichtbar
     machen** (sie gehört ins Repo) oder die `.gitignore` **diesmal nicht** übernehmen.
     Die `.gitignore` erst übernehmen, wenn jede dieser Dateien entschieden ist.
   - `template-only`, `merged`: Diff Projekt → Ergebnis zeigen; **übernehmen** / **Hunks
     zurückstellen** / **diesmal nicht** (beim nächsten Lauf wieder angeboten) /
     **dauerhaft ablehnen** (Registry-Zeile mit Grund). `merged` heißt auch ein Ergebnis,
     das dem Template gleicht, wenn das Projekt einen Teil der Template-Änderung schon
     hatte — der Diff zeigt dann den Rest. Bei einer **Liste** (die Template-Fassung trägt
     die Zeile `# template:union`, MANIFEST § Policies) steht im dritten Feld die Zahl der
     Konflikte, die das Skript mit beiden Seiten gelöst hat — das Projekt zuerst; den
     Diff dann daraufhin zeigen, ob eine überholte Projektzeile neben ihrem Ersatz steht.
   - `two-way` (keine Basis: Migration A3 (b), oder das Template bringt eine Datei neu,
     die das Projekt schon hat): Vor jeder Wahl `sh <skript> result-check <projekt>
     <tmp>/render <tmp>/out <Ziel>` laufen lassen und mit dem Diff Projekt → Ergebnis
     zeigen. Der Check zählt, was das Ergebnis gegenüber Projekt und Template ändert:
     `lost` (nur im Projekt, ginge verloren), `declined` (vom Template, fehlt im
     Ergebnis), `foreign` (öfter als im Projekt und öfter als im Template — auch die
     zweite Kopie einer Zeile, die beide haben, etwa `steps:` für einen weiteren Job),
     zum Schluss `total`. Hunks zurückstellen gibt es hier nicht (ohne Basis verweigert
     `defer`).
     - **Liste:** Das Ergebnis ist das Template und dahinter als Block die eigenen
       Zeilen des Projekts; der Check meldet `lost` 0. **übernehmen** / **diesmal nicht**
       / **dauerhaft ablehnen**.
     - **Sonst** ist das Ergebnis das Template allein, und die `lost`-Zeilen sind
       genau das, was nur das Projekt hat. Wahl:
       - **auf das Template umziehen** — empfohlen, sobald `lost` nicht 0 ist. Einen
         Vorschlag nach `<tmp>/umzug/<Ziel>` schreiben (das Ergebnis in `<tmp>/out` bleibt
         für „übernehmen“ stehen): die Datei aus `<tmp>/out/<Ziel>` — sie trägt schon
         den Slot-Inhalt des Projekts — mit ihren Zeilen unverändert und in ihrer
         Reihenfolge, dazu jeden eigenen Block des Projekts wörtlich an einer Stelle, an
         der die Datei gültig bleibt — ein Job unter `jobs:`, ein Abschnitt in Markdown,
         ein Schlüssel in seiner Tabelle. Setzen beide Seiten dieselbe Sache verschieden
         (eine Version, eine Option), nimmt der Vorschlag eine Seite und sagt, warum.
         Dann `result-check <projekt> <tmp>/render <tmp>/umzug <Ziel>` und den Diff
         Projekt → Vorschlag zeigen: Jede `lost`- und `foreign`-Zeile mit Grund nennen
         und ausdrücklich bestätigen lassen, sonst den Vorschlag anpassen und erneut
         prüfen; `declined`-Zeilen nennen — sie werden zur Abweichung (Schritt 10).
         Angenommen → nach `<tmp>/out/<Ziel>` kopieren und von dort übernehmen.
       - **übernehmen** (das Template allein): vorher die `lost`-Zeilen ausdrücklich
         nennen — „nur im Projekt, nach dem Übernehmen weg“ — und bestätigen lassen.
       - **diesmal nicht** (keine Basis, der nächste Lauf fragt wieder) / **dauerhaft
         ablehnen** (Registry-Zeile mit Grund; Schritt 9 setzt den Render als Basis, die
         Template-Zeilen, die das Projekt nicht hat, gelten danach als Abweichung).
   - `conflict`: die Konfliktblöcke zeigen (diff3: Projekt, Basis, Template), eine
     Auflösung vorschlagen und begründen; Wahl: **Vorschlag** / **Projekt** /
     **Template** / **als `keep` registrieren** (Projekt gewinnt, auch künftig) /
     **diesmal nicht**. Die gewählte Fassung nach `<tmp>/out/<Ziel>` schreiben —
     Konfliktmarker gelangen nie ins Projekt — und vor dem Übernehmen den Diff Projekt →
     Ergebnis zeigen: Die Template-Änderungen außerhalb der Konflikte kommen mit;
     **übernehmen** / **Hunks zurückstellen**.
   - `kept`: Diff Projekt → Ergebnis zeigen — die Template-Änderungen außerhalb der
     Konflikte kommen mit — und dazu, wo das Projekt gewonnen hat (`keep`-Zeile);
     **übernehmen** / **Hunks zurückstellen** / **diesmal nicht**.
   - `caught-up`: Projekt und Template sind gleich, nur die Basis ist älter — nichts zu
     übernehmen; eine vorhandene Registry-Zeile zum Austragen vormerken (Schritt 10).
   - `project-only`: nichts zu übernehmen; ohne Registry-Zeile entscheidet Schritt 10,
     ob es eine reine Ergänzung (`extends`) oder eine unregistrierte Abweichung ist.
   - `new`: den Inhalt zeigen und anlegen anbieten — oder als `skip` registrieren.
   - `never-had` (nur bei der Migration mit `--base`): Die Basis hat die Datei, das
     Projekt laut seiner Git-Historie nie — wie `new` behandeln, nicht wie eine Löschung.
   - `missing`: das Projekt hat die Datei gelöscht — den Inhalt der Template-Fassung
     zeigen und wiederherstellen anbieten oder als `skip` registrieren.
   - `removed`: Schritt 8 — außer das Ziel gehört zu einem anderen Host (Policy
     `host:NAME` im MANIFEST, etwa nach einem Wechsel auf `git`): dann je Datei
     **entfernen** anbieten; weicht die Datei ab oder hat sie eine `keep`-Zeile, vorher
     den Diff gegen die Basis zeigen. Abgelehnt → liegen lassen und im Bericht nennen.
     `skipped`: nur auflisten.

   Nach dem Übernehmen geänderte JSON-Dateien auf Gültigkeit prüfen (Schritt 11 prüft
   ohnehin `just check`). Bringt ein übernommener Text eine neue `template:adapt`-Stelle
   mit (etwa den privaten Meldeweg in `SECURITY.md` nach einem Host-Wechsel), sie mit dem
   Nutzer konkretisieren wie `/coding-kit:new-project` § 4b Schritt 3, den Marker
   entfernen und eine Zeile mit Art `adapt` in die Files-Tabelle vormerken (Schritt 10);
   lehnt er ab, bleibt der Marker stehen und der Bericht nennt die Stelle.

   **Pflicht-Rezepte der justfile** — in jedem Lauf, sobald die Dateien dieses Schritts
   übernommen sind, welche Klasse die justfile auch hatte: Eine alte justfile mit
   `keep`-Zeile ist oft `project-only` und käme sonst nie zur Sprache. `sh <skript>
   recipe-check <template> <projekt>` vergleicht sie mit dem Vertrag (`MANIFEST.md`
   § Module contract). Nur `present` und `called` → kein Wort dazu. Sonst je Lücke sagen,
   was sie bedeutet, und anbieten, sie zu schließen:
   - `recipe <name> missing` → ein Rezept fehlt, das die Skills beim Namen aufrufen.
     Angebot: das Rezept aus `<tmp>/render/justfile` samt seinen Kommentar- und
     Attributzeilen. Macht ein Rezept des Projekts unter anderem Namen dasselbe,
     stattdessen einen `alias` darauf. Gibt es im Projekt nichts dafür zu tun (etwa `dev` in
     einer Bibliothek), genügt ein Rezept, das das in einer Zeile sagt.
   - `gate <name> missing` → `check` ruft die Index-Prüfung, den Workflow-Lint oder das
     Lizenz-Gate nicht auf. Zuerst in das Rezept `check` schauen: Startet es die Prüfung
     über ein eigenes Skript oder in einem String (`sh -c "…"`), sieht `recipe-check` das
     nicht — das sagen und nichts anbieten. Sonst ist das Angebot die Zeile aus dem
     `check` des Renders. Fehlt `check` selbst, schließt sein Rezept beides.
   - Nennt das Skript einen Import mit einer Variablen im Pfad, hat es diese Datei nicht
     gelesen: vor einem Angebot dort nachsehen.
   - **Was dazugehört:** Braucht das Eingefügte mehr — eine Variable der justfile, ein
     Skript unter `scripts/`, eine Dev-Dependency —, kommt das in denselben Diff bzw.
     wird dabei genannt.
   - **einfügen** (Diff zeigen, nach OK; die übrigen Rezepte und die Registry-Zeile
     bleiben) / **diesmal nicht** (speichert nichts, der nächste Lauf nennt die Lücke
     wieder). Ein dauerhaftes Nein gibt es nicht. Danach `recipe-check` erneut laufen
     lassen; was offen bleibt, steht im Bericht und im Protokoll.
   - Wurde die justfile in diesem Schritt mit „diesmal nicht“ zurückgestellt: dazusagen,
     dass die Template-Fassung die Lücke schließt. Hat sie eine `skip`-Zeile: die Lücken
     nur nennen, ohne Angebot.
   - `justfile none` → das Projekt hat keine justfile und wollte sie in diesem Schritt
     nicht: nur nennen; für die Checks gilt dann Schritt 11.

   **Abhängigkeits-Updates nach einem Wechsel** (Schritt 2): auf `github` jetzt
   `sh <updates> apply <projekt>` und `check`, Ausgang wie dort.

   Altes Dokumentmodell → jetzt A4, dann weiter mit Schritt 6.
6. **Blöcke abgleichen — Fragmente im Slot.** Erst nach dem Kopieren aus Schritt 5, sonst
   überschreibt das Ergebnis den Merge der `CODING-STANDARDS.md`:
   `sh <skript> render --seeds <template> <projekt>/.claude/template-answers <tmp>/seeds`,
   dann `sh <skript> zones <projekt> <tmp>/seeds <tmp>/zones` (bei der Migration mit
   `--base <tmp>/base`, Stellvertreter wie § 0). Das Skript vergleicht die
   `fragment:NAME`-Blöcke im Slot (dieser Schritt) und die seed-Zonen (Schritt 7) mit dem
   Render und der Basis des letzten Syncs (`.claude/template-base/`, für seed-Dateien
   `<Ziel>.seed`) und wertet Marker, Override-Zeilen und die Stelle neuer Blöcke selbst
   aus. Diffs zeigen aus `<tmp>/zones/.zones/<Art>/<Name>.project` → `.template`; nie
   selbst Blöcke herausschneiden, einsetzen, entfernen oder abschreiben.
   **Übernehmen:** Das Ergebnis `<tmp>/zones/<Ziel>` enthält alle Blöcke mit `differs`,
   `new` und `removed`, bei `new-file` die ganze Datei aus dem Render. Sind genau diese
   angenommen, es ins Projekt kopieren; sonst `zones` mit den Namen der angenommenen
   Blöcke in ein frisches `<tmp>/zones-ok` laufen lassen und dieses Ergebnis kopieren —
   immer so, wenn eine `opted-out`-, `bare`-, `unconfirmed`- oder `deferred`-Zone hinein
   soll, denn die setzt das Skript nur per Name ein. Soll eine Zone an eine andere
   Stelle (Schritt 7), kommt je Zone `--at <Name> <Zeile>` vor `<projekt>` dazu, ebenso
   in ein frisches Verzeichnis. Lehnt `zones` ab, schreibt es nichts: die Meldung
   zeigen, nichts kopieren. Je Fragment-Zeile:
   - `differs` → Diff zeigen; **übernehmen** / **diesmal nicht**.
   - `new` → das `MODULE.md` deklariert es inzwischen, oder es kam aus der Erkennung
     (Schritt 2) nach `FRAGMENTS`: den Inhalt (`.template`) zeigen und Anhängen anbieten.
     Das Skript setzt es hinter seinen nächsten Vorgänger aus dem Render bzw. anstelle
     des Platzhaltertexts — nie umsortieren.
   - `override` → eine Override-Zeile schützt das Fragment: nicht anbieten. Steht statt
     `-` eine Zählung, hat das Template den Block seit dem letzten Sync geändert: den Diff
     `.base` → `.template` **zur Info** zeigen; übernommen wird von Hand.
   - `local` → kein Template-Pendant, **nie anfassen**. Steht der Name im Katalog
     (`modules/standards/<name>.md`), fehlt er nur in `FRAGMENTS` (Schritt 2); sonst
     auflisten mit dem Hinweis, dass dieses Set im Template fehlt, und anbieten, es dem
     Template vorzuschlagen (`propose-to-template` mit dem Fund starten, Block aus
     `.project`; mit Protokoll im Dateimodus, Protokoll des Laufs Punkt 3).
   - `unmarked` (kein Slot) oder `broken` (ein Marker des Slots oder des Fragments fehlt):
     Fehlt der Slot, gilt der nächste Absatz, nach einem Nein in Schritt 2 nur nennen. Fehlt
     ein Marker des Fragments, melden und die Reparatur von Hand anbieten. `identical` und
     `skipped` nur zählen.

   **Slot reparieren** — wenn Schritt 2 es vereinbart hat, auch wenn `zones` gar keine
   Fragment-Zeile nennt (etwa bei `docs-only`). Zuerst die Erkennung (`detect`)
   wiederholen: Ohne `slot`-Zeile hat der Merge ihn schon gebracht. Sonst einen übrig
   gebliebenen Slot-Marker entfernen und das Paar neu setzen, jeden Marker allein auf seiner
   Zeile: `<!-- module:coding-standards -->` und `<!-- /module:coding-standards -->`. An
   den übrigen Zeilen der Datei ändert das nichts. In den Slot gehören nur Fragmente, denn
   anderen Text dort gleicht kein Lauf mehr ab. Die Stelle:
   - Stehen Blöcke `fragment:NAME` in der Datei → öffnender Marker vor den ersten,
     schließender hinter den letzten. Anderen Text dazwischen zeigen und fragen, ob er vor
     oder hinter den Slot soll.
   - Stehen die Regeln der Fragmente ohne jeden Marker da (mit dem Slot in
     `<tmp>/seeds/CODING-STANDARDS.md` vergleichen) → ein leeres Paar direkt hinter diesen
     Text, die Stelle zeigen und fragen: **ersetzen** (der Text kommt heraus, die Fragmente
     treten an seine Stelle) oder **behalten** (er bleibt vor dem Slot stehen, seine Regeln
     stehen dann doppelt da).
   - Sonst → ein leeres Paar ans Ende der Datei.

   Den Diff zeigen, nach OK schreiben, dann `zones` in einen frischen Ordner (im Folgenden
   `<tmp>/zones`) wiederholen: Kein Fragment ist mehr `unmarked`, die fehlenden kommen als
   `new` und werden wie oben angeboten.

   **Begleithandlungen (auch bei unverändertem Text):** je Fragment im Slot prüfen, ob die
   dort formulierte Einbau-Anforderung im Projekt erfüllt ist (`/choose-stack`
   § Begleithandlungen), und offene Fälle mit Diff zur Bestätigung anbieten. Dieser Pfad
   ist der einzige, der **Bestandsprojekte** erreicht: wer ein Fragment bekam, bevor es
   seine Anforderung enthielt, wird sonst von keinem Skill je eingeholt.
7. **seed-Zonen** (Zeilen `section` aus dem `zones`-Lauf von Schritt 6, übernommen wie
   dort). **Nie die ganze Datei ersetzen oder neu anlegen** — das Ergebnis des Skripts
   ändert nur die Zonen; einzige Ausnahme ist `new-file`. Für alle Zeilen gilt:
   - **Zurückstellen:** Eine Zone, die der Datei fehlt (`new`, `unconfirmed`, `bare`,
     `unmarked`, `deferred`), kann **diesmal nicht** bekommen. Dazu einen Grund in einer
     Zeile erfragen — ohne private Angaben, er landet versioniert neben der Basis.
     Schritt 9 gibt Name und Grund an `snapshot`; der nächste Lauf meldet die Zone als
     `deferred` und bietet sie wieder an. Abgewählt (Opt-out) ist sie erst, wenn der
     Nutzer das sagt.
   - **Stelle:** Für jede Zone, die neu in die Datei kommt, die Stelle mit Umgebung zeigen —
     aus dem Ergebnis, das kopiert würde: `git diff --no-index -U3 <projekt>/<Ziel>
     <erg>/<Ziel>`, wobei `<erg>` `<tmp>/zones` ist oder, für Zonen, die das Skript nur
     per Name einsetzt (`unconfirmed`, `deferred`, `bare`, `opted-out`), ein Lauf mit
     ihren Namen in ein frisches Verzeichnis (Schritt 6). Passt sie nicht —
     etwa bei übersetzten Überschriften, die die Regel des Skripts nicht findet —, nennt
     der Nutzer die Zeile oder Überschrift, vor die die Zone soll. Ihre Zeilennummer in
     der Projektdatei ermitteln (`grep -n`) und `zones` mit `--at <Name> <Zeile>` laufen
     lassen (Schritt 6); ebenso lässt sich eine vorhandene Zone verschieben, die an
     falscher Stelle steht. Nie von Hand einsetzen oder verschieben.
   - **Abhängige Zonen:** Die Tabelle in MANIFEST § Seed sections nennt, welche Zonen von
     welchen Dateien abhängen (etwa `claude-toolchain` von `mise.toml`, `justfile` und
     `lefthook.yml`). Bietet der Skill eine dieser Zonen an und hat eine ihrer Dateien in
     diesem Lauf „diesmal nicht“ bekommen, eine `skip`-Zeile oder fehlt sie im Projekt:
     das dazusagen und **diesmal nicht** empfehlen — die Zone beschriebe sonst etwas, das
     das Projekt noch nicht hat. Eine `keep`-Zeile ist kein Grund dafür. Die Entscheidung
     bleibt beim Nutzer.
   - **Teilung:** Nennt das Update-Fenster eine Teilung — eine Zone gibt Zeilen an neue
     Zonen ab, wie `claude-conventions` an `claude-git`, `claude-license`,
     `claude-toolchain` und `claude-privacy` — und meldet `zones` die neuen als `new`
     (bzw. `unconfirmed`), die alte Zone und die neuen zusammen als **einen** Schritt
     anbieten. Je neue Zone bleiben einsetzen, diesmal nicht und Opt-out. Was dazu zu
     sagen ist, hängt am Zustand der alten Zone:
     - `differs`: ihren Diff und die Inhalte der neuen zeigen — zusammen übernommen steht
       derselbe Text da, mit je einer Leerzeile zwischen den Zonen. Wird eine neue Zone
       nicht eingesetzt, fehlt ihre Zeile, weil die alte Zone sie dann nicht mehr hat.
       Bleibt die alte Zone dagegen „diesmal nicht“ und kommen neue Zonen hinein, stehen
       deren Zeilen doppelt da.
     - `override`: Die neuen Zonen wiederholen Zeilen, die in der geschützten Zone schon
       stehen; empfohlen: nicht einsetzen (Opt-out) oder die Override-Zeile entfernen.
     - `opted-out` oder fehlend: die neuen wie jede neue Zone anbieten.
   - **Eigener Languages-Block:** Kommt `claude-conventions` neu in die Datei und steht
     außerhalb aller Zonen schon eine Liste der fünf Sprach-Dimensionen (lebende Doku,
     CLAUDE.md, Kommentare, Commits, README) — in welcher Sprache auch immer —, sie nennen
     und anbieten: **einsetzen und den eigenen Block entfernen** (Projekttext: Claude
     entfernt ihn nach Diff und Bestätigung), **einsetzen und behalten** (die Sprachen
     stehen dann doppelt), **diesmal nicht** oder **abwählen**. Weichen die Werte des
     eigenen Blocks von den Antworten (`LANG_*`) ab, das dazusagen.

   Je Zeile:
   - `differs` → Diff zeigen; **übernehmen** / **diesmal nicht**.
   - `new` → Datei und Basis kennen die Zone nicht: Das Template hat sie neu, oder ein
     eingeschalteter Optional-Block bringt sie (z. B. `claude-graphiti` nach Schritt 2).
     Den Inhalt (`.template`) zeigen, mit dem Grund aus dem Update-Fenster; das Skript
     setzt sie nach ihrem nächsten Nachbarn im Render (MANIFEST § Seed sections).
     **einsetzen** / **diesmal nicht** / **nicht einsetzen (Opt-out)**.
   - `deferred` → ein früherer Lauf hat die Zone zurückgestellt: Datum und Grund aus
     `<tmp>/zones/.zones/section/<Name>.deferred` zeigen, dazu den Inhalt (`.template`).
     **einsetzen** (Lauf mit dem Namen; steht ihr Text noch ohne Marker da, legt das
     Skript nur die Marker darum) / **weiter zurückstellen** (das Datum bleibt, der Grund
     darf neu sein) / **abwählen** (Opt-out: Schritt 9 gibt sie nicht mehr an, der
     nächste Lauf meldet sie als `opted-out`). In einer Datei ganz ohne Marker setzt das
     Skript sie nur ein, wo ihr Text dasteht; sonst zuerst die Marker nach A3 Schritt 4.
   - `opted-out` → die Basis kennt die Zone, ihr Markerpaar fehlt, und kein Eintrag stellt
     sie zurück = **dauerhafter Opt-out**: nur auflisten, mit dem Angebot, sie
     zurückzuholen (Lauf mit dem Namen, Schritt 6; steht ihr Text noch da, legt das
     Skript nur die Marker darum); nie ungefragt.
   - `bare` → die Basis kennt die Zone nicht, ihr Text steht aber wörtlich ohne Marker in
     der Datei (Markerpaar gelöscht, Text behalten — oder eine Datei aus der Zeit vor den
     Zonen): **Marker setzen** (Lauf mit dem Namen; das Skript legt die Marker um den
     vorhandenen Text) / **diesmal nicht** / **so lassen** (Opt-out).
   - `unconfirmed` → die Datei hat noch keine Seed-Basis (Projekt aus der Zeit davor,
     Migration): Ob die Zone neu ist oder abgewählt wurde, lässt sich nicht sagen. Einmal
     fragen: **einsetzen** (Lauf mit dem Namen) / **diesmal nicht** / **abgewählt
     lassen**. Ab Schritt 9 hat die Datei eine Basis; die Frage kommt nicht wieder, eine
     zurückgestellte Zone aber als `deferred`.
   - `removed` → das Template hat die Zone gestrichen (Datei und Basis haben sie): den
     Inhalt (`.project`) mit dem Grund aus dem Update-Fenster zeigen; **entfernen** (das
     Skript nimmt die Zone samt Inhalt heraus) / **behalten** (bleibt als Projekttext,
     ab dem nächsten Lauf `local`). Kommt im selben Lauf eine `new`-Zone und nennt das
     Update-Fenster eine Umbenennung, beide zusammen als Umzug anbieten.
   - `override` → eine Override-Zeile schützt die Zone; nur auflisten. Steht statt `-`
     eine Zählung, hat das Template die Zone seit dem letzten Sync geändert: den Diff
     `.base` → `.template` **zur Info** zeigen; übernommen wird von Hand.
   - `unmarked` → der Datei fehlen alle Markerpaare, und der Text der Zone steht nicht
     wörtlich darin (Projekt vor dem Zonen-Vertrag, Text inzwischen geändert): den Ablauf
     aus A3 Schritt 4 anbieten; je Zone geht auch **diesmal nicht** oder Opt-out.
   - `local` → weder Render noch Basis kennen die Zone (eine eigene Zone des Projekts),
     oder eine gestrichene Zone trägt eine Override-Zeile: melden, nicht anfassen. Ohne
     Seed-Basis landet hier auch `claude-graphiti`, wenn `OPTIONAL` kein `graphiti`
     enthält (mit Basis kommt sie als `removed`) — mit Schritt 2 abgleichen.
   - `new-file` → das Template hat die seed-Datei neu, das Projekt hatte sie nie (keine
     Seed-Basis; z. B. `docs/notes.md`): die Datei aus dem Render (`<tmp>/zones/<Ziel>`)
     mit dem Grund aus dem Update-Fenster zeigen. **anlegen** (übernommen wie in
     Schritt 6; das Ergebnis ist die ganze Datei) / **diesmal nicht** (der nächste Lauf
     fragt wieder) / **dauerhaft ablehnen** (`skip`-Zeile mit Grund in der Registry).
     Ein Projekt im alten Format ohne `features/INDEX.md` → zuerst A4.
   - `no-file` → die seed-Datei fehlt, hat aber eine Basis (vom Projekt gelöscht): nur
     melden. `broken` → melden; `identical` und `skipped` nur zählen.

   Eine Zone, die weder Projekt noch Render haben (`claude-graphiti` ohne Graphiti),
   meldet das Skript nicht.
8. **Im Template entfernte/umbenannte Dateien:** aus MANIFEST § Removed and renamed
   targets die Zeilen mit einer Version über dem Stempel nehmen (Version, altes Ziel, neues
   Ziel bzw. `removed`, frühere Policy) — nichts erraten. Liegt das alte Ziel nicht (mehr)
   im Projekt, still überspringen; sonst **Umbenennung** → Umzug anbieten,
   **Entfernung** → Rückbau anbieten, je Datei bestätigt; `skip`-Zeilen gelten.
   **seed-Dateien** nie löschen oder verschieben — nur melden; Ausnahme sind
   `PROGRESS.md`, `PROGRESS-ARCHIVE.md` und `REQUIREMENTS.md`, die A4 nach der Migration
   löscht. Die Klasse `removed` aus Schritt 4 meint dasselbe aus Sicht des Snapshots.
9. **Snapshot setzen:** `sh <skript> snapshot --deferred <tmp>/out <projekt> <tmp>/render
   <Ziele…>` für jedes Ziel dieses Laufs **außer** „diesmal nicht", `skipped`, `ignored`,
   nicht angelegten `new`- und `never-had`- und nicht wiederhergestellten
   `missing`-Zielen. Damit ist die neue Template-Fassung die Basis; „dauerhaft
   abgelehnt" zählt ab jetzt als Projektabweichung. Ein umgezogenes `two-way`-Ziel
   bekommt den Render wie ein übernommenes: Die Blöcke des Projekts zählen danach als
   Ergänzung (`extends`), abgelehnte Template-Zeilen als Abweichung. Ein Ziel mit
   zurückgestellten Hunks (Zeile `deferred`) bekommt die Basis ohne sie und ihre
   Einträge als `<Ziel>.deferred`; jedes andere verliert einen alten Eintrag.
   `removed`-Ziele verlieren Basis und Einträge über denselben Aufruf. Ein „diesmal
   nicht"-Ziel behält beides, wie es ist.
   **Seed-Basen:** `sh <skript> snapshot --seeds <projekt> <tmp>/seeds <Ziele…>` für
   jede seed-Datei mit `section`-Zeilen aus Schritt 7 außer `no-file`, nicht angelegten
   `new-file`-Dateien (mit Basis hielte der nächste Lauf sie für gelöscht) und `skipped`
   — immer, auch wenn Zonen abgelehnt wurden: Die Basis hält fest, was angeboten wurde;
   `differs` bietet der nächste Lauf ohnehin wieder an. Je Zone, die der Datei fehlt und
   in Schritt 7 **diesmal nicht** oder **weiter zurückstellen** bekam, kommt
   `--defer-zone <Name> '<Grund>'` vor `<projekt>` dazu (ein Apostroph im Grund wird
   `'\''`); eine zurückgestellte Zone behält ihr Datum. Ohne die Option fällt ein
   früherer Eintrag weg — die Zone gilt dann als abgewählt. Eine Zone, die warten soll,
   braucht den Eintrag deshalb in jedem Lauf. Ebenso zurückstellen, mit einem Grund wie
   „eingesetzt, aber noch nicht im Projekt“: eine Zone, die eingesetzt werden sollte,
   aber nicht in die Datei kam, weil das Kopieren abgelehnt wurde oder scheiterte —
   sonst gälte sie im nächsten Lauf als abgewählt.
10. **Registry-Revision** (jeder Lauf; Modus `revise` macht nur diesen Schritt):
    `sh <skript> status <projekt>` und die Files-Tabelle der
    `.claude/convention-overrides.md` nebeneinanderlegen. Im Modus `revise` laufen vorher
    die Erkennung und der Repo-Schutz aus Schritt 2 als reiner Bericht, ohne Fragen — der
    letzte Punkt unten braucht sie; `caught-up` gibt es dort nicht, weil Schritt 5 nicht
    läuft —
    - Zeile, deren Ziele alle `unchanged` sind (Abweichung verschwunden) oder die in
      Schritt 5 `caught-up` waren → **austragen** anbieten;
    - `deviates` ohne Zeile (das Projekt hat Zeilen geändert oder gelöscht) → Zeile mit
      Grund anbieten (Art leer, `keep` oder `adapt`) und sagen, was sie bewirkt
      (Schritt 5);
    - `extends` ohne Zeile (das Projekt hat nur Zeilen ergänzt, etwa nach einem Umzug
      in Schritt 5) → mit Zählung nennen und eine Zeile nur als freiwillig anbieten;
      nicht als unregistrierte Abweichung führen;
    - `skip`-Zeilen und die Rules-Tabelle nur auflisten („noch gültig?"); eine Ablehnung
      `module:NAME`, `fragment:NAME` oder `tool:NAME`, für die die Erkennung (Schritt 2)
      keine Zeile mehr meldet — das Projekt hat die Signale nicht mehr, das Template
      kennt das Tool inzwischen oder hat das Fragment nicht mehr —, zum Austragen
      anbieten. Ein abgelehntes Eigenschafts-Fragment meldet die Erkennung als
      `characteristic … declined`: Die Zeile gilt weiter. Eine Ablehnung
      `setting:repo-protection` bei aktivem Repo-Schutz behandelt im vollen Lauf schon
      Schritt 2; mit `revise` nur zum Austragen anbieten — den Block nimmt der nächste
      volle Lauf auf, denn `revise` rendert nicht.

    Jede Änderung einzeln bestätigen. Sinngleiche Zeilen eines Alt-Formats übernimmt A3
    Schritt 2. Danach A5 (Auto-Memory übertragen); mit `revise` endet der Lauf hier —
    das Protokoll schließen (Protokoll des Laufs).
11. **Abschluss:** **Lock-Abgleich** — `sh <skript> lock-check <projekt>`, ausgewertet
    wie `/choose-stack` § Lock-Datei; meldet es `lockfile missing`, `unlocked` oder
    `stale` (die `mise.toml` hat sich geändert) oder eine Lücke:
    `mise install && mise lock` anbieten, danach erneut prüfen. **Blocklist** — nur
    prüfen, ob `private/blocklist.txt` da ist, die Datei nie lesen. Fehlt sie (Git
    ignoriert sie, auf einem neuen Rechner fehlt sie deshalb immer), das Anlegen
    anbieten: Dort trägt der Nutzer Namen ein, die der Privacy-Lint sonst nicht erkennt.
    Nach OK `sh <skript> blocklist <projekt>`; bei `created` sagen, dass der Nutzer die
    Namen selbst im Editor einträgt — nie nach ihnen fragen, die Datei nie zeigen; bei
    `not-ignored` ist nichts angelegt, weil Git die Datei nicht ignoriert — den Grund
    nennen und auf den Abgleich der `.gitignore` verweisen (Schritt 4): Die Vorlage
    enthält `private/*`. Holt der Abgleich die Regel zurück, das Anlegen erneut anbieten;
    weicht das Projekt dort bewusst ab (Registry), gehört sie von Hand hinein. Stempel
    auf die aktuelle Version setzen, `just check` muss grün sein (Write-then-Verify;
    ohne justfile siehe unten), Commit-Vorschlag (z. B.
    `chore: sync template conventions <alt> -> <neu>`) — **nur nach OK**, dann Push-Frage.
    Fehlt der Languages-Block in der Projekt-CLAUDE.md: die Migration aus A3 Schritt 4
    anbieten — CLAUDE.md ist `seed` und wird nie automatisch angefasst. Zum Schluss das
    Protokoll schließen (Protokoll des Laufs).

    **Ohne justfile** laufen statt `just check` die projektüblichen Checks aus CLAUDE.md
    oder README — nie einen Stack raten. Ihr Ergebnis zählt wie das von `just check`, auch
    im Protokoll. Nennt das Projekt keine, das sagen, nichts als grün melden und im
    Protokoll `not-run` eintragen. Das gilt überall, wo dieser Skill `just check` verlangt.

**Modus `status`:** Schritte 1–4 (ohne Snapshot über die Vorschau aus A3 Schritt 3) und
die Tabelle aus `sh <skript> status <projekt>` (ohne Snapshot: `status --base
<tmp>/base`), reine Ergänzungen (`extends`) getrennt von Abweichungen (`deviates`) und
Dateien, die das Projekt nie hatte (`never-had`, nur mit `--base`), getrennt von
gelöschten (`missing`), und je Ziel mit zurückgestellten Hunks (fünftes Feld) deren
Einträge mit Datum und Grund aus `.claude/template-base/<Ziel>.deferred`; die Erkennung
aus Schritt 2 als Bericht (einen fehlenden Slot, fehlende Module und Fragmente,
Workspaces, offene Eigenschaften mit ihrem Wortlaut — ohne zu fragen —, Tools ohne
Vorlage, Ablehnungen), den Repo-Schutz aus Schritt 2 (die Zeilen von `check` und was der
Lauf anbieten würde, ohne zu fragen), die Abhängigkeits-Updates aus Schritt 2 (die
Berichtszeile und was der Lauf anbieten würde — ohne Frage, ohne Eintrag, ohne `apply`),
die Zeilen aus `zones` (Schritt 6, nichts kopieren), `recipe-check` (Schritt 5, nichts
einfügen) und `lock-check` (Schritt 11), ob `private/blocklist.txt` fehlt (Schritt 11,
nichts anlegen), was Schritt 10 vorschlagen würde, und aus A5 Ordner und Zahl der
Auto-Memory-Einträge, als Hinweis. Ohne `.claude/template-answers` prüft das Skript keine
Module — das im Bericht sagen. Antworten für die Vorschau nur in `<tmp>` anlegen. Nichts
im Projekt schreiben. Hat das Projekt das alte Dokumentmodell, das sagen und die Ausgabe
von `migrate` (A4 Schritt 3) zusammengefasst zeigen. Zum Schluss die Frage nach dem
Vergleich (Protokoll des Laufs, Punkt 5), ohne `<log>`.

### A3. Migration — Projekte ohne Snapshot oder Antworten

Jede Migration ist ein eigener bestätigter Schritt, in dieser Reihenfolge: Antworten,
Registry, Basis — so gilt die Registry schon beim ersten Merge. Danach aus A2 Schritt 2
der Repo-Schutz, die Abhängigkeits-Updates (die Stufe hat Schritt 1 schon vorgeschlagen)
und die Erkennung, dann A2 ab Schritt 3.

1. **Antworten-Datei anlegen:** die Werte aus dem Projekt zurückgewinnen — Name (Repo
   bzw. Ordner), `OWNER` (für ein Projekt auf GitHub aus der `origin`-URL
   `github.com/<owner>/…`, sonst `gh api user`, sonst erfragen; auf jedem anderen Host
   weglassen — kein Ziel außerhalb von GitHub braucht ihn), Beschreibung (Repo-Beschreibung, sonst
   README), `GROUP_ID` und die fünf `LANG_*` (Languages-Block der Projekt-CLAUDE.md;
   Alt-Projekte mit einzeiliger Doku-Sprach-Angabe: deren Wert für die lebende Doku,
   übrige Dimensionen englisch), `LICENSE_SPDX` (aus den Lizenzdateien wie A2 Schritt 2,
   Lizenz), `MODULE` (justfile-Kopf, `mise.toml`, Modul-Dateien; im Zweifel fragen),
   `VISIBILITY` und `HOST` wie A2 Schritt 2, `DEPENDENCY_UPDATES` wie A2 Schritt 2,
   Abhängigkeits-Updates (der Vorschlag aus `renovate.json`, den Schaltern oder der
   Vorauswahl), `OPTIONAL` (Graphiti-Block vorhanden →
   `graphiti`) und `FRAGMENTS` wie A2 Schritt 2; `YEAR` weglassen — keine gerenderte
   Datei braucht es (MANIFEST § Answers). Zeigen, bestätigen lassen, als
   `.claude/template-answers` schreiben (MANIFEST § Answers).
2. **Registry überführen** — vor dem ersten Merge, sonst greift dort etwa eine
   `keep`-Zeile der Alt-Tabelle noch nicht. Zeilen einer Alt-Tabelle („File / rule |
   Deviation | …", das Format vor 1.1.0; solange Tabellenzeilen außerhalb von `## Files`
   und `## Rules` stehen, warnen `merge`, `status`, `changed` und `zones`) einzeln in
   die Tabellen `## Files` (eine Datei bzw. ein Glob; „nie anlegen/anbieten" → `skip`,
   „Projekt behält seine Fassung" → `keep`, konkretisierte `template:adapt`-Stellen →
   `adapt`, sonst Art leer) oder `## Rules` überführen, jeweils bestätigt, danach die
   Alt-Tabelle entfernen; den Kopf bringt der Zonen-Abgleich (A2 Schritt 7).
   Override-Kommentare in managed Dateien (außerhalb von Zonen und Fragmenten) →
   `keep`-Zeile anbieten; der Kommentar darf bleiben, er wirkt dort nicht mehr. Ohne
   Freigabe für `.claude/` rechnen die folgenden Schritte mit der vorbereiteten Registry
   (`--registry <tmp>/…`, § 0).
3. **Basis wählen** — sie entscheidet, was der erste Merge als Projektabweichung sieht.
   **(a) empfehlen, sobald das Projekt einen Stempel hat**; (b) nur ohne Stempel oder
   wenn kein Checkout mit Historie erreichbar ist.
   - **(a) Template-Historie:** die Template-Fassung einer Version aus der
     Historie eines coding-kit-Checkouts. **Version:** standardmäßig der Stempel; auf
     Wunsch eine ältere — z. B. die beim Anlegen gestempelte (`git log --diff-filter=A
     -- .claude/template-version`) —, damit früher abgelehnte Template-Änderungen erneut
     angeboten werden. **Checkout:** liegt `${CLAUDE_PLUGIN_ROOT}` in einem
     Git-Checkout (Test mit `--plugin-dir`), diesen nehmen; sonst nach einem Pfad fragen
     oder einen Klon des Repos aus `homepage` in `plugin.json` nach `<tmp>` anbieten
     (Netzzugriff — nur nach OK). Dann `sh <skript> base-from-history <checkout> <version>
     <tmp>/kit` und `sh <skript> render <tmp>/kit/template <antworten> <tmp>/base`.
     **Was die Historie kann:** Stempel ab 1.0.0 findet das Skript über die Version des
     Plugins, ältere über die importierte Historie des früheren project-template. Ein
     Template mit `manifest-format: 1` rendert ebenso; nur muss `MODULE` ein Modul dieser
     Version nennen, sonst lehnt `render` ab — dann für den Basis-Render eine Kopie der
     Antworten in `<tmp>` mit dem damaligen Namen nehmen. Es braucht einen vollen Klon:
     Der Plugin-Cache ist kein Git-Checkout, ein flacher Klon hat zu wenig Historie;
     `base-from-history` nennt dann den Klonbefehl bzw. `git fetch --unshallow`.
     **`varies`-Zeilen:** Das Template dieser Version hatte mehrere Stände, die Basis ist
     der neueste. Ein Projekt, das dazwischen entstand, hatte für die genannten Dateien
     einen älteren Stand — ein Konflikt dort kann von der Basis kommen statt vom
     Projekt; das beim Konflikt (A2 Schritt 5) dazusagen.
     Fragmente aus `FRAGMENTS`, die es in dieser Version noch nicht gab, für den
     Basis-Render weglassen — der Slot zählt beim Vergleich ohnehin nicht.
     **Mischbasis** (empfohlen bei älterer Version): Dateien, die ein früherer Sync schon
     übernommen hat, tragen den Zwischenstand und würden mit der älteren Basis
     unnötig kollidieren. Deshalb beide Versionen rendern und in `<tmp>/base` für die
     Dateien, die der Commit mit dem letzten Stempel-Wechsel geändert hat (`git show
     --stat` auf `git log -1 -- .claude/template-version`), die Fassung der
     Stempel-Version nehmen, für alle übrigen die ältere.
   - **(b) Zweiwegig:** ohne Stempel oder ohne Historie — der erste Merge vergleicht
     Projekt und Render direkt (`two-way`): Listen wie die `.gitignore` behalten die
     eigenen Zeilen des Projekts, jede andere abweichende Datei entscheidet A2 Schritt 5
     (Umzug auf das Template, übernehmen, diesmal nicht oder dauerhaft ablehnen).
     **Folgen:** Jede abweichende Datei kommt einzeln als `two-way`, Hunks lassen sich
     nicht zurückstellen, und „diesmal nicht“ hinterlässt keine Basis — die Datei kommt
     im nächsten Lauf wieder als Ganzes.

   Danach A2 Schritte 3–5, bei (a) mit `merge --base <tmp>/base` und, wo Hunks
   zurückgestellt werden, `defer --base <tmp>/base`; bei (b) gibt es kein Zurückstellen
   (`two-way`). Mit `--base` meldet `merge` eine Datei, die die Basis hat und die laut
   Git-Historie nie im Projekt war, als `never-had` statt `missing` (A2 Schritt 5). In
   Schritt 9 erhalten „diesmal nicht"-Ziele bei (a) die gewählte Basis (`snapshot
   <projekt> <tmp>/base <Ziele…>`), damit der nächste Lauf sie wieder anbietet — außer
   `never-had`-Zielen, die wie `new` ohne Basis bleiben, solange das Projekt sie nicht
   anlegt; bei (b) bekommen sie keine.
   Seed-Basen gibt es bei der Migration nicht (der Basis-Render enthält nur managed
   Ziele): Fehlende Zonen meldet `zones` als `unconfirmed` (A2 Schritt 7), die
   Seed-Basen setzt A2 Schritt 9 wie in jedem Lauf.
4. **Altprojekte** (ohne Stempel oder vor dem jeweiligen Vertrag), je Punkt bestätigt:
   - `.claude/instructions.md` (bzw. Legacy-Orte) → in die Root-CLAUDE.md überführen
     (Graphiti-Block mit group_id!), Alt-Datei entfernen.
   - Lokale Kopien von add-feature/prep-step/step-done/audit-code unter
     `.claude/skills/` löschen — **nur wenn** das coding-kit-Plugin installiert ist
     (`claude plugin list`); projektspezifische Skills immer behalten.
   - Renovate: nur mit der Stufe `all` (Schritt 1); `renovate.json` kommt dann über den
     Merge. Ob Renovate läuft, prüft A2 Schritt 2 (Abhängigkeits-Updates); die Freigabe
     der Renovate-App bleibt ein Klick des Nutzers.
   - Tooling (`mise.toml`, justfile, `lefthook.yml`) kommt über den Merge; danach
     `mise install && mise lock && just setup && just check` (ohne justfile wie A2
     Schritt 11) und `sh <skript> lock-check <projekt>` (Auswertung wie `/choose-stack`
     § Lock-Datei).
   - **Languages-Block:** trägt die CLAUDE.md noch die einzeilige Alt-Sprachkonvention,
     die Migration zum Languages-Block anbieten — bisherige Doku-Sprache behalten, übrige
     Dimensionen englisch (bzw. Preset nach Wunsch); **prospektiv**: Bestandsinhalte
     werden nicht übersetzt, Struktur-Überschriften auf Wunsch.
   - **section-Marker:** fehlen seed-Dateien die `section:NAME`-Markerpaare: Zonen, deren
     Text wörtlich dasteht, meldet `zones` als `bare` — die Marker setzt das Skript (A2
     Schritt 7). Für die übrigen (`unmarked`) je Datei dieser Ablauf, je Zone bestätigt:
     1. **Marker als reine Wrapper:** die Marker aus dem MANIFEST-Inventar um den
        Abschnitt des Projekts legen, der der Zone entspricht (ihren Template-Inhalt
        zeigt `<tmp>/zones/.zones/section/<Name>.template`) — jeder Marker allein auf
        seiner Zeile, der Inhalt unverändert; den Diff zeigen. Nicht Wiederauffindbares
        auslassen.
     2. **`zones` erneut** in ein frisches Verzeichnis: Die Zone ist jetzt `differs`.
     3. **Template-Inhalt übernehmen** wie in A2 Schritt 7 (Diff `.project` →
        `.template`).
     4. **Projektzeilen behalten:** Zeilen der alten Fassung, die das Template nicht hat
        und die das Projekt behalten will, setzt Claude als Projekttext hinter die Zone —
        Diff zeigen, bestätigen. Jede Zeile, die entfällt, steht im Diff; nichts geht
        still verloren.

     Eine Zone, die jetzt nicht hinein soll: **diesmal nicht** (A2 Schritte 7 und 9; der
     nächste Lauf meldet sie als `deferred`) oder Opt-out. Kommt `claude-conventions` neu
     hinein, statt einen Abschnitt des Projekts zu umschließen, gilt der Punkt **Eigener
     Languages-Block** aus A2 Schritt 7.

### A4. Dokumentmodell migrieren — Projekte vor 2.0.0

Ab coding-kit 2.0.0 ist jede Aufgabe eine Datei `features/F-NNN-kurzname.md`,
`features/INDEX.md` die Übersicht, und Ziele, Nicht-Ziele und Rahmenbedingungen stehen im
Überblick der CLAUDE.md (MANIFEST § Features). Ein Projekt mit `PROGRESS.md` (und
FEATURE-INDEX), `PROGRESS-ARCHIVE.md` und ggf. `REQUIREMENTS.md` zieht einmal um — **alles
wird überführt, auch Erledigtes, wortgetreu**. Das Mechanische macht das Skript, das
Urteil der Skill; geschrieben wird erst nach Freigabe.

**Freigabe-Gate:** Jede neue oder geänderte Feature-Datei (`features/F-NNN-*.md`), jede
Änderung an `features/INDEX.md` und an den Ziel-Abschnitten im Überblick der
`CLAUDE.md` wird zuerst als Vorschau gezeigt und erst nach ausdrücklichem OK des Nutzers
geschrieben (ausgenommen: genau der zuvor freigegebene Text; die Tabelle erzeugt danach
das Skript). Lange Entwürfe (etwa ab 40 Zeilen) gehen als Datei nach `private/` und
werden nach dem Übernehmen gelöscht.

1. **Index-Vorlage:** `<tmp>/seeds/features/INDEX.md` aus dem Render von A2 Schritt 6
   (`render --seeds`, gern schon jetzt). Ohne Template-Antworten (Argument `features`):
   Hilfsantworten nur für diesen Render in `<tmp>` — `PROJECT_NAME` (aus dem Titel der
   `PROGRESS.md`, sonst der Ordnername), `LANG_LIVING_DOCS` (Languages-Block der
   CLAUDE.md, sonst die Sprache der PROGRESS), `MODULE=docs-only`, `VISIBILITY=private`,
   alle übrigen Schlüssel aus MANIFEST § Answers mit dem Wert `-` — und davon nur
   `features/INDEX.md` verwenden.
2. **Abschnittsnamen** in der Sprache der lebenden Doku festlegen (Template: `Intake`,
   `Plan`, `History`; deutsch z. B. `Erfassung`, `Plan`, `Verlauf`).
3. **Skript:** `sh <skript> migrate --index <tmp>/seeds/features/INDEX.md --sections
   <drei Namen, kommagetrennt> <projekt> <tmp>/migrate` — es liest nur, schreibt nach
   `<tmp>/migrate/features/` und listet (Kopf des Skripts):
   - `feature` — je Nummer Status, Datei, Quellen (`index`, `index-substeps:<n>`,
     `open`, `archive:<n>`, `done-row:<n>`) und woher der Status kommt (`entry:<Wort>`,
     `index:<Wort>`, `history`, `substeps`, `default`); daraus die Gesamtliste.
   - `unassigned` — Blöcke außerhalb jedes F-Eintrags, mit Zeilenbereich und dem
     F-Eintrag davor (`follows`); `candidates` nennt die Nummern einer Überschrift, die
     mehrere nennt — fragen, welcher der Block gehört. Die **empfohlene Reihenfolge**
     kommt in den gleichnamigen Abschnitt von `<tmp>/migrate/features/INDEX.md`: nur
     offene Features, je Nummer ein Halbsatz Begründung, Stand-Datum heute (Inhalt
     übernehmen, nicht neu erfinden). Für alles andere (Alt-Formate wie „Schritt 1.2",
     Erläuterungen, fremde Reihen) mit dem Nutzer klären: in eine Feature-Datei
     (wortgetreu, z. B. unter Verlauf), als ADR, nach `docs/` — oder weglassen, weil Git
     es behält. Nie raten, welcher Nummer etwas gehört.
     - `(preamble)` — der Text vor der ersten Überschrift unter dem Titel: Beschreibt er
       den aktuellen Stand (etwa einen Release-Stand), als Absatz unter „Status & where
       to start“ der CLAUDE.md vorschlagen; sonst wie oben.
     - `(done row)` — eine Zeile einer Done-Tabelle ohne erkennbare F-Nummer (alte
       Formate wie „1.2“, Bereiche wie „F-016a–e“): wortgetreu in den Verlauf der
       passenden Nummer oder weglassen — fragen, nie raten.
     - **Ideenblock** — ein Block ohne Nummern, der Ideen sammelt (etwa „Feature
       ideas“): je Idee eine Datei mit Status `BACKLOG` in `<tmp>/migrate/features`
       (Format wie `/coding-kit:add-feature` § 4, der Text der Idee wörtlich in der
       Erfassung, Titel nach der Titelregel, Nummern ab `next-feature`, das im Index
       mitzählt); in Schritt 5 eine eigene Gruppe mit einer Freigabe.
   - `assigned` — eine Überschrift ohne Nummer am Anfang, die nur eine Nummer nennt
     (etwa „Umbau F-013 Login“), ist deren Eintrag: zeigen; ordnet der Nutzer sie anders
     zu, den Block von Hand umhängen — die Prüfung in Schritt 6 sieht, dass nichts fehlt.
   - `nested` — eine tiefere Überschrift, die auf Eintragsebene zu einer anderen Nummer
     gehörte, blieb in ihrem Eintrag (im Archiv wird eine in Eintragsform, etwa
     „F-057 — …“, ein eigener Eintrag): zeigen; gehört sie zur anderen Nummer, von Hand
     umhängen.
   - `status … unknown` — ein Status-Wort, das das Skript nicht zuordnet (mehrdeutig wie
     GESCHLOSSEN oder unbekannt): einmal je Wort fragen, welcher Status gemeint ist, und
     die Kopfblöcke der betroffenen Nummern setzen.
   - `title` — der Titel verletzt die Titelregel (`long`, `colon`, `hash`, `start`,
     `status`) oder es gab keinen Kandidaten (`none`): nach der Titelregel umformulieren
     bzw. aus dem Inhalt finden und als Vorschlag zeigen; nach Freigabe den Kopfblock
     ändern und die Datei auf den neuen Kurznamen umbenennen (`F-NNN-<kurzname>.md`). Die
     H1 zieht Schritt 4 nach; die alte Überschrift bleibt erhalten — die eines offenen
     Eintrags im Zitatblock, die eines Archiv-Abschnitts im Verlauf.
   - `requirements` — `REQUIREMENTS.md` verteilen: Ziele, Nicht-Ziele und
     Rahmenbedingungen in die drei Ziel-Abschnitte im Überblick der CLAUDE.md (Sprache
     der CLAUDE.md-Prosa); Decision-Log-Einträge als ADR, wenn sie das Projekt prägen,
     sonst unter Entscheidungen der betroffenen Feature-Datei; Kern-Features ohne Nummer
     als neue Dateien (Format wie `/coding-kit:add-feature` § 4, `next-feature` zählt
     hoch); offene Fragen als `- [ ] [CLARIFY] …` in die betroffene Datei.
   - `conflict` — Index und offener Eintrag nennen verschiedene Status: zeigen, der
     Nutzer entscheidet.
   - `empty` — eine Nummer nur mit Index-Zeilen: so lassen (die Datei trägt einen
     Vermerk), Inhalt ergänzen oder `DROPPED` mit Grund.
   - `date … git` — das Datum stammt aus der Git-Historie; nur erwähnen. Tragen viele
     Nummern dasselbe Git-Datum, war das vermutlich ein zusammengefasster Commit
     (Squash): das sagen und nach den Daten fragen. `missing` — kein Datum zu finden:
     fragen; `missing … superseded-by` — `SUPERSEDED` ohne Ziel: nach der Nummer fragen,
     in der das Feature aufging.
   - `type feature <Anzahl>` — alle Dateien tragen `type: feature`; erwähnen, Änderungen
     nur auf Wunsch.
   - `lost` — der Nachweis (`migrate-check`, Kopf des Skripts) über das Ergebnis: Zeilen
     der Altdateien, die in keiner Feature-Datei wieder auftauchen, je Lauf mit Bereich
     und erster Zeile; `lost-lines` zählt sie. Die Bereiche aus `unassigned` fehlen hier,
     sie stehen schon oben. Jeden Bereich zeigen und klären wie `unassigned`: wortgetreu
     in die Feature-Datei der Nummer, an einen anderen Ort (Schritt 6 nennt ihn der
     Prüfung als Datei) oder weglassen — nie still übergehen.
   - `zone` — Zonen des alten Templates in den Altdateien; ihr Text stammt nicht vom
     Projekt und zählt nicht. Nur erwähnen.
   Geändert werden in `<tmp>/migrate` nur Kopfblöcke, Dateinamen, die Reihenfolge und
   vom Nutzer bestätigte Zuordnungen — der übernommene Text bleibt wortgetreu, der
   Zitatblock unter der Überschrift (was die Altdateien über die Nummer sagten) bleibt,
   wie er ist.
4. **Tabelle und Prüfung:** `sh <projekt>/scripts/features-index.sh write
   <tmp>/migrate/features` (ohne das Skript im Projekt: das aus dem Template,
   `${CLAUDE_PLUGIN_ROOT}/template/core/scripts/features-index.sh`); was es meldet,
   beheben, bis es grün ist.
5. **Vorschau, gruppenweise:** die vollständige Liste (Nummer, Titel, Status, Quellen),
   dazu je Gruppe — offen (`BACKLOG`, `PLANNED`, `IN-PROGRESS`), erledigt (`DONE`),
   aufgegangen oder verworfen (`SUPERSEDED`, `DROPPED`), die Ideen aus einem Ideenblock
   — zwei, drei Dateien ganz, den Index und die Ziel-Abschnitte der CLAUDE.md. Je Gruppe
   bestätigen lassen; jede einzelne Datei zeigt der Skill auf Wunsch.
6. **Übernehmen:** Vor dem Kopieren Privacy-Lint über die neuen Dateien — immer das
   Skript aus dem Template, `${CLAUDE_PLUGIN_ROOT}/template/core/scripts/privacy-lint.sh`
   (`<lint>`, in Shell-Befehlen der aufgelöste Pfad; die Fassung im Projekt kann noch
   Pfade unter `/private/` überspringen, wo `<tmp>` liegen kann), gestartet aus dem
   Projektordner, damit Blocklist und Allowlist des Projekts gelten: `(cd <projekt> &&
   sh <lint> <tmp>/migrate/features/*.md)`. Funde vor dem Kopieren klären. Dann
   `<tmp>/migrate/features/` ins Projekt kopieren und die Ziel-Abschnitte in die
   CLAUDE.md schreiben. **Vor dem Löschen prüfen:**
   `sh <skript> migrate-check <projekt> <projekt> <projekt>/CLAUDE.md [<datei>…]` — als
   `<datei>` jede weitere Datei, in die Inhalt der Altdateien umgezogen ist (z. B. unter
   `docs/`). Meldet es `lost`, die Bereiche zeigen: nachtragen und erneut prüfen, oder
   der Nutzer gibt jeden Bereich ausdrücklich zum Weglassen frei („Git behält ihn“).
   Erst wenn `lost-lines 0` dasteht oder jeder gemeldete Bereich so freigegeben ist —
   eigene Bestätigung — `PROGRESS.md`, `PROGRESS-ARCHIVE.md` und `REQUIREMENTS.md`
   löschen (Git behält sie); sonst bleiben sie stehen. Registry-Zeilen, die diese Dateien
   nennen, zum Austragen vormerken (A2 Schritt 10). Danach `sh
   <projekt>/scripts/features-index.sh check` — muss grün sein.
7. **Verweise nachziehen:** Projektdateien, die die Altdateien nennen, suchen — z. B.
   `git grep -n -e 'PROGRESS\.md' -e 'PROGRESS-ARCHIVE' -e 'REQUIREMENTS\.md' --
   ':!features/' ':!.claude/template-base/'`; das Muster trifft das Status-Token
   `IN-PROGRESS` nicht und findet auch Links auf die gelöschten Dateien (Template-Dateien
   zeigen nach dem Abgleich schon auf `features/`). Je Fundstelle die neue Stelle
   vorschlagen — die Feature-Datei der genannten Nummer, `features/INDEX.md` oder die
   Ziel-Abschnitte der CLAUDE.md — und mit Vorschau und Bestätigung umstellen; sonst
   nichts an diesen Dateien ändern. Eine Fundstelle in einer Zone, die dieser Lauf
   zurückgestellt hat (A2), nur melden — sie ändert ein späterer Abgleich.
8. **Weiter:** im Abgleich mit A2 Schritt 6 (die Zone `index-head` ist dann `identical`,
   die Zonen der CLAUDE.md zeigen auf `features/`); Schritt 9 setzt die Seed-Basis von
   `features/INDEX.md`. Mit dem Argument `features` endet der Lauf hier: `just check`
   grün (ohne justfile wie A2 Schritt 11), Commit-Vorschlag (z. B. `docs: move tasks to
   feature files`) — **nur nach OK**; danach das Protokoll schließen (Protokoll des Laufs).

### A5. Auto-Memory übertragen

Die Auto-Memory von Claude Code liegt nur auf einem Rechner; ein Projekt hält sein Wissen
im Graph oder in `docs/notes.md` (Kit-Regeln, Abschnitt Graphiti Memory). A5 zieht
vorhandene Einträge dorthin um und löscht sie danach — **nur die des abgeglichenen
Projekts auf diesem Rechner**, nie die anderer Projekte, nie Transkripte. Läuft in jedem
Lauf nach A2 Schritt 10, nicht im Modus `revise`; im Modus `status` nur Ordner, Stufe
und Zahl der Einträge berichten.

1. **Ordner finden:** `sh <skript> memory-dir <config> <projekt>` (`<config>` wie G1);
   die Zeile nennt Stufe, `present`/`absent`, `own`/`shared` und den Ordner. Nennt diese
   Session ihren Auto-Memory-Ordner selbst (Abschnitt zur Memory in ihren Anweisungen,
   solange die Auto-Memory an ist) und ist das abgeglichene Projekt das Repo, in dem sie
   läuft, gilt ihr Ordner; weicht er vom Skript ab, wie `shared` behandeln.
   - `absent` → nichts zu tun, nichts melden.
   - `none` → in einem Satz melden, dass kein Auto-Memory-Ordner zu finden war; nicht
     raten.
   - Mehrere `transcript`-Zeilen → fragen, welcher Ordner gemeint ist (auch: keiner).
   - `shared` → nichts übertragen und nichts löschen: Der Ordner hält auch Notizen
     anderer Projekte, welche zu diesem gehören, lässt sich nicht sicher sagen. Ordner und
     Grund melden.
2. **Einträge lesen:** jede `.md`-Datei außer `MEMORY.md` — Kopfblock mit `name`,
   `description` und `type` (`user`, `feedback`, `project`, `reference`), darunter der
   Text. In `MEMORY.md` zählt jede Zeile, die nicht nur auf eine Eintragsdatei verweist,
   als eigener Eintrag. Andere Dateien bleiben unberührt und werden gemeldet.
3. **Ziel je Eintrag vorschlagen** (der Graphiti-Block der Projekt-CLAUDE.md entscheidet
   die Ablage):
   - Projektwissen ohne Ort im Repo → mit Block der Graph (group_id des Projekts), ohne
     Block `docs/notes.md`;
   - Privates (Hostnamen, IPs, Personendaten, lokale Pfade) → eine Datei unter
     `private/`, nie `docs/notes.md`;
   - Projektübergreifendes (Arbeitsweise, Präferenzen; meist `user` und `feedback`) →
     Graph-Gruppe `main`; ohne Graphiti-Werkzeuge entscheidet der Nutzer
     (`docs/notes.md`, `private/` oder verwerfen);
   - Überholtes oder schon Vorhandenes (vorher im Graph suchen und `docs/notes.md`
     lesen) → nur löschen.

   Den Text dabei in die Form der Kit-Regeln bringen (ein Thema, 2–4 Sätze, Geltendes im
   Präsens, ohne Hashes und Versionsstände); für `docs/notes.md` in der Sprache der
   lebenden Doku. Fehlt `docs/notes.md`, aus dem Render anlegen
   (`<tmp>/seeds/docs/notes.md`, A2 Schritt 6).
4. **Eine Freigabe:** den Ordnerpfad, je Eintrag Ziel und neuen Text sowie die Dateien,
   die danach gelöscht werden. Je Eintrag änderbar: anderes Ziel oder **zurückstellen**
   (bleibt liegen, der nächste Lauf fragt wieder).
5. **Übertragen, dann löschen:**
   - Graph: `add_memory` je Eintrag mit eindeutigem Namen. Meldet es „queued", gilt der
     Eintrag als übertragen. Ob der Server ihn danach verarbeitet, prüft A5 nicht: Das
     geschieht im Hintergrund, oft erst Minuten später, und der Rückweg ist das
     Transkript (siehe Melden). Scheitert der Aufruf oder ist der Graph nicht erreichbar,
     bleibt die Datei liegen und wird gemeldet.
   - `docs/notes.md` und `private/`: schreiben, re-lesen.
   - Erst danach die übertragenen und die zum Löschen freigegebenen Dateien löschen und
     ihre Zeilen aus `MEMORY.md` nehmen. `MEMORY.md` löschen, wenn nur noch Verweise auf
     gelöschte Dateien darin stehen; den Ordner nur, wenn er danach leer ist. Nur im
     gezeigten Ordner löschen.
   - Melden: übertragen (wohin), gelöscht, zurückgestellt, gescheitert, liegen
     geblieben. Ging mindestens ein Eintrag in den Graph, dazu ein Satz zum Rückweg: Der
     Text steht im Transkript dieser Session; verliert der Server eine Episode, lässt sie
     sich von dort nachreichen. Die Änderung an `docs/notes.md` gehört in den Commit des
     Abschlusses (A2 Schritt 11); das Löschen betrifft nur diesen Rechner.

### A6. Host wechseln (Argument `host`, Umzug aus A2 Schritt 2)

Ein Ablauf für beides: den Umzug eines Projekts von „nur Git" auf einen Host und den
späteren Wechsel zwischen Hosts. Host-Schritte nach `MANIFEST.md` § Hosts (Absatz „Host
steps in a skill").

1. **Voraussetzungen:** Der Arbeitsbaum ist sauber (`git status --porcelain` leer) —
   sonst nicht starten: erst committen oder zurückstellen. Den aktuellen Host nennt
   `sh <skript> host <projekt>`; als Ziel die übrigen Hosts aus § Hosts und `git`
   anbieten. Ist das Ziel der aktuelle Host: nichts zu tun, melden.

   **Fall „Remote schon umgezogen"** (Widerspruch aus A2 Schritt 2, `origin` zeigt
   bereits auf das Ziel): kein Repo anlegen, keinen Remote umbenennen — nur `HOST` auf
   das Ziel stellen (auf `github` dazu `OWNER` aus der `origin`-URL, auf `azure`
   `VISIBILITY=private` — bei `VISIBILITY=public` erst nach der Warnung aus Schritt 2,
   ohne Zustimmung bleibt `HOST`; die Stufe wie unten unter **Antworten**) und die
   Dateien abgleichen wie unten unter **Dateien**; dann weiter mit Schritt 5.
2. **Schritte zeigen** und bestätigen lassen — erst danach ausführen:
   - **Repo anlegen** (nicht bei Ziel `git`), immer **privat**, auch bei
     `VISIBILITY=public` — öffentlich wird es danach über `/coding-kit:go-public`. Auf
     `github`: `gh repo create "$(gh api user --jq .login)/<name>" --private`; ohne
     angemeldetes `gh` nicht anlegen, auf `gh auth login` hinweisen und abbrechen.
     Auf `azure` der Web-Weg wie `/coding-kit:new-project` § 4a, Host `azure`, Schritte
     1–3: Repo im Web anlegen lassen, Clone-Adresse erfragen, mit `remote-check` prüfen —
     verbunden wird nur ein erreichbares, leeres Repo; sonst andere Adresse oder
     abbrechen (dann Schritt 4). Bei `VISIBILITY=public` vorher warnen: Azure DevOps hat
     keine öffentlichen Projekte; der Umzug läuft nur weiter, wenn das Projekt privat wird
     (`VISIBILITY=private`, die public-only-Dateien kommen in Schritt 4 als `removed`).
   - **Remotes:** Hat das Projekt einen `origin`, behält er seine Adresse unter dem
     Namen des alten Hosts (`git remote rename origin <alter-host>`), auch bei Ziel
     `git` — sonst meldete `host` danach dauerhaft einen Widerspruch, und jeder Abgleich
     böte den Umzug zurück an; ist der Name belegt, nach einem anderen fragen — nichts
     überschreiben. Der neue `origin` ist die Adresse des neuen Repos (`git remote add
     origin <url>`); bei Ziel `git` gibt es keinen, bis der Nutzer selbst einen setzt
     (etwa ein Bare-Repo auf einem NAS).
   - **Antworten:** `HOST` auf das Ziel, auf `github` dazu `OWNER`, auf `azure`
     `VISIBILITY=private`. Bietet das Ziel die Stufe `DEPENDENCY_UPDATES` nicht
     (`MANIFEST.md` § Hosts), vorher nach einer Stufe des Ziels fragen — Vorschlag: die
     höchste, die nicht über der bisherigen liegt; auf `git` nur `none` —, sonst lehnt
     der Render ab. Die Schalter des neuen Hosts prüft danach der Abgleich (A2 Schritt 2).
   - **Dateien:** A2 ab Schritt 3 mit den neuen Antworten — die Dateien des neuen Hosts
     kommen als `new` (je Datei bestätigt), die des alten als `removed` (Schritt 4, je
     Datei zum Entfernen angeboten).
3. **Push nur auf eigene, ausdrückliche Bitte** — dann `git push -u origin --all` und
   `git push origin --tags`. Ohne Bitte nennt der Bericht die Befehle.
4. **Scheitert ein Schritt** (Name auf dem Host vergeben, `gh` nicht angemeldet, das
   Azure-Repo nicht erreichbar oder nicht leer): anhalten. `HOST` bleibt, wie er war,
   und der Bericht nennt, was schon geschehen ist (etwa ein angelegtes Repo oder ein
   umbenannter Remote) und wie es zurückgeht. Mit dem Argument `host` endet der Lauf
   hier, das Protokoll schließt mit `aborted`; kam der Umzug aus A2 Schritt 2, geht der
   Abgleich weiter, und der gescheiterte Umzug ist ein abgebrochener Schritt im Protokoll
   (Protokoll des Laufs).
5. **Bericht:** neuer Host, Remotes, angelegte und entfernte Dateien; bei
   `VISIBILITY=public` der Hinweis, dass das Repo privat angelegt ist und erst über
   `/coding-kit:go-public` öffentlich wird. Ab dem nächsten Commit gilt die
   Commit-Adresse des neuen Hosts (`/coding-kit:step-done` § 5a); frühere Commits
   bleiben, wie sie sind. Als Handarbeit nennen: Issues, Pull Requests, Wiki, CI-Secrets
   und Repo-Einstellungen überträgt das Kit nicht, und das alte Repo wird weder gelöscht
   noch archiviert. Auf `azure` dazu die Schritte im Web wie `/coding-kit:new-project`
   im Abschlussbericht (Pipeline registrieren nach dem Push, Agent, Renovate); die
   Commit-Adresse ist `CODING_KIT_EMAIL_AZURE`, sonst fragt step-done.

---

## Teil G — Globale Kit-Regeln (Kit → Rechner)

Die globalen Kit-Regeln liegen als `rules/coding-kit.md` im Claude-Config-Ordner; Claude
Code lädt sie in jeder Session wie die CLAUDE.md. Sie entstehen aus der Kit-Datei und den
Werten der Personal-Config (Antwortsprache, Erklär-Niveau, Notiz). Die `CLAUDE.md` im
selben Ordner gehört allein dem Nutzer.

**Wann:** mit `global` immer; in jedem anderen Lauf außer `revise` einmal nach dem letzten
Projekt, aber nur, wenn `rules/coding-kit.md` existiert oder G1 eine alte Kit-Kopie
findet. Im Modus `status` nur berichten (G1, die Zeilen aus G3, Hinweise aus G5, die
Werte aus G7, den Stand aus G8) und nichts schreiben — weder Werte noch Regeln noch
Basis noch Settings noch Startdatei. G7 und G8 laufen nur mit `global`.

### G1. Stand

- **Config-Ordner** `<config>`: der Ordner hinter `global`, sonst `$CLAUDE_CONFIG_DIR`,
  sonst `~/.claude` (in der Shell: `printf '%s\n' "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"`).
  Darin `rules/coding-kit.md` (Kit-Regeln), `CLAUDE.md` (persönlich) und
  `coding-kit.env` (Personal-Config). Mit `global <ordner>` liegt auch die Basis im
  Stellvertreter-Ordner (`<ordner>/.global-base` statt `${CLAUDE_PLUGIN_DATA}/global-base`).
- **Kit-Regeln:** Gibt es `<config>/rules/coding-kit.md` und steht in der ersten Zeile
  `<!-- coding-kit:global-rules -->`? Ohne diese Kennung ist die Datei **fremd**: nie
  anfassen, melden und mit G7 weitermachen — die Settings hängen nicht an den Regeln.
- **Alte Kit-Kopie:** Enthält `<config>/CLAUDE.md` die Kopfzeile der früheren Vorlage
  („Gepflegt als Vorlage im coding-kit …"), ist sie eine Kopie aus der Zeit, als das Kit
  die CLAUDE.md selbst setzte → G4. Ohne diese Zeile ist die CLAUDE.md **selbst
  angelegt** → nur G5.
- **Werte:** `sh <skript> render-global <kit> <config>/coding-kit.env <tmp>/global` — die
  `key`-Zeilen zeigen, was gesetzt (`set`), bewusst leer (`empty`) oder noch nie
  festgelegt ist (`missing`): die drei Werte der Regeln (Antwortsprache, Erklär-Niveau,
  Notiz) und die Vorauswahl der Abhängigkeits-Updates neuer Projekte
  (`CODING_KIT_DEFAULT_UPDATES`). Die env-Datei nicht ausgeben, die `key`-Zeilen von
  `render-global` genügen — sie enthält auch Identitätswerte.
- **Projekte-Ordner:** `sh <skript> synced-folder --config <config>/coding-kit.env`.
  Meldet er `synced <dienst> <ordner>`, kommt ein Hinweis in den Bericht, auch im Modus
  `status`: Der Projekte-Ordner (`CODING_KIT_PROJECTS_DIR`) liegt in `<ordner>`, und
  dieser Ordner gehört zu OneDrive (`onedrive`), Dropbox (`dropbox`), iCloud Drive
  (`icloud`), einem Cloud-Speicher wie OneDrive oder Google Drive (`cloudstorage`) oder
  zu „Schreibtisch & Dokumente“ mit Cloud-Sync, meist iCloud (`desktop-documents`) — der
  Sync kann Git-Repos dort mit Konflikten und Sperren beschädigen. Sicherer ist ein
  Ordner außerhalb, etwa `~/Coding-Projects`: die Projekte dorthin verschieben und den
  Wert in der Personal-Config von Hand anpassen; das Kit verschiebt nichts. Der Satz,
  dass nichts verschoben wird, gehört in den Hinweis, und der Dienst steht dort mit
  seinem Namen, nicht als Kürzel. Der Skill schreibt deswegen auch nichts in die
  Personal-Config. `local` und `none` → nichts melden.

### G2. Werte ergänzen

Fehlt einer der drei Werte der Regeln (`missing`), den Skill `explain-level` mit
`<config>/coding-kit.env` als Personal-Config starten; er fragt nur, was offen ist, und
gibt den Pfad der Datei mit den Werten zurück — die echte oder, solange das Kopieren nicht
freigegeben ist, eine in `<tmp>`. Danach `<tmp>/global` löschen und mit genau dieser Datei
neu rendern. `empty` ist eine bewusste Wahl: nicht nachfragen. Werte nie selbst in die
env-Datei schreiben.

**Vorauswahl der Abhängigkeits-Updates:** Fehlt `CODING_KIT_DEFAULT_UPDATES` (`missing`),
einmal fragen, welche Stufe `/coding-kit:new-project` künftig vorschlagen soll — die vier
Stufen je mit einem Satz wie dort in Schritt 2.2, dazu, dass der Git-Dienst eines
Projekts sie begrenzen kann (dann gilt die höchste, die er bietet und die nicht darüber
liegt) _(Default: `all`)_. Nach Freigabe `sh <skript> set-global <kit>
<config>/coding-kit.env <tmp>/neu 'CODING_KIT_DEFAULT_UPDATES=<stufe>'`, dann
`cp <tmp>/neu/coding-kit.env <config>/coding-kit.env`; das Skript schreibt den Kommentar
der Kit-Regeln mit. Steht zugleich die Umbenennung der alten Commit-Adresse an (unten),
beides in einem Aufruf: `set-global --rename-legacy` mit
`'CODING_KIT_DEFAULT_UPDATES=<stufe>'` — ein zweiter Aufruf in denselben Ordner
scheiterte, und er läse die env-Datei, bevor die erste Änderung kopiert ist. `empty` ist eine bewusste Wahl: nicht nachfragen. Im Modus `status`
nur berichten.

**Alte Commit-Adresse:** Meldet `render-global` eine Zeile `legacy` — die Adresse steht
noch unter `CODING_KIT_GIT_NOREPLY_EMAIL` aus der Zeit vor den Schlüsseln je Host —,
die Umbenennung anbieten: `sh <skript> set-global --rename-legacy <kit>
<config>/coding-kit.env <tmp>/neu` schreibt sie nach `CODING_KIT_EMAIL_GITHUB` (bei
`superseded` gilt der neue Schlüssel schon, der alte entfällt nur) und entfernt den alten
Schlüssel; die Adresse selbst sieht dabei niemand. Nach Freigabe
`cp <tmp>/neu/coding-kit.env <config>/coding-kit.env`. Bis dahin gilt der alte Schlüssel
für GitHub weiter. `CODING_KIT_GITHUB_LOGIN` bleibt, wie er ist.

### G3. Abgleich

- **Erstmals einrichten** (keine `rules/coding-kit.md`, keine alte Kopie): die gerenderte
  Datei `<tmp>/global/rules/coding-kit.md` zeigen, auf Widersprüche zur CLAUDE.md hinweisen
  (G5) und nach Freigabe nach `<config>/rules/coding-kit.md` kopieren (den Ordner `rules/`
  bei Bedarf anlegen).
- **Vorhanden:** `sh <skript> zones --snapshot <basis> <config> <tmp>/global <tmp>/gzones`
  (`<basis>` wie G1). **diesmal nicht** für eine Zone, die der Datei fehlt, heißt hier
  wie in A2 Schritt 7: einen Grund in einer Zeile erfragen; G6 stellt die Zone damit
  zurück, und der nächste Abgleich meldet sie als `deferred`. Je Zeile (Ziel `rules/coding-kit.md`, Art `section`):
  - `differs` → Diff `<tmp>/gzones/.zones/section/<Name>.project` → `.template` zeigen,
    mit dem Grund, wenn er erkennbar ist (neue Kit-Fassung laut CHANGELOG oder geänderter
    Wert); **übernehmen** / **diesmal nicht**.
  - `new` → eine Kit-Zone, die die Basis nicht kennt (neue Kit-Fassung): Inhalt
    `<tmp>/gzones/.zones/section/<Name>.template` mit dem Grund aus dem CHANGELOG zeigen;
    **einsetzen** / **diesmal nicht** / **nicht einsetzen (Opt-out)** — G6 setzt danach
    den Render als Basis, eine Zone ohne Rückstellung gilt dann als abgewählt.
  - `deferred` → ein früherer Abgleich hat die Zone zurückgestellt: Datum und Grund aus
    `<tmp>/gzones/.zones/section/<Name>.deferred` und den Inhalt zeigen; **einsetzen**
    (Lauf mit dem Namen) / **weiter zurückstellen** (das Datum bleibt) / **abwählen**.
  - `override` → der Nutzer hat die Zone geschützt: nur auflisten; steht statt `-` eine
    Zählung, hat sich die Kit-Zone seit dem letzten Abgleich geändert — den Diff `.base`
    → `.template` zur Info zeigen.
  - `opted-out` → die Basis kennt die Zone, ihr Markerpaar fehlt = dauerhafter Opt-out
    (auch wenn alle Marker fehlen): nur auflisten, mit dem Angebot, sie zurückzuholen
    (Lauf mit dem Namen; steht ihr Text noch da, setzt das Skript nur die Marker).
  - `bare` → die Basis kennt die Zone nicht, ihr Text steht wörtlich ohne Marker in der
    Datei: **Marker setzen** (Lauf mit dem Namen) / **diesmal nicht** / **so lassen**
    (Opt-out).
  - `unconfirmed` → es gibt keine Basis (G6 lief nie, oder der Datenordner des Plugins
    ist neu): einmal fragen — **einsetzen** (Lauf mit dem Namen) / **diesmal nicht** /
    **abgewählt lassen**.
  - `removed` → das Kit hat die Zone gestrichen: Inhalt `.project` mit dem Grund aus dem
    CHANGELOG zeigen; **entfernen** (das Skript nimmt die Zone samt Inhalt heraus) /
    **behalten** (bleibt als eigener Text, ab dem nächsten Abgleich `local`).
  - `local` → eine Zone, die weder Kit-Datei noch Basis kennen, oder eine gestrichene
    mit Override-Zeile: melden, nicht anfassen.
  - `unmarked` → die Datei hat keine Zonen mehr, und weder Basis noch wörtlicher Text
    helfen weiter. Ohne Kennung ist sie fremd (G1). Mit Kennung hat der Nutzer die Marker
    entfernt oder die Datei umgeschrieben: **Marker setzen** wie in A3 Schritt 4 (reine
    Wrapper um die wiedererkennbaren Abschnitte, dann `zones` erneut) / **diesmal nicht**
    (einsetzen lässt sich eine Zone in eine Datei ohne Marker erst, wenn die Marker
    stehen) / **abgewählt lassen** (nur melden).
  - `broken` → melden und die Reparatur von Hand anbieten; `identical` nur zählen.
    `no-file`, `new-file` und `skipped` kommen hier nicht vor: Der Abgleich läuft nur,
    wenn die Regeldatei existiert, und der Config-Ordner hat keine Registry.

  **Übernehmen** wie in A2 Schritt 6: Sind genau die Zonen mit `differs`, `new` und
  `removed` angenommen, `<tmp>/gzones/rules/coding-kit.md` nach
  `<config>/rules/coding-kit.md` kopieren; sonst `zones` mit den Namen der angenommenen
  Zonen in ein frisches `<tmp>/gzones-ok` laufen lassen (`opted-out`, `bare`,
  `unconfirmed` und `deferred` nur so) und dieses Ergebnis kopieren. Nie selbst Zonen einsetzen, entfernen oder
  abschreiben.
- Ist eine Zone `differs`, weil der Nutzer sie auf dem Rechner geändert hat, und nützt
  die Änderung allen: anbieten, sie dem Kit vorzuschlagen (`propose-to-template`, Art
  globale Regel).

### G4. Migration einer alten Kit-Kopie

Die alte `CLAUDE.md` enthält die Kit-Regeln von damals; daneben die neuen einzurichten
hieße, sie doppelt und teils widersprüchlich zu laden. Deshalb beides in einem Schritt:

1. **Regeln vorbereiten** wie G3 „Erstmals einrichten", noch nicht schreiben.
2. **CLAUDE.md bereinigen:** einen Entwurf `<tmp>/CLAUDE.md` ohne Titel und Kopfzeile der
   alten Vorlage und ohne die Abschnitte, die die Kit-Datei abdeckt (Sprache & Stil,
   Git & Commits, Graphiti Memory, Arbeitsweise). Zeilen in diesen Abschnitten, die nicht
   wörtlich in der gerenderten Kit-Datei stehen, einzeln vorlegen: **persönlich
   behalten** (bleibt in der CLAUDE.md) / **dem Kit vorschlagen** (`propose-to-template`,
   Art globale Regel) / **streichen** (eine frühere Kit-Fassung, z. B. die alte
   Sprachregel). Alles außerhalb dieser Abschnitte bleibt unverändert.
3. **Vorschau:** die neue Regeldatei und den Diff alte → neue CLAUDE.md. Nach Freigabe
   erst die Regeldatei, dann die CLAUDE.md schreiben. Bleibt in der CLAUDE.md nichts
   Persönliches, stattdessen das Löschen anbieten. Lehnt der Nutzer die Bereinigung ab,
   auch die Regeldatei nicht schreiben und den Grund nennen.

### G5. Selbst angelegte CLAUDE.md

Nie schreiben. Sie lesen und gegen die gerenderte Kit-Datei halten: Widerspricht eine
Regel einer Kit-Regel (z. B. eine andere Antwortsprache oder Commit-Regel), das melden —
bei Widersprüchen folgt Claude beliebig einer Seite. Lösungen anbieten, nicht selbst
umsetzen: den Wert ändern (`explain-level`), die Kit-Zone ändern und mit einer
Override-Zeile schützen, ihr Markerpaar löschen (Opt-out) oder die eigene Regel
streichen. Eine allgemein nützliche eigene Regel → `propose-to-template` anbieten (Art
globale Regel).

### G6. Stand merken

Nach dem Dialog — auch wenn der Nutzer Änderungen abgelehnt hat — und nur, wenn die
Kit-Regeln jetzt eingerichtet sind: `sh <skript> snapshot --snapshot <basis> <config>
<tmp>/global rules/coding-kit.md`, mit `--defer-zone <Name> '<Grund>'` vor `<config>` je
fehlende Zone, die in G3 **diesmal nicht** oder **weiter zurückstellen** bekam (ein
Apostroph im Grund wird `'\''`; ohne die Option fällt ein früherer Eintrag weg). Der
Hinweis beim Session-Start vergleicht den Render mit dieser Basis; abgelehnte und
zurückgestellte Änderungen meldet er erst wieder, wenn sich Kit oder Werte erneut
ändern. Danach sagen, dass die neuen Regeln ab der nächsten Session gelten.

Die Basis gehört dem **laufenden** Plugin: nur `<basis>` aus § 0 bzw. G1, nie der
Datenordner einer anderen Plugin-Quelle — etwa des installierten Plugins, wenn diese
Session mit `--plugin-dir` läuft. Nicht danach fragen. Grund: Der Hook jeder Quelle
vergleicht mit ihrer eigenen Kit-Datei; eine fremde Basis passt nicht dazu und brächte
dort in jeder Session den Hinweis. Hat die andere Quelle eine ältere Kit-Datei, meldet
sie sich nach ihrem Update einmal; dann setzt ein normaler Lauf nur die Basis — das dem
Nutzer am Ende sagen.

### G7. Nutzer-Settings von Claude Code

Zwei Werte in `<config>/settings.json` empfiehlt das Kit. Jeder wird einzeln mit Grund
angeboten, nie ungefragt geschrieben:

- **`"autoMemoryEnabled": false`** — die Auto-Memory aus, für alle Projekte, auch die,
  die das Kit nicht pflegt. Grund: Sie liegt nur auf diesem Rechner; Projektwissen
  gehört in den Graph oder ins Repo (`docs/notes.md`). In Kit-Projekten ist sie über
  deren `.claude/settings.json` ohnehin aus, auch wenn der Nutzer hier ablehnt — der
  globale Wert ist ein Extra für alles andere. Vorhandene Notizen bleiben liegen und
  werden danach nicht mehr geladen.
- **`"cleanupPeriodDays": 365`** — Claude Code hebt die lokalen Transkripte ein Jahr
  statt 30 Tage auf. Grund: Sie sind der Rückweg für Graphiti-Episoden, die der Server
  verliert, und helfen, den Auto-Memory-Ordner eines Projekts zu finden. Sie brauchen
  dafür mehr Platz auf der Platte.

1. `sh <skript> settings <config>` (aufgelöster Pfad wie § 0). `file invalid` → melden
   und nichts anbieten. Ein Wert, der schon passt (`autoMemoryEnabled` ist `false`,
   `cleanupPeriodDays` ab 365), nur melden; `duplicate` → melden, nicht anbieten.
2. Die übrigen Werte einzeln anbieten, ein kleinerer `cleanupPeriodDays` mit seinem
   Wert: **setzen** / **nicht setzen** (der nächste `global`-Lauf fragt wieder).
3. Die bestätigten Werte: `sh <skript> set-settings <config> <tmp>/settings NAME=value…`,
   den Diff `<config>/settings.json` → `<tmp>/settings/settings.json` zeigen und nach
   OK kopieren. Alle anderen Einträge bleiben; die Werte gelten ab der nächsten Session.

### G8. mise in jeder Shell

Die Tools, die ein Projekt mit mise festlegt (`mise.toml`), erreichen Terminal, VS Code
und Claude Code nur, wenn die Aktivierung von mise am Ende der Startdatei der
interaktiven Shell steht — nach anderen Tool-Managern wie nvm. Sonst fehlen Tools, die es
nur über mise gibt, oder es laufen andere Versionen als die festgelegten. Claude Code
übernimmt den `PATH` vom Programm, das es startet; die Shell dieser Session zeigt also,
was zählt. Unter Windows übernehmen die Programme den `PATH` aus der Windows-Umgebung,
nicht aus einer Shell: Dort gehört der Shims-Ordner von mise vorn in den Benutzer-PATH,
keine Zeile in eine Startdatei. Mit `global <ordner>` (Test) nur berichten: Die
Startdatei und der Benutzer-PATH liegen außerhalb des Stellvertreter-Ordners.

1. `sh <skript> mise-check` (aufgelöster Pfad wie § 0). Er liest nur die Umgebung und
   meldet `rc` (Startdatei), `line` (Stand der Zeile darin), `shims` (Ordner), nur unter
   Windows `userpath` (steht der Ordner im Benutzer-PATH: `present`, `absent`, `unknown`),
   `activated`, je überdecktem Werkzeug `shadowed` mit dem Ordner davor, `add` (die Zeile
   für diese Shell) und als letzte Zeile `verdict` — die Entscheidung trifft das Skript,
   der Skill formuliert nur.
2. Je `verdict`:
   - `ok` → nichts melden (im Modus `status`: mise aktiv).
   - `commented` → melden, dass die Aktivierung in der Startdatei nur auskommentiert
     ist, mit der Zeile aus `add`; nichts schreiben.
   - `manual` (bash, fish oder eine andere Shell) → die Zeile aus `add` zum Eintragen am
     Ende der Startdatei nennen, bei `add -` auf `mise activate --help` verweisen; dazu
     überdeckte Werkzeuge mit ihrem Ordner. Nichts schreiben. Unter Windows (Zeile
     `userpath` da) statt der Zeile: bei `userpath unknown` die überdeckten Werkzeuge mit
     Ordner und den Weg von Hand wie bei `offer-path` nennen — wo der Ordner steht, ist
     dann nicht bekannt; sonst kommen die überdeckten Werkzeuge aus dem System-PATH oder
     der Git Bash, die vor dem Benutzer-PATH stehen — ändern nur mit Admin-Rechten oder
     das Werkzeug dort entfernen.
   - `restart` → die Zeile steht schon (Windows: der Ordner steht im Benutzer-PATH); sie
     wirkt nach einem Neustart von Terminal bzw. VS Code.
   - `offer-path` (Windows) → das Eintragen anbieten, mit dem Grund — mise nicht aktiv,
     bzw. welche Werkzeuge aus welchem Ordner des Benutzer-PATH davor kommen — und dem
     Ordner aus `shims` in Windows-Schreibweise (`cygpath -w`), der vorn in den
     Benutzer-PATH kommt: **eintragen** / **nicht eintragen** (der nächste `global`-Lauf
     fragt wieder). Abgelehnt: den Weg von Hand nennen — den Ordner ganz vorn in den
     Benutzer-PATH (Windows-Einstellungen, „Umgebungsvariablen für dieses Konto
     bearbeiten“).
   - `hook` → die überdeckten Werkzeuge und den Ordner nennen: nach einem Neustart
     erneut prüfen; bleibt es, wechselt etwas die Version beim Ordnerwechsel (etwa ein
     Hook von nvm). Nur melden.
   - `offer` → die Zeile anbieten, mit dem Grund — mise nicht aktiv, bzw. welche
     Werkzeuge aus welchem Ordner kommen: **anhängen** / **nicht anhängen** (der nächste
     `global`-Lauf fragt wieder).
3. Angenommen: `sh <skript> set-mise <rc> <tmp>/mise` schreibt die Startdatei mit der
   angehängten Zeile; den Diff `<rc>` → `<tmp>/mise/<name>` zeigen und nach OK
   kopieren. Stand die Zeile schon weiter oben (`present`), sagen, dass die ältere raus
   kann — das entscheidet der Nutzer. Danach: Terminal bzw. VS Code neu starten; eine
   neue Claude-Session allein übernimmt den alten `PATH`.
   Windows (`offer-path`) angenommen: `sh <skript> set-mise-path` schreibt den
   Benutzer-PATH selbst — die Zustimmung oben ist die Freigabe dafür; die übrigen
   Einträge bleiben, wie sie sind. Es meldet `written user-path <ordner>`; scheitert
   es, den Weg von Hand nennen. Danach Terminal bzw. VS Code ganz schließen und neu
   starten.
