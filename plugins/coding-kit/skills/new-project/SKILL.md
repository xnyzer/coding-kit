---
name: new-project
description: Neues Projekt anlegen — der Orchestrator. Erhebt die Short-Info, klärt Git-Host (GitHub, Azure DevOps oder nur Git)/Abhängigkeits-Updates/Name/Lizenz/Stack/Sichtbarkeit/Sprachen-Preset/group_id/Anforderungen (mit Defaults, Sub-Skills aufrufbar), zeigt einen Plan und baut nach Bestätigung ein Repo aus dem mitgelieferten Template — Platzhalter füllen, Modul einsetzen, template-version stempeln, Repo-Settings, Verifikation via just check. Trockenlauf mit Argument „dry-run". Nie ohne Bestätigung nach außen wirken.
argument-hint: "[Short-Info] [dry-run]"
disable-model-invocation: true
user-invocable: true
---

# Neues Projekt anlegen

Orchestrator über dem Template, das im Plugin mitkommt (`${CLAUDE_PLUGIN_ROOT}/template`).
**Jeder außenwirksame Schritt (Repo anlegen, Settings, Commit, Push) wird einzeln
bestätigt. Nie automatisch committen.**

Argument (optional): Short-Info — und/oder `dry-run` (Trockenlauf: alles zeigen — Fragen,
Plan, anzulegende Dateien — aber nichts ausführen).

## Kontext-Recovery

Bei Wiederaufnahme (Kompaktierung/Neustart): geklärte Werte aus dem bisherigen Verlauf
übernehmen; existiert der Projektordner schon, mit `git -C <dir> status` den Stand
feststellen und beim nächsten offenen Schritt weitermachen — nichts doppelt anlegen,
nichts ungefragt überschreiben.

## Schritt 0 — Short-Info erheben (M1)

Frage: **„Was soll das Projekt können?"** (Zweck, Scope, Zielnutzer, grobe Features).
Daraus die **Short-Info** destillieren: ein Satz, publishbar (keine privaten Details).
Bestätigen lassen — sie wird mehrfach wiederverwendet: Repo-Beschreibung, CLAUDE.md,
README-Intro, Graphiti-Episode, Namensfindung.

Stammt das Projekt aus einem vorhandenen Dokument (z. B. einer STARTPROMPT-Datei), dieses
zuerst lesen und die Short-Info daraus vorschlagen statt offen zu fragen.

## Schritt 1 — Template auflösen

Wie in `/choose-stack` § 0: das Template unter `${CLAUDE_PLUGIN_ROOT}/template`. Dann
`MANIFEST.md` lesen — sie ist der Vertrag für alles Folgende. **`manifest-format`
prüfen:** dieser Skill kann Format `2`; bei einer anderen Formatversion abbrechen und auf
ein Kit-Update verweisen. Die Version aus `${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json`
merken — sie wird gestempelt und füllt `TEMPLATE_VERSION`.

## Schritt 2 — Abfragen (eine Frage pro Antwort, je mit Default; Aufschieben erlaubt)

1. **Git-Host?** _(Default: was `sh ${CLAUDE_PLUGIN_ROOT}/scripts/template-sync.sh
   default-host <config>/coding-kit.env` nennt — `CODING_KIT_DEFAULT_HOST` der
   Personal-Config, ohne Eintrag `github`; `<config>` ist `$CLAUDE_CONFIG_DIR`, sonst
   `~/.claude`; meldet die Zeile `invalid`, den Wert nennen)_ — die Hosts aus
   `MANIFEST.md` § Hosts. `github` legt das Repo dort an; `azure` verbindet das Projekt
   mit einem leeren Repo, das der Nutzer im Web in seinem Azure-Projekt anlegt (Azure
   DevOps Services, ohne `az`); `git` legt das Projekt nur lokal per `git init` an, ohne
   Remote und ohne `gh`. Der Host steht danach als `HOST` in den Antworten und
   entscheidet, welche Dateien und Textblöcke das Projekt bekommt; wechseln lässt er sich
   später mit `/coding-kit:update-conventions host`.
2. **Abhängigkeits-Updates?** _(Default: was `sh ${CLAUDE_PLUGIN_ROOT}/scripts/template-sync.sh
   default-updates <config>/coding-kit.env <host>` nennt — `CODING_KIT_DEFAULT_UPDATES`
   der Personal-Config, ohne Eintrag `all`, wo der Host es bietet, sonst `none`; meldet
   die Zeile `unsupported`, sagen, dass der Host die gewünschte Stufe nicht bietet und die
   höchste darunter vorgeschlagen ist; bei `invalid` den Wert nennen)_ — nur die Stufen,
   die der Host bietet (`MANIFEST.md` § Hosts, Spalte „Dependency updates"), je mit einem
   Satz: `none` — nichts; `alerts` — GitHub warnt vor bekannten Sicherheitslücken in den
   Abhängigkeiten; `security` — es warnt und öffnet Pull Requests, die sie beheben
   (Dependabot); `all` — Renovate schlägt jedes Update vor, mit dem Preset des Kits
   (`renovate.json`); auf GitHub bleiben die Warnungen an, auf Azure warnt nichts.
   Bietet der Host nur `none` (`git`), entfällt die Frage; der Plan nennt die Stufe. Sie
   steht danach als `DEPENDENCY_UPDATES` in den Antworten; wechseln lässt sie sich später mit
   `/coding-kit:update-conventions` (beim Aufruf die gewünschte Stufe nennen). Die
   Personal-Config schreibt dieser Skill nie. Wird aus dem Projekt in 4a doch eines auf
   `git` (kein `gh`-Login, Azure-Adresse abgelehnt), gilt `none`.
3. **Name?** — direkt eingeben oder `/name-it` (nutzt die Short-Info und den Host).
   Ergebnis: lowercase-kebab; `PROJECT_NAME_SNAKE` ableiten.
4. **Sichtbarkeit?** _(Default: privat)_ — bestimmt die public-only-Dateien; auf die
   Sprachwahl hat sie keinen Einfluss. Auf `azure` entfällt die Frage: immer privat,
   denn Azure DevOps hat keine öffentlichen Projekte mehr (der Renderer lehnt `public`
   dort ab).
5. **Lizenz?** _(Default: Apache-2.0)_ — direkt (die Doppellizenz immer als
   `MIT OR Apache-2.0`), `/choose-license`, oder „später" (TBD; bei public nicht erlaubt —
   public braucht eine Lizenzdatei).
6. **Stack/Modul?** — direkt oder `/choose-stack` (Modus Neuanlage); „offen" →
   `docs-only`. Ergebnis inkl. CodeQL-Sprache aus dem `MODULE.md`.
7. **Sprachen?** Eine Frage mit Presets — den Vorschlag aus der Short-Info ableiten
   (Thema/Publikum des Projekts), **nicht** aus der Sichtbarkeit:
   - **A — Arbeitssprache + Englisch nach außen** _(Default)_: lebende Doku +
     CLAUDE.md-Prosa in der Arbeitssprache des Nutzers; Kommentare, Commit-Prosa,
     README englisch.
   - **B — alles Englisch.**
   - **C — alles Arbeitssprache** (Conventional-Tokens bleiben englisch).
   - **D — individuell:** die fünf Dimensionen einzeln abfragen (lebende Doku,
     CLAUDE.md-Prosa, Kommentare, Commit-Prosa, README) — freie Sprachwahl.

   Ergebnis sind die Werte der fünf `LANG_*`-Platzhalter. Immer englisch (nicht
   konfigurierbar): Identifier, Conventional-Commit-Tokens, Status-Tokens,
   Governance-Doku.
8. **Graphiti-group_id?** _(Default: Projektname, wenn die Session Graphiti-Werkzeuge
   hat (`add_memory`, `search_memory_facts`); sonst „kein Graphiti")_ — „kein Graphiti"
   entfernt den optionalen Graphiti-Block; Wissen ohne Ort im Repo geht dann nach
   `docs/notes.md`, die das Template anlegt. Nachrüsten lässt sich der Block später per
   `/coding-kit:update-conventions` (`graphiti` in `OPTIONAL` und eine `GROUP_ID` in den
   Antworten, Schritt 2). Eine group_id trotz fehlender Werkzeuge ist erlaubt: Ein
   anderer Rechner kann Graphiti haben.
9. **Anforderungen jetzt oder später?** _(Default: jetzt via `/define-requirements`)_ —
   „später" lässt die Ziel-Abschnitte der CLAUDE.md mit ihren Platzhaltern und
   `features/INDEX.md` leer, wie gerendert.

Bereits Bekanntes (aus Argument/Verlauf) nicht erneut abfragen.

## Schritt 3 — Plan anzeigen

Kompakt: alle geklärten Werte + die Ausführungsschritte aus Schritt 4 (inkl. der exakten
Zeile zum Anlegen — `gh repo create` bzw. `git init`, auf `azure` die Web-Schritte und
`git init` mit `origin`) und die Host-Schritte, die der gewählte Host nicht kann, als
übersprungen. Auf `github` nennt der Plan den **Repo-Schutz** (§ 4a) mit einem Satz zur
Wirkung — niemand kann den Standard-Branch löschen oder per Force-Push überschreiben und
keinen Tag `v*` verschieben oder löschen; ein veröffentlichtes Release lässt sich nicht
austauschen — und dass GitHub ihn privaten Repos nur mit bezahltem Plan gibt, sonst kommt
er mit `/coding-kit:go-public`. Er ist vorgewählt; der Nutzer kann ihn hier abwählen.
Der Plan nennt die **Stufe der Abhängigkeits-Updates** und was sie einrichtet: auf
`github` die Dependabot-Schalter, die 4c setzt (`alerts`: Warnungen an,
Sicherheitsupdates aus; `security`: beide an; `all`: Warnungen an, die Sicherheitsupdates
bleiben, wie GitHub sie anlegt, bis Renovate läuft), bei `none` keinen; bei `all` dazu
`renovate.json` und dass die Renovate-App das Repo erfassen muss — ein Klick in ihren
Einstellungen, den das Kit nicht übernimmt; auf `azure` bei `all` `renovate.json`, das
erst wirkt, wenn die Organisation Renovate laufen lässt. Mit der Bestätigung des Plans
sind die Schalter freigegeben.
Hat das `MODULE.md` des gewählten Moduls einen Abschnitt `## Prerequisites`, gehört er
auch in den Plan (Regeln: `/choose-stack` § Voraussetzungen der Toolchain). **Explizit bestätigen lassen** („Ausführen? j/N"). Im
**Trockenlauf** hier enden: zusätzlich die Ziel-Dateiliste zeigen — die Zeilen von
`render --seeds` (§ 4b) mit Antworten in einem Temp-Verzeichnis —, sonst nichts
ausführen.

## Schritt 4 — Ausführen

### 4a. Repo anlegen (bestätigt)

Host-Schritte nach `MANIFEST.md` § Hosts (Absatz „Host steps in a skill"): Kann der Host
einen Schritt nicht oder ist seine CLI nicht angemeldet, den Schritt als übersprungen
ausweisen und weitermachen.

Zuerst prüfen, dass es den Ordner `$CODING_KIT_PROJECTS_DIR/<name>` noch nicht gibt —
sonst zurück zu Schritt 2.3, bevor auf dem Host etwas entsteht (ein angelegtes Repo
bliebe sonst verwaist).

**Host `github`** — ist `gh` nicht angemeldet, nicht anlegen: auf `gh auth login`
hinweisen und fragen, ob es danach weitergeht oder das Projekt als `git` entsteht.

```bash
cd "$CODING_KIT_PROJECTS_DIR"
gh repo create "$(gh api user --jq .login)/<name>" --private|--public --clone
```

Das Repo entsteht **leer**; die Dateien schreibt erst 4b. **Kein separates `git init`** —
der Klon des leeren Repos übernimmt den Default-Branch des Remotes; `git branch
--show-current` muss `main` zeigen (die CI-Vorlage triggert auf `main`), sonst vor dem
ersten Commit `git symbolic-ref HEAD refs/heads/main`.

**Repo-Schutz** (nicht abgewählt, Schritt 3): gleich nach dem Anlegen, damit der Render
in 4b weiß, ob der Block `repo-protection` in die `CONTRIBUTING.md` gehört.
`sh <schutz> apply <projekt>` — `<schutz>` ist
`${CLAUDE_PLUGIN_ROOT}/scripts/repo-protection.sh`, in Shell-Befehlen der aufgelöste Pfad.
Die Rulesets lassen sich am leeren Repo anlegen; der erste Push legt `main` an, und
das bleibt erlaubt. Danach:

- Exit 0 (`protection active`) → `repo-protection` kommt in `OPTIONAL` (4b, Schritt 1).
- Zeile `protection unavailable` (ein privates Repo ohne bezahlten Plan) → übersprungen,
  nichts in `OPTIONAL`; der Abschlussbericht nennt `/coding-kit:go-public`.
- Sonst — ein Fehler von `gh`, oder das Zurücklesen ergibt nicht `active` — die Ausgabe
  zeigen, als übersprungen melden, nichts in `OPTIONAL`; der nächste
  `/coding-kit:update-conventions` fragt wieder. Das Anlegen läuft weiter.

Abgewählt → nichts einrichten; die Ablehnung kommt in 4b, Schritt 3, in die Registry.

**Host `git`** — lokal anlegen, ohne Remote und ohne `gh`:

```bash
mkdir "$CODING_KIT_PROJECTS_DIR/<name>" && git -C "$CODING_KIT_PROJECTS_DIR/<name>" init -b main
```

Einen Remote — etwa ein Bare-Repo auf einem NAS — setzt der Nutzer später selbst
(`git remote add origin <url>`); ein Umzug auf einen Host geht mit
`/coding-kit:update-conventions host`.

**Host `azure`** — der Web-Weg aus `MANIFEST.md` § Hosts: Das Kit ruft kein `az` auf,
legt auf Azure nichts an und fragt nie nach einem Token.

1. **Repo im Web anlegen lassen** — die Schritte zeigen: in Azure DevOps das
   Azure-Projekt öffnen → Repos → oben in der Repo-Auswahl „New repository" → Typ Git,
   Name `<name>`, **„Add a README" aus, kein `.gitignore`** (das Repo muss leer sein) →
   Create. Ein neues Azure-Projekt bringt schon ein leeres Repo mit seinem Namen mit;
   das taugt ebenso. Repos anlegen dürfen standardmäßig nur Projekt-Admins — fehlt die
   Schaltfläche, legt ein Admin das Repo an.
2. **Clone-Adresse erfragen** — im Repo „Clone": SSH (Schlüssel unter User settings →
   SSH public keys; Azure nimmt nur RSA-Schlüssel an) oder HTTPS (Anmeldung über den Git
   Credential Manager). Eine Antwort mit Leerzeichen oder einfachem Anführungszeichen ist
   keine Adresse — erneut fragen.
3. **Prüfen:** `sh <skript> remote-check '<adresse>'` (`<skript>` wie in 4b, die
   Adresse in einfachen Anführungszeichen). Verbunden wird nur, wenn die Zeile `remote`
   `azure` nennt und die Zeile `reach` `empty` lautet. Sonst `origin` nicht setzen, den
   Grund nennen und fragen: **andere Adresse** (zurück zu 2), **als `git` weiter** (wie
   oben bei Host `git`, `HOST=git`) oder **abbrechen**:
   - `credentials` — die Adresse trägt ein Passwort oder einen Token: um eine Adresse
     ohne Zugangsdaten bitten und die Adresse nie wiederholen. War es ein echter Token,
     steht er im Gesprächsverlauf — raten, ihn in Azure zu widerrufen.
   - `remote` nennt nicht `azure` (etwa `other` für Azure DevOps Server): unterstützt
     ist nur Azure DevOps Services; ein anderer Server läuft als `git`.
   - `refs` — das Repo ist nicht leer (etwa mit README angelegt): nie verbinden, nie
     force-pushen; das Repo im Web löschen und leer neu anlegen oder eine andere Adresse.
   - `not-found` — das Repo gibt es nicht oder es fehlen Rechte (Azure unterscheidet das
     nicht): Adresse auf Tippfehler prüfen, Rechte im Azure-Projekt.
   - `denied` — Anmeldung abgelehnt: per SSH ist der Schlüssel nicht im Profil oder kein
     RSA-Schlüssel; per HTTPS trägt die Anmeldung des Git Credential Managers nicht.
   - `host-key` — ssh kennt den Server noch nicht: einmal `ssh -T git@ssh.dev.azure.com`
     im Terminal ausführen und den Fingerabdruck mit dem in Azure (User settings → SSH
     public keys) vergleichen. Der Befehl endet auch nach erfolgreicher Anmeldung mit
     einem Fehler und „Shell access is not supported" — das ist richtig so. Dann erneut
     prüfen.
   - `timeout` — keine Antwort: kurz warten und erneut prüfen (viele Verbindungen kurz
     hintereinander bremst Azure).
   - `failed` — sonst: die Adresse prüfen.
4. **Lokal anlegen und verbinden:**

   ```bash
   mkdir "$CODING_KIT_PROJECTS_DIR/<name>" && git -C "$CODING_KIT_PROJECTS_DIR/<name>" init -b main
   git -C "$CODING_KIT_PROJECTS_DIR/<name>" remote add origin '<adresse>'
   ```

Danach die lokale Autor-Config (nie hardcoden): der Name auf GitHub über
`git config --local user.name "$(gh api user --jq '.name // .login')"`, auf `azure` und
bei `git` aus `git config --global user.name`, sonst fragen; die Commit-Adresse ermitteln und setzen wie
`/coding-kit:step-done` § 5a — über `template-sync.sh commit-email` die Adresse des
Projekt-Hosts, immer `--local`.

Schlägt `create` fehl (Name belegt) oder gibt es den Ordner schon (`mkdir` scheitert):
zurück zu Schritt 2.3 — nichts Vorhandenes überschreiben.

### 4b. Instanziieren (der Renderer schreibt — MANIFEST ist die Quelle)

Instanziiert wird mit `${CLAUDE_PLUGIN_ROOT}/scripts/template-sync.sh` (in Shell-Befehlen
der aufgelöste Pfad, Aufruf über `sh`; der Skriptkopf beschreibt die Befehle) — nie
Template-Dateien selbst abschreiben. Render-Ergebnisse gehören in ein frisches
Temp-Verzeichnis (`mktemp -d`, im Folgenden `<tmp>`).

1. **Antworten schreiben:** `.claude/template-answers` nach MANIFEST § Answers mit den
   Werten aus Schritt 2 — `PROJECT_NAME`, `PROJECT_DESCRIPTION`, `OWNER` (nur auf
   `github`), `YEAR`, `GROUP_ID` (nur mit Graphiti), die fünf `LANG_*`, `LICENSE_SPDX`,
   `MODULE`, `VISIBILITY`, `HOST`, `DEPENDENCY_UPDATES` (die Stufe aus Schritt 2.2),
   `OPTIONAL` (`graphiti`, wenn gewählt;
   `repo-protection`, wenn 4a den Schutz aktiv eingerichtet hat) und
   `FRAGMENTS` (schon bekannte Eigenschafts-Fragmente; die Lizenz- und Host-Blöcke
   leitet der Renderer selbst ab).
2. **Rendern:** `sh <skript> render --seeds <template> <projekt>/.claude/template-answers
   <tmp>/neu` und den Inhalt von `<tmp>/neu` ins Projekt kopieren. Der Renderer setzt
   Platzhalter, `template:optional`-Blöcke, public-only-Dateien, Modul-Teile,
   `files/**` (mit Pfad-Platzhaltern) und den Fragment-Slot (Modul-Fragment, deklarierte
   Katalog-Fragmente samt Sprachfragment, `FRAGMENTS`); `section:NAME`-Markerpaare
   bleiben, wie sie sind. Auch die Lizenz folgt `LICENSE_SPDX`: `LICENSE` bei einer
   Lizenz, `LICENSE-MIT` und `LICENSE-APACHE` bei `MIT OR Apache-2.0`, keine Lizenzdatei
   bei „TBD", dazu der passende Text in README und `CONTRIBUTING.md`; bei „TBD" fehlen
   `license` und `license-files` in den Paket-Dateien.
3. **Was der Renderer offen lässt, jetzt konkretisieren:**
   - **`<!-- template:adapt: … -->`**-Stellen aus der Short-Info konkretisieren (Zweck/
     Scope in CLAUDE.md, README-Intro, Status-Zeile) und den Marker entfernen. Die
     Ziel-Abschnitte im Überblick der CLAUDE.md (Goals, Non-goals, Constraints) füllt
     `/define-requirements` in 4e; bei „später" (Schritt 2.9) bleiben ihre Marker
     stehen. Für jede
     **managed** Datei mit konkretisierter Stelle (z. B. `SECURITY.md`) eine Zeile mit
     Art `adapt` in die Files-Tabelle der `.claude/convention-overrides.md`.
   - **Lizenztext einer anderen einzelnen Lizenz:** Die gerenderte `LICENSE` trägt den
     Apache-Text. Nur bei einer anderen einzelnen Lizenz als Apache-2.0 ihn ersetzen —
     bei `MIT` durch `${CLAUDE_PLUGIN_ROOT}/template/core/LICENSE-MIT` mit dem
     Projektnamen statt `{{PROJECT_NAME}}` in der Urheberzeile, sonst durch den aktuellen
     kanonischen Text von der offiziellen Quelle, nie aus dem Gedächtnis. Hat dieser
     Text selbst eine Urheberzeile mit Platzhaltern (etwa bei BSD oder ISC), dort wie bei
     MIT `The <Projektname> contributors` einsetzen, ohne Jahr und ohne Personennamen.
     Bei Apache-2.0, `MIT OR Apache-2.0` und „TBD" bleibt alles, wie der Renderer es
     angelegt hat.
   - **Repo-Schutz abgewählt** (Schritt 3): eine Zeile `setting:repo-protection` mit dem
     Grund des Nutzers in die Rules-Tabelle der `.claude/convention-overrides.md` — so
     fragt `/coding-kit:update-conventions` nicht danach.
   - **Begleithandlungen:** Verlangt ein Fragment eine Handlung beim Einbau
     (`/choose-stack` § Begleithandlungen), gehört sie in denselben Schritt — hier ist
     sie am billigsten, weil sie greift, bevor der Stack das erste Mal läuft.
4. **Snapshot:** `sh <skript> render <template> <projekt>/.claude/template-answers
   <tmp>/render` (nur managed Ziele), dann `sh <skript> snapshot <projekt> <tmp>/render
   <alle Ziele dieser Liste>`. Der Snapshot ist die reine Fassung — die Konkretisierungen
   aus Schritt 3 sind ab jetzt Projektabweichungen mit Registry-Zeile. **Seed-Basen:**
   `sh <skript> snapshot --seeds <projekt> <tmp>/neu <seed-Ziele>` für jede seed-Datei
   aus MANIFEST § Seed sections, die der Render aus Schritt 2 geschrieben hat (Zeilen mit
   `seed`). An ihr erkennt `/coding-kit:update-conventions` später neue Zonen des
   Templates.
5. **Prüfen:** `sh <skript> status <projekt>` — nur die Dateien aus Schritt 3 dürfen
   `deviates` zeigen, und zwar mit Art `adapt`. **Nur Manifest-Ziele:** mit `git status`
   gegenprüfen, dass außer den gerenderten Dateien (Lizenzdateien eingeschlossen), den
   Antworten und dem Snapshot nichts im Projekt liegt — nie Template-Interna wie
   `MANIFEST.md`, `modules/` oder `MODULE.md`.
6. **Stempeln:** die Version aus Schritt 1 nach `.claude/template-version`.

Bejaht das Requirements-Interview (4e) weitere Eigenschafts-Fragmente, kommen sie nach der
Mechanik von `/choose-stack` in den Slot und nach `FRAGMENTS`. Einen CI- oder
Workflow-Teil (dort beschrieben) holt dieser Skill auf `github` gleich nach; sonst käme er
erst mit dem nächsten Abgleich, und die Regeln versprächen einen Workflow, den es nicht
gibt: mit den ergänzten Antworten nach `<tmp>/render2` rendern, daraus die Dateien unter
`.github/workflows/`, die neu sind oder sich unterscheiden, ins Projekt kopieren und für
genau diese Ziele `sh <skript> snapshot <projekt> <tmp>/render2 <Ziele>` ausführen. Danach
`just check` und die Prüfung aus `/choose-stack` § Lock-Datei erzeugen und prüfen.

### 4c. Repo-Settings (bestätigt)

Nur auf einem Host mit Repo-Settings und Topics (`MANIFEST.md` § Hosts); bei `azure` und
`git` als übersprungen ausweisen. Auf `github` via `gh repo edit` / `gh api`: Beschreibung =
Short-Info; **Topics** lowercase-kebab: Stack-Topic (z. B. `python`) + 2–4 Domain-Topics
aus der Short-Info + Marker-Topic `coding-kit` (Discovery für `/update-conventions`);
Issues an, Wiki/Projects aus, Squash-Merge + delete-branch-on-merge;
Push-Protection/Secret-Scanning via `gh api` mit Feature-Detection (bei privaten Repos
planabhängig — Fehler nicht fatal, gitleaks bleibt lokaler Backstop).

**Abhängigkeits-Updates** (nur auf `github`, nicht bei `none`; mit dem Plan bestätigt):
`sh <updates> apply <projekt>` — `<updates>` ist
`${CLAUDE_PLUGIN_ROOT}/scripts/dependency-updates.sh`, in Shell-Befehlen der aufgelöste
Pfad; sein Kopf beschreibt Zeilen und Exit-Codes. Es setzt die Dependabot-Schalter auf
den Stand der Stufe und liest sie zurück.

- Exit 0 → eingerichtet; die Zeilen `enabled …` und `disabled …` nennen, was sich
  geändert hat.
- Exit 1 → die Meldung zeigen und als übersprungen ausweisen (etwa ohne Admin-Rechte oder
  wenn GitHub eine Änderung verweigert); der nächste `/coding-kit:update-conventions`
  prüft wieder. Das Anlegen läuft weiter.

### 4d. Verifikation (Write-then-Verify)

```bash
mise trust && mise lock --bump && mise install && just setup && just check
```

Muss grün sein — rote Ergebnisse erst fixen. Die `mise.lock` erzeugt `mise lock` (nicht
`mise install` — das schreibt keine Plattform-Einträge, und die CI scheitert dann im
`--locked`-Modus); danach die Prüfung aus `/choose-stack` § Lock-Datei erzeugen und
prüfen. `--bump` legt je Tool die neueste Version seiner Hauptversion fest; ohne das
Flag nähme `mise lock` eine schon auf dem Rechner installierte, ältere Version. Darum
kommt `mise lock` hier vor `mise install`, das dann genau die festgelegten Versionen
installiert. Die Lock-Datei wird mitcommittet.

### 4e. Anforderungen

Je Schritt 2.9: jetzt `/define-requirements` mit der Short-Info aufrufen (füllt Ziele,
Nicht-Ziele und Rahmenbedingungen im Überblick der CLAUDE.md, legt je Kern-Feature eine
Datei in `features/` an, schlägt die Reihenfolge vor und erzeugt die Tabelle) — oder die
Platzhalter belassen.

### 4f. Abschlussprüfung + Erst-Commit (nur nach OK)

- **Blocklist anbieten:** fragen, ob `private/blocklist.txt` angelegt werden soll. Dort
  trägt der Nutzer Namen ein, die der Privacy-Lint sonst nicht erkennt: Firmen, Kunden,
  Personen, interne Projektnamen und die privaten Teile von Git-Adressen. Nach OK
  `sh <skript> blocklist <projekt>` (`<skript>` wie in 4b); die Datei enthält dann nur
  erklärende Kommentare. Je Ausgabe:
  - `created` → sagen, dass der Nutzer die Namen jetzt selbst im Editor einträgt (die
    Kommentare erklären, was hineingehört und was nicht) und Bescheid gibt; erst dann
    weiter. Nie nach den Namen fragen, die Datei nie lesen oder zeigen — so landen sie
    nicht im Gesprächsverlauf.
  - `exists` → nichts tun; eine vorhandene Datei bleibt, wie sie ist.
  - `not-ignored` → nichts angelegt: Git ignoriert `private/blocklist.txt` nicht. Den
    Grund nennen — ohne die Regel ginge die Datei mit dem nächsten Commit ins Repo — und
    auf den Abgleich der `.gitignore` mit dem Render aus 4b verweisen: Die Vorlage
    enthält `private/*` und `!private/README.md`. Ist die Regel zurück, das Anlegen
    erneut anbieten.

  Lehnt der Nutzer ab, nennt der Abschlussbericht die Blocklist bei dem, was
  aufgeschoben wurde.
- **Personendaten-grep** über die Dateien, die der Erst-Commit aufnimmt
  (`git ls-files --cached --others --exclude-standard`), nie über `private/` — so liest
  er auch die Blocklist nicht: private E-Mail-Adressen, absolute lokale Pfade, private
  IPs/Hostnames, Klarnamen (Muster wie `/step-done` § 3). Quell-Dokumente mit
  Privatbezug (z. B. die STARTPROMPT-Datei) nach `private/` des Projekts verschieben.
- Erst-Commit **erst nach explizitem OK**, mit `.claude/template-answers` und
  `.claude/template-base/` — sonst stimmt die Basis späterer Updates nie. Vorschlag:
  `feat: bootstrap from coding-kit <TEMPLATE_VERSION> (<modul> module)`,
  Body mit den Kernentscheidungen (Lizenz, Sichtbarkeit, Modul), Abschluss
  `Co-Authored-By: Claude <noreply@anthropic.com>`. Danach Push (bestätigt,
  `git push -u origin main`); ohne Remote (Host `git`) entfällt er.
- **Renovate prüfen** (nur bei `all` auf `github`, nach dem Push): Der Push stößt den
  ersten Lauf der Renovate-App an; eine Zeit sagt Mend nicht zu. Dem Nutzer sagen, dass
  das bis zu fünf Minuten dauern kann, dann `sh <updates> check <projekt>` (`<updates>`
  wie in 4c) bis zu zehnmal, mit 30 Sekunden Pause zwischen zwei Läufen, solange die
  Zeile `result` `renovate=inactive` nennt — als eine Schleife in einem Befehl mit einem
  Zeitlimit von acht Minuten (die Pausen und die zehn Prüfungen). Der letzte Lauf
  entscheidet, in dieser Reihenfolge:
  - **Exit-Code nicht 0** → die Meldung zeigen; die Prüfung ist gescheitert, nicht
    Renovate. Der Abschlussbericht nennt sie als offen, der nächste
    `/coding-kit:update-conventions` prüft wieder.
  - **`result skipped gh-login`** → `gh` ist nicht mehr angemeldet: auf `gh auth login`
    hinweisen; die Prüfung bleibt offen.
  - **Renovate läuft** (`result` nennt `renovate=inactive` nicht mehr) → der
    Abschlussbericht nennt es, Dashboard oder Update-PRs aus der Zeile `renovate`. Nennt
    `result` noch `security-updates=…`, hatte GitHub die Sicherheitsupdates angelegt:
    `apply` wie in 4c noch einmal ausführen (mit dem Plan bestätigt), damit nur Renovate
    Updates vorschlägt.
  - **Renovate läuft noch nicht** → die zwei möglichen Gründe nennen: Die App ist für
    dieses Repo nicht freigegeben, oder ihr erster Lauf steht noch aus. Dazu den Weg zu
    den App-Einstellungen — für ein Konto Settings → Applications → Installed GitHub
    Apps (`https://github.com/settings/installations`), bei einer Organisation deren
    Settings → GitHub Apps, dann bei Renovate „Configure" — und was die Wahl dort
    bewirkt: „All repositories" erfasst jedes neue Repo von selbst, „Only select
    repositories" nur die ausgewählten, dort muss das Repo dazu. Dann anbieten:
    **erneut prüfen** (noch einmal bis zu zehnmal) oder **später** (der nächste
    `/coding-kit:update-conventions` prüft); bei „später" nennt der Abschlussbericht
    die offene Prüfung.

  Das Projekt gilt in jedem Fall als angelegt.

### 4g. Graphiti-Gründungsepisode (nur mit Graphiti-Block)

`add_memory` mit `group_id` aus Schritt 2.8, nach der Graphiti-Regel der globalen
Kit-Regeln (Abschnitt Graphiti Memory): eine kurze Episode aus der Short-Info — Zweck,
Zielnutzer, gewähltes Modul. Ohne Graphiti-Block nichts schreiben. Ist der Graph nicht
erreichbar (kein MCP, oder `add_memory` scheitert), im Abschlussbericht in einem Satz
melden, mit dem Text der Episode zum Nachtragen.

## Abschlussbericht

Kurz zusammenfassen: Repo-URL (bei `git` der Ordner), Host, Modul, Lizenz,
Template-Version, Verifikationsstatus, die übersprungenen Host-Schritte (bei `git`: Repo
anlegen, Settings, Topics, Push; bei `azure`: Repo anlegen — im Web —, Beschreibung und
Topics, Repo-Einstellungen, Sichtbarkeit — immer privat), auf `github` der Repo-Schutz
(eingerichtet, abgewählt oder übersprungen mit Grund — bei einem privaten Repo ohne
bezahlten Plan mit dem Hinweis, dass er mit `/coding-kit:go-public` kommt), die Stufe der
Abhängigkeits-Updates mit ihrem Ergebnis (auf `github` die gesetzten Schalter oder warum
sie übersprungen sind, bei `all` ob Renovate läuft oder dass die Prüfung offen ist), was
aufgeschoben wurde (TBD-Lizenz? Anforderungen später? Blocklist?) — und der Hinweis, dass
es jetzt mit `/add-feature` → `/prep-step` → `/step-done` weitergeht.

Auf `azure` zusätzlich, was nur im Web oder in der Organisation geht:

- **Pipeline registrieren** (nach dem ersten Push, sie liest die Datei aus dem Repo):
  Pipelines → New pipeline → Azure Repos Git → das Repo. Meist erkennt Azure die
  `azure-pipelines.yml` selbst und zeigt sie zur Prüfung → Run; fragt es nach der
  Datei: Existing Azure Pipelines YAML file → Branch `main`, Pfad
  `/azure-pipelines.yml` → Continue → Run. Beim ersten Lauf kann Azure eine Freigabe
  verlangen (der Lauf wartet mit „needs permission", im Lauf „Permit" wählen). Fehlen
  die Rechte für das Registrieren, macht es ein Projekt-Admin; das Projekt bleibt
  verbunden.
- **Agent:** `azure-pipelines.yml` läuft im Pool `Default`, also auf einem eigenen Agenten
  der Organisation (Organization settings → Agent pools). Ohne Agenten — oder ohne
  gekaufte Laufzeit, wenn die Zeile `pool` auf Microsoft-gehostete Agenten zeigt — bricht
  der Lauf ab; das Kit kann das nicht prüfen.
- **Renovate** (nur bei `all`): `renovate.json` wirkt nur, wenn die Organisation Renovate
  über ihre Repos laufen lässt. Ob es läuft, sieht man im Web: unter Boards ein Work Item
  „Dependency Dashboard" und unter Repos Pull Requests bzw. Branches `renovate/`; mit
  Freigabe im Dashboard entstehen Branches erst nach der Freigabe. Das Preset liegt auf GitHub; ein zentraler Lauf über viele Repos braucht
  dafür einen GitHub-Token, sonst greift das Abruflimit von GitHub. Damit Renovate die
  Tools in `mise.lock` wöchentlich anhebt, muss der Betreiber `mise` freischalten
  (`"allowedUnsafeExecutions": ["mise"]` in der globalen Konfiguration) und ein
  Renovate-Image mit mise nutzen (`docs/renovate-preset.md` im Kit-Repo).
