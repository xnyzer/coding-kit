# Skill-Authoring-Konvention

Verbindliche Regeln für alle Skills in diesem Plugin. Neue Skills erst gegen diese Liste
prüfen, dann bauen.

## Ablage & Struktur

- Ein Skill = ein Ordner: `plugins/coding-kit/skills/<skill-name>/SKILL.md`.
- `<skill-name>` ist lowercase-kebab und identisch mit dem `name:`-Frontmatter-Feld.
- Plugin-Skills sind immer namespaced sichtbar: `/coding-kit:<skill-name>`.
- Hilfsdateien eines einzelnen Skills (Vorlagen, Scripts) liegen im Skill-Ordner;
  Skripte, die mehrere Skills teilen, unter `plugins/coding-kit/scripts/` (§ Hilfsskripte).
  Scripts referenzieren nur relative Pfade bzw. `${CLAUDE_PLUGIN_ROOT}`.
- **Das Projekt-Template** liegt im Plugin unter `template/` (`MANIFEST.md`, `core/`,
  `modules/`). Skills nennen es immer als `${CLAUDE_PLUGIN_ROOT}/template/…` — nie einen
  Checkout, Klon oder absoluten Pfad. Claude Code ersetzt `${CLAUDE_PLUGIN_ROOT}` beim
  Laden **im Skill-Text**; als Umgebungsvariable in Shell-Befehlen gibt es sie nicht,
  dort den aufgelösten Pfad verwenden. Gemeinsame Auflösung: `/choose-stack` § 0, andere
  Skills verweisen darauf. `just check` prüft, dass jeder genannte
  `${CLAUDE_PLUGIN_ROOT}/…`-Pfad existiert und Formatangaben, Marker und Optional-Blöcke
  zum MANIFEST passen.
- **Sitzungs-ID:** `${CLAUDE_SESSION_ID}` ersetzt Claude Code ebenso im Skill-Text, durch
  die ID der laufenden Sitzung; als Umgebungsvariable gibt es sie nicht. Genutzt für die
  Sitzungsmarke des Stop-Hooks (update-conventions). Ein Skript, das die ID annimmt, lässt
  nur erlaubte Zeichen zu — so fällt ein nicht eingesetzter Platzhalter auf.

## Frontmatter

**Pflicht in jedem Skill** (Plugin und repo-lokal): `name`, `description`,
`disable-model-invocation` und `user-invocable`. Die beiden Flags stehen immer
ausdrücklich da, auch wo sie dem Standard entsprechen, und wörtlich als `true` oder
`false` — Claude Code nähme auch `yes` oder `on`, das Kit nicht. Der Validator prüft das.

| Flag | `true` | `false` |
|------|--------|---------|
| `disable-model-invocation` | Nur der Nutzer startet den Skill (z. B. prep-step, audit-code). Die Beschreibung steht nicht im Kontext. | Auch Claude startet ihn. Die Beschreibung steht in jeder Runde im Kontext. |
| `user-invocable` | Slash-Command `/coding-kit:<name>`. | Hintergrund-Skill ohne Slash-Command, den Claude aus anderen Skills oder dem Gespräch startet (z. B. propose-to-template). Andere Skills nennen ihn ohne Slash und ohne „der Nutzer ruft auf"; die README führt ihn mit dem Zusatz *(Hintergrund)*. |

`user-invocable: false` zusammen mit `disable-model-invocation: true` ist verboten — einen
solchen Skill könnte niemand starten.

Ohne `disable-model-invocation: true` darf Claude den Skill selbst starten. Der Skill-Text
darf dem nicht widersprechen: nicht „der Nutzer hat …" oder „vorschlagen, den Skill
aufzurufen" formulieren, wenn Claude ihn direkt starten soll — sonst hält das Modell ihn
für nur manuell startbar.

Die `description` entscheidet, wann das Modell den Skill von sich aus zieht — präzise
formulieren, den wichtigsten Anwendungsfall zuerst, dann die Trigger-Situationen. Mit
`when_to_use` zusammen höchstens 1536 Zeichen: Darüber kürzt Claude Code sie in der
Skill-Liste (der Validator prüft die Grenze).

**Weitere Felder:** Claude Code kennt für Skills nur die Felder seiner
[Skill-Doku](https://code.claude.com/docs/en/skills.md) und ignoriert jedes andere ohne
Meldung, auch einen Tippfehler. Der Validator lässt deshalb nur diese zu (`SKILL_FIELDS` in
`scripts/validate.py`); bringt Claude Code ein neues Feld, kommt es dort dazu. Im Kit:

| Feld | Nutzung |
|------|---------|
| `argument-hint` | Pflicht, wenn der Skill ein Argument nimmt — in Anführungszeichen, z. B. `argument-hint: "[F-Nummer]"`; ohne sie wäre `[…]` eine YAML-Liste. |
| `disallowed-tools` | Wenn ein Skill bestimmte Tools nie nutzen darf (teach-step, handoff). |
| `model`, `effort` | Noch nicht — die Entscheidung hängt an der Verbrauchsmessung (F-046). |
| `context`, `agent`, `background` | Nicht genutzt — das unabhängige Review (F-037) läuft als Plugin-Agent (§ Plugin-Agents), weil die Doku offen lässt, ob ein Skill mit `context: fork` aus einem laufenden Skill heraus startet. |
| `shell` | Nicht genutzt — das Feld gilt nur für `!`-Befehle im Skill-Text, und die hat kein Skill des Kits; unter Windows läuft Claude Code mit Git Bash ohnehin in Bash (F-027). |
| `when_to_use`, `allowed-tools`, `hooks`, `paths`, `arguments`, `metadata`, `license`, `compatibility` | Nicht genutzt. |

`default-enabled` ist kein Skill-Feld; es gibt nur `defaultEnabled` im Plugin-Manifest.

## Plugin-Agents

Ein Skill, der einen Teil seiner Arbeit mit frischem Kontext erledigen lassen will (etwa
ein unabhängiges Review), startet einen **Agenten** aus `plugins/coding-kit/agents/` —
eine Markdown-Datei je Agent, `<name>.md`, aufgerufen als `coding-kit:<name>`. Der Agent
sieht das Gespräch nicht, nur seinen Auftrag und die CLAUDE.md des Projekts; was er
braucht, gibt ihm der Skill im Auftrag mit.

- **Kopfblock:** `name` (gleich dem Dateinamen), `description` (sagt, wer den Agenten
  startet — sonst zieht Claude ihn auch für fremde Aufgaben) und `tools`; dazu nach Bedarf
  `model` und `effort` (unten).
- **Nur lesend:** `tools` steht immer da und enthält nur `Read`, `Grep`, `Glob`. Ohne die
  Zeile erbte der Agent alle Werkzeuge; `Bash` könnte Dateien schreiben. Hooks und
  `permissionMode` wirken bei Plugin-Agents nicht — die Werkzeugliste ist der einzige
  Zaun.
- **Kein `${CLAUDE_PLUGIN_ROOT}`:** Die Ersetzung ist nur für Skill-Texte dokumentiert.
  Braucht der Agent eine Datei aus dem Plugin, nennt der Skill ihm den aufgelösten Pfad.
- **Nur im Projekt lesen:** Außerhalb des Arbeitsordners fragt Claude Code im
  Standardmodus bei jedem Lesen nach, und Agenten erben das. Was der Agent lesen soll —
  Ausgaben eines Skripts, vorbereitete Dateien aus `<tmp>` —, legt der Skill deshalb in
  einen Ordner des Projekts, den Git ignoriert, und löscht ihn danach (Vorbild:
  compare-template mit `private/template-migration/.compare.*`). Liegt das Projekt selbst
  außerhalb, bietet der Skill einmal `/add-dir` an.
- **Modell und Effort:** Ein Agent darf `model` und `effort` im Kopfblock festlegen, wenn
  seine Aufgabe es begründet; der Grund steht in der Feature-Datei. Der Skill startet ihn
  dann ohne eigene Angabe dazu — eine Angabe beim Aufruf ginge dem Kopfblock vor. Bisher:
  deviation-analyst mit `sonnet` und `medium`, weil er nach festen Regeln beschreibt, was
  ein Skript gerechnet hat, und keinen Code beurteilt; der Reviewer mit `opus` und
  `xhigh`, weil er an drei zurückgebauten Schritten mit bekannten Funden fast so viel fand
  wie Fable, für weniger als die Hälfte — Sonnet auf `xhigh` und Opus auf `high` fanden
  deutlich weniger, Sonnet auf `max` knapp weniger bei höheren Kosten (F-106). Für Skills
  bleibt es bei F-046 (§ Frontmatter).
- Der Validator prüft Name, Pflichtfelder, die Werkzeuge und dass nur Felder dastehen,
  die bei Plugin-Agents wirken (`AGENT_FIELDS` in `scripts/validate.py`).

## Sprache

- **Skill-Texte, Doku, README: Deutsch** (das Kit ist primär für den Eigenbedarf).
- **Englisch ist ausschließlich, was in Projekte gelangt oder dort wirkt:** der
  Template-Inhalt (`template/**`, inkl. MANIFEST); Commit-Messages, die der Skill
  vorschlägt; Texte, die der Stop-Hook in beliebigen Projekten ausgibt; Inhalte, die in
  Projektdateien geschrieben werden (dort gilt die Sprache der lebenden Doku des
  Projekts).

## Harte Verbote (Publishing-Hygiene — das Repo ist public)

- **Keine Personendaten:** keine Klarnamen, privaten E-Mail-Adressen, Kundennamen.
- **Keine absoluten lokalen Pfade** (`/Users/…`, `/home/…`) und keine privaten
  IPs/Hostnames.
- **Keine hartkodierte Identität:** GitHub-Login zur Laufzeit ermitteln (`git config`,
  `gh api user`). Die Commit-Adresse ist die des Projekt-Hosts: `template-sync.sh
  commit-email` liest sie aus der Personal-Config `~/.claude/coding-kit.env` (per
  Installer angelegt, nie committed), auf GitHub sonst zur Laufzeit über `gh api user` —
  Ablauf in step-done § 5a, andere Skills verweisen darauf.
- **Keine statischen Versionsstände** in Skill-Texten („aktuelles LTS" statt Zahl);
  aktuelle Stände zur Laufzeit per Websuche verifizieren.
- **Kein hartkodierter Projektzustand:** Skills dürfen nichts über ein konkretes Projekt
  wissen (Stack, Reifegrad, Feature-Stand). Alles Projektspezifische kommt zur Laufzeit
  aus der Projekt-CLAUDE.md, dem justfile und den Feature-Dateien unter `features/`.

## Pflicht-Bausteine

- **Projektkontext-Schritt (alle Workflow-Skills):** Projekt-CLAUDE.md lesen —
  Graphiti-group_id (Graphiti optional, ohne MCP das Lesen still überspringen), Sprache
  der lebenden Doku, Scope, Sicherheits-Postur.
- **Graphiti schreiben:** nur nach der Graphiti-Regel der globalen Kit-Regeln (Abschnitt
  Graphiti Memory); der Skill verweist darauf, statt eine eigene Inhaltsliste zu führen.
  Von sich aus schreiben nur: step-done einen Wegweiser, wenn ein Feature `DONE` wird;
  der Skill, der `DROPPED` oder `SUPERSEDED` setzt (add-feature, prep-step,
  refine-requirements), einen Wegweiser mit Grund bzw. Nachfolger; new-project die
  Gründungsepisode; go-public eine kurze Episode zum Wechsel auf public. Die Migration in
  update-conventions setzt `DROPPED` nur als Buchhaltung und schreibt nichts. Jede
  Schreibstelle schreibt nur mit Graphiti-Block; ist der Graph dann nicht erreichbar
  (kein MCP, oder `add_memory` scheitert), meldet sie das in einem Satz mit dem Text zum
  Nachtragen — nie still überspringen, nie nach `docs/notes.md` umleiten.
- **Stack-Agnostik:** Checks nur über die just-Standardrezepte (`just check` / `test` /
  `lint` / `format`); ohne justfile die projektüblichen Checks aus CLAUDE.md/README
  ermitteln — nie einen Stack raten.
- **M1 — Interview-Muster:** wenn ein Skill Eingaben braucht: **eine** Frage pro Antwort,
  immer mit empfohlenem Default; erst relevante Dateien lesen, dann fragen.
- **Erklärstil:** Wie ausführlich Claude erklärt, regelt das Erklär-Niveau der globalen
  Kit-Regeln (`/coding-kit:explain-level`). Skills schreiben deshalb keinen eigenen
  Erklärstil vor („für Einsteiger erklären", „knapp halten"); feste Ausgabeformate
  (Plan-Gerüst, Vorschau, Commit-Frage) bleiben, die Sprache darin folgt dem Niveau.
  Braucht ein Skill den Kenntnisstand (wie teach-step), nimmt er Stufe und Notiz als
  Vorauswahl und legt kein eigenes Profil an. Die Personal-Config schreibt ein Skill nur
  über `template-sync.sh set-global`.
- **M4 — Kontext-Recovery-Block** in jedem Skill, der über mehrere Schritte arbeitet:
  Feature-Datei re-lesen, `git status` + `git diff`, weitermachen ohne Doppelarbeit.
- **Dokumentmodell (ab 2.0.0):** Jede Aufgabe ist eine Datei `features/F-NNN-kurzname.md`
  mit Kopfblock, `features/INDEX.md` die Übersicht; Projektziele stehen im Überblick der
  Projekt-CLAUDE.md. Felder, Status, Index und Skript beschreibt das Template-MANIFEST
  § Features. Die Tabelle im Index erzeugt nur `scripts/features-index.sh write` im
  Projekt (`just features-index`) — kein Skill schreibt Tabellenzeilen von Hand.
- **F-Nummern-Toleranz:** Alt-Formate (F-9, F9, „1.2") lesen, Neues ausschließlich als
  F-NNN (dreistellig, Substeps F-006a) schreiben; die nächste Nummer aus der Zeile
  `next-feature:` in `features/INDEX.md`.
- **Status-Konvention:** Der Kopfblock der Feature-Datei trägt den Status als
  sprachinvariantes Token — `BACKLOG` (setzt add-feature) → `PLANNED` (prep-step) →
  `IN-PROGRESS` (step-done, erster Substep) → `DONE` (step-done, alles verbucht und
  belegt); aus jedem offenen Status `DROPPED` oder `SUPERSEDED` (add-feature, prep-step,
  refine-requirements). Kürzel in der Spezifikation (`AC-n`, `EC-n`, `[CLARIFY]`) bleiben
  ebenfalls englisch.
- **Altes Format:** Jeder Skill, der Feature-Dateien liest oder schreibt, erkennt ein
  Projekt vor 2.0.0 — `PROGRESS.md` mit `FEATURE-INDEX`-Block, keine `features/INDEX.md`
  — und verweist dann auf die Migration per `/coding-kit:update-conventions`, statt zu
  raten oder ins alte Format zu schreiben.
- **Freigabe-Gate (jeder Skill, der Feature-Dateien, den Index oder die Projektziele
  schreibt):** an der Schreibstelle den Standardsatz tragen — sinngemäß gleich in jedem
  Skill:

  > **Freigabe-Gate:** Jede neue oder geänderte Feature-Datei (`features/F-NNN-*.md`),
  > jede Änderung an `features/INDEX.md` und an den Ziel-Abschnitten im Überblick der
  > `CLAUDE.md` wird zuerst als Vorschau gezeigt und erst nach ausdrücklichem OK des
  > Nutzers geschrieben (ausgenommen: genau der zuvor freigegebene Text; die Tabelle
  > erzeugt danach das Skript). Lange Entwürfe (etwa ab 40 Zeilen) gehen als Datei nach
  > `private/` und werden nach dem Übernehmen gelöscht.

  Der Satz steht im Skill selbst, nicht nur hier: diese Doku liegt nicht im Plugin-Cache,
  Skills können sie zur Laufzeit nicht lesen. Fragen bündeln, wo es geht (step-done: eine
  Frage für Verbuchung und Commit).
- **Nie automatisch committen** — Commits werden vorbereitet und vorgeschlagen, der
  Nutzer entscheidet.
- **Doku-Commit:** Ein Skill, der nur Feature-Dateien und den Index schreibt
  (add-feature, prep-step), bietet danach einen eigenen Commit nur mit diesen Dateien an;
  den Ablauf beschreibt add-feature § 5, andere Skills verweisen darauf. step-done nennt
  ungesicherte Feature-Dateien einer anderen Nummer vor seinem Commit.

## Hilfsskripte

- **Was deterministisch sein muss, gehört in ein Skript, nicht in den Skill-Text:**
  Rendern, Mergen, Vergleichen — alles, was bei gleicher Eingabe gleich ausgehen muss und
  dessen Fehler (eine vergessene Zeile) niemand sähe. Der Skill zeigt die Ausgabe, berät
  und führt den Dialog; was das Skript kann, baut er nie selbst nach. Vorbild:
  `scripts/template-sync.sh` hinter new-project, update-conventions, choose-stack,
  choose-license, prep-step und step-done.
- **Auch das Einsetzen gehört ins Skript:** Ändert ein Ergebnis Teile einer Datei (Zonen,
  Fragmente), schreibt das Skript die fertige Datei in den Ausgabeordner, und der Skill
  kopiert sie. Nimmt der Nutzer nur einen Teil an, läuft das Skript ein zweites Mal mit
  den Namen der angenommenen Teile — nie von Hand einsetzen (Vorbild: `zones`).
- **Aufruf:** im Skill-Text als `${CLAUDE_PLUGIN_ROOT}/scripts/<name>.sh` nennen (der
  Validator prüft, dass es den Pfad gibt); in Shell-Befehlen den aufgelösten Pfad über
  `sh` aufrufen — die Variable gibt es dort nicht, und `sh` braucht kein Ausführungsrecht.
  Ergebnisse in ein frisches Temp-Verzeichnis, nie ungefragt ins Projekt — außer ein
  Agent soll sie lesen: dann in einen Ordner des Projekts, den Git ignoriert, der danach
  gelöscht wird (§ Plugin-Agents).
- **Stellvertreter für `.claude/`:** Schreibzugriffe dort fragt Claude Code einzeln ab.
  Ein Skript, das Projektdateien unter `.claude/` liest oder schreibt, nimmt deshalb je
  Datei eine Option mit einem anderen Pfad (Vorbild: `--answers`, `--registry`,
  `--snapshot` in `template-sync.sh`) — so rechnet der Skill mit vorbereiteten Dateien in
  `<tmp>` weiter, bis die Freigabe da ist, statt das Skript anzupassen.
- **Form:** POSIX sh mit Standardwerkzeugen (git, awk, sed …), kein Python-Zwang. Der
  Kopfkommentar beschreibt Befehle, Ausgabezeilen (tabulatorgetrennt) und Exit-Codes;
  geschrieben wird nur in die genannten Ordner.
- **Tests:** unter `tests/<name>/`, laufen unter dash und bash in `just check-all` und
  der CI; `just check` und der Pre-Commit-Hook nur, wenn eine Änderung einen Pfad aus
  `scripts/script-tests.sh` trifft — ein neuer Testordner kommt dort in die Liste.
  Sind mawk oder gawk installiert und nicht das Standard-awk, hängt der Testlauf je
  einen Durchgang mit ihnen an; die Zusammenfassung nennt die geprüften awks. mawk ist
  Standard auf Debian und Ubuntu, gawk auf Fedora und Arch, und das macOS-awk nimmt mehr
  hin als beide (z. B. ein Array namens `NF`), gawk reserviert mehr Namen als die anderen
  (z. B. `include`) — wer an einem Skript arbeitet, installiert deshalb mawk und gawk.
  Der Validator prüft `sh -n` und das Ausführungsrecht; die Versionsregel zählt
  `plugins/coding-kit/scripts/` zum Plugin-Inhalt.

## Versionierung & Test

- Jede inhaltliche Änderung am Plugin (Skills, Hooks, Skripte, Template): **Version in
  `plugins/coding-kit/.claude-plugin/plugin.json` über den gepushten Stand heben**
  (semver) und einen Eintrag in `plugins/coding-kit/CHANGELOG.md` schreiben; mehrere
  Commits dürfen sich eine unveröffentlichte Version teilen. Ändert sich Template-Inhalt,
  gehört er in den Abschnitt `### Template` des Eintrags. `just version-rule` prüft das
  vor jedem Commit und in der CI.
- Lokal testen: Eine Session im Kit-Repo läuft mit dem **installierten** Plugin. Neue
  Skill-Texte und Template-Inhalte testet man mit `claude --plugin-dir plugins/coding-kit`
  — die Kopie ersetzt das installierte Plugin für diese Session, und Skills wie Template
  kommen aus dem Arbeitsstand; weitere Änderungen holt `/reload-plugins` in die laufende
  Session. `claude plugin details coding-kit@xnyzer` zeigt das
  Komponenten-Inventar; frisch installierte Skills sind ggf. erst nach Session-Neustart
  sichtbar.
- `just check` validiert JSON/YAML-Syntax, Frontmatter-Pflichtfelder, Privacy-Regeln und
  den Vertrag zwischen Skills und Template — muss vor jedem Commit grün sein.
