# coding-kit

Mein persönliches Claude-Code-Kit — das Scaffolding-System, mit dem neue Projekte entstehen
und Bestandsprojekte aktuell bleiben: ein **Plugin** mit Workflow-Skills, dem
**Projekt-Template** (Core, Stack-Module, Standards-Fragmente) und den **globalen
Kit-Regeln** für jede Claude-Session, ein **Marketplace** zum Installieren, ein
**Renovate-Preset** für alle Projekte und ein **Installer** für neue Rechner. Das Template lag bis 0.16.0 im eigenen Repo project-template; seit 1.0.0 kommt
es mit dem Plugin, Skills und Template teilen eine Version.

> Kit-Sprache ist Deutsch (das Kit ist primär für den Eigenbedarf). Englisch ist nur, was
> in Projekte gelangt oder dort wirkt: der Template-Inhalt, Governance-Doku,
> Commit-Messages, Hook-Ausgaben.

**Das Kit baut auf GitHub auf.** Marketplace und Plugin samt Template kommen von
github.com, und ein Teil der Skills spricht über `gh` mit der API — Repo-Anlage,
Repo-Settings, projektübergreifende Discovery, Sichtbarkeitswechsel. Wer GitHub nicht hat
oder nicht nutzen will, verliert genau diese Teile; der Arbeitszyklus (Planen, Bauen,
Abschließen) läuft rein lokal über git und just weiter. Was das im Einzelnen heißt: [Ohne
GitHub](#ohne-github-nur-git) und die Spalte **GitHub** in der
[Skill-Tabelle](#tägliche-nutzung). Mit welchen Git-Diensten das Kit arbeitet, zeigt die
Übersicht [Unterstützte Git-Dienste](#unterstützte-git-dienste).

**Das Kit baut auf Claude Code mit Claude-Modellen von Anthropic auf.** Die Skills sind
für Claude Code geschrieben, und einzelne Agenten legen ihr Modell über Kurznamen fest —
etwa der Reviewer von `step-done` (`opus`) und deviation-analyst (`sonnet`). Claude Code
löst diese Namen beim jeweiligen Anbieter auf — der Anthropic-API oder einem
Cloud-Anbieter mit Claude-Modellen; mit anderen Modellen, etwa über ein Gateway, ist das
Kit nicht geprüft.

## Einrichtung

Zwei **alternative** Wege zum selben Ergebnis — der Installer führt automatisiert genau
die Schritte aus, die unten manuell stehen. Eins von beiden genügt. Voraussetzung für
beide: `claude` ist installiert; mit GitHub zusätzlich `gh` (angemeldet). Ohne
GitHub-Konto oder -Login gilt, was unter [Ohne GitHub](#ohne-github-nur-git) steht — der
Installer kann auch das.

### Automatisiert (empfohlen)

Repo klonen und den Installer ausführen — er prüft die Voraussetzungen, richtet
Marketplace + Plugin ein, legt die Personal-Config an (via `gh api` vorbefüllt bzw. ohne
GitHub abgefragt), meldet den Stand der [globalen Kit-Regeln](#globale-kit-regeln) und
prüft die Toolchain (auf Wunsch mise über brew oder pacman, unter Windows über winget
oder scoop, den Rest über mise). Die
Kit-Regeln schreibt er nicht; die richtest du danach in einer Claude-Session mit
`/coding-kit:update-conventions global` ein:

```bash
git clone https://github.com/xnyzer/coding-kit.git && cd coding-kit && ./install.sh
```

> **Mit oder ohne GitHub.** Ist `gh` angemeldet, befüllt der Installer die
> Personal-Config über `gh api user` und fragt den Git-Host neuer Projekte (vorgeschlagen:
> `github`; bei einem anderen Host auch dessen Commit-Adresse), die Stufe ihrer
> Abhängigkeits-Updates (vorgeschlagen: `all`) und das Projekte-Verzeichnis. Ist `gh` nicht angemeldet, bietet er `gh auth login` an; fehlt
> `gh`, sagt er, wie man es bekommt. Danach fragt er, ob er **ohne GitHub** weitermachen
> soll (Standard: Nein — dann bricht er ab, bevor er etwas einrichtet). Ohne GitHub ruft
> er `gh` nicht mehr auf und fragt Autorname, Host (`git` oder `azure`), Commit-Adresse,
> Stufe der Abhängigkeits-Updates und Projekte-Verzeichnis ab; Name und Adresse schlägt er aus `git config --global` vor
> (`-` statt einer Adresse heißt: beim Commit fragen). Als Projekte-Verzeichnis schlägt er
> `~/Coding-Projects` vor; liegt die Antwort im Ordner eines Sync-Dienstes (OneDrive,
> Dropbox, auf dem Mac auch iCloud und andere Cloud-Dienste), warnt er und fragt nach,
> denn der Sync kann Git-Repos dort mit Konflikten und Sperren beschädigen.
> Gibt es die Personal-Config schon, fasst er sie nicht an, meldet `gh` nur und weist
> darauf hin, wenn ihr Projekte-Verzeichnis in einem Sync-Ordner liegt. Und ihn
> in einer **Shell** starten, nicht per Doppelklick: bei einem Abbruch schließt sich das
> per Dateizuordnung geöffnete Fenster mitsamt der Fehlermeldung. Ausnahme Windows: per
> Doppelklick in der Git Bash gestartet, wartet er am Ende — fertig oder abgebrochen —
> auf Enter, das Fenster bleibt also offen.

Der Installer ist **idempotent**: jeder Schritt prüft erst den Zustand, mehrfaches
Ausführen ist gefahrlos und überspringt, was schon da ist — auch geeignet, um nach den
zwei `/plugin`-Befehlen nur den Rest nachzuziehen. Der Klon wird bloß für den Installer
gebraucht; das Plugin samt Kit-Regeln kommt über den Marketplace von GitHub. Für die reine Nutzung brauchst du das Repo also nicht lokal.

### Manuell

**1. Marketplace + Plugin** (in einer Claude-Code-Session):

```
/plugin marketplace add xnyzer/coding-kit
/plugin install coding-kit@xnyzer
```

**2. Personal-Config `~/.claude/coding-kit.env`** — praktisch erforderlich:
`CODING_KIT_PROJECTS_DIR` hat keinen Fallback und wird direkt in Shell-Kommandos
eingesetzt. Fehlt er, scheitert das nicht laut, sondern falsch — neue Projekte landen im
Verzeichnis, in dem die Session gerade steht, und die lokale Projekt-Discovery von
`/update-conventions` findet nichts. Die Identitäts-Schlüssel sind dagegen nur
Offline-Fallback (primär löst alles zur Laufzeit über `gh api user` auf):

```bash
mkdir -p ~/.claude
cat > ~/.claude/coding-kit.env <<EOF
CODING_KIT_GITHUB_LOGIN="$(gh api user --jq .login)"
CODING_KIT_GIT_AUTHOR_NAME="$(gh api user --jq '.name // .login')"
CODING_KIT_EMAIL_GITHUB="$(gh api user --jq .id)+$(gh api user --jq .login)@users.noreply.github.com"
CODING_KIT_PROJECTS_DIR="$HOME/Coding-Projects"
EOF
chmod 600 ~/.claude/coding-kit.env
```

Projekte-Verzeichnis vorher prüfen und ggf. anpassen — nicht in einen Ordner, den
OneDrive, iCloud oder Dropbox synchronisiert (unter Windows liegt der Dokumente-Ordner oft
in OneDrive, auf dem Mac mit „Schreibtisch & Dokumente“ in iCloud). Schlüssel-Referenz:
[Personal-Config](#personal-config).

**3. Globale Kit-Regeln** — optional: Das Kit funktioniert ohne. Sie setzen die
House-Defaults für jede Session (Antwortsprache, Erklär-Niveau, „nie automatisch
committen", Commit-Adresse je Host, Graphiti-Konventionen) — ohne sie fehlen diese
Leitplanken außerhalb der Skills. Einrichten in einer Claude-Session:

```
/coding-kit:update-conventions global
```

Das fragt Antwortsprache und Erklär-Niveau ab und zeigt die Regeln, bevor es sie
schreibt. Was dabei mit deinen Einstellungen geschieht:
[Globale Kit-Regeln](#globale-kit-regeln).

**4. Toolchain** — `mise`, `just`, `lefthook`, `gitleaks`: die Skills rufen die
just-Standardrezepte, die Projekt-Hooks nutzen lefthook + gitleaks. Nur mise kommt über
den Paketmanager — `brew install mise` (macOS, Linux mit brew), `sudo pacman -S mise`
(Arch) bzw. `winget install jdx.mise` oder `scoop install mise` (Windows) —, die übrigen
drei global über mise:

```bash
mise use -g just lefthook gitleaks
```

Ohne brew und pacman (etwa Linux mit apt oder dnf): mise über den offiziellen Befehl
`curl https://mise.run | sh` oder einen der Wege auf
[mise.jdx.dev](https://mise.jdx.dev/installing-mise.html) (für apt und dnf braucht es
dort ein zusätzliches Paket-Repo); der Installer nennt den Befehl nur und führt ihn nicht
selbst aus. Werkzeuge, die schon per brew da sind, bleiben, wie sie sind.

Danach **mise aktivieren**, damit die Versionen aus der `mise.toml` eines Projekts in
jeder Shell vorn stehen — Terminal, VS Code und Claude Code übernehmen ihren `PATH` von
der interaktiven Shell. Die Zeile `eval "$(mise activate zsh --shims)"` gehört ans
**Ende** der `~/.zshrc`, nach nvm und anderen Tool-Managern (bash: ans Ende der
`~/.bashrc`, die auf macOS von der `~/.bash_profile` geladen werden muss). Danach Terminal
und VS Code neu starten (eine neue Claude-Session allein behält den alten `PATH`); dann
meldet `mise doctor` `shims_on_path: yes`. Der Installer (Schritt 6) und
`/coding-kit:update-conventions global` prüfen das und bieten die Zeile an. Außerhalb
eines Projekts führt ein Shim nur aus, was im System oder global in mise installiert
ist; deshalb kommen `just`, `lefthook` und `gitleaks` mit `mise use -g`.

Unter **Windows** übernehmen Terminal, VS Code und Claude Code den `PATH` aus der
Windows-Umgebung, nicht aus einer Shell — dort gehört der Shim-Ordner von mise
(`%LOCALAPPDATA%\mise\shims`) **vorn in den Benutzer-PATH**, keine Zeile in eine
Startdatei. Installer und `/coding-kit:update-conventions global` bieten das an und tragen
ihn nach Zustimmung ein; die übrigen Einträge bleiben, wie sie sind. Danach Terminal und
VS Code ganz schließen und neu starten. Der System-PATH steht unter Windows immer vor dem
Benutzer-PATH: Ein Werkzeug, das dort systemweit installiert ist, überdeckt den Shim —
das melden beide nur, ändern lässt es sich nur mit Admin-Rechten.

Frisch installierte Skills sind ggf. erst nach einem Session-Neustart sichtbar.

> **Windows:** Beide Wege brauchen eine Bash (Git for Windows) — `install.sh` und die
> Snippets sind Bash, und die Hooks des Plugins rufen `bash` auf. Claude Code startet
> Hooks unter Windows selbst über die Git Bash; findet es keine, laufen sie in
> PowerShell und scheitern dort (`bash` ist unbekannt, oder das `bash.exe` von WSL
> startet und kann den Windows-Pfad nicht auflösen). Abhilfe: Git for Windows
> installieren oder, wenn es an einem anderen Ort liegt, den Pfad zu seiner `bash.exe`
> als `CLAUDE_CODE_GIT_BASH_PATH` im `env` der `~/.claude/settings.json` eintragen.
> `install.sh` und die Snippets in derselben Umgebung ausführen, in der `claude` läuft:
> in Git Bash ist `$HOME` das Windows-Benutzerverzeichnis, ein Lauf unter WSL schreibt
> dagegen ins WSL-Home und bleibt für eine native Windows-Installation unsichtbar. mise
> bietet der Installer dort über `winget install jdx.mise` an, ohne winget über
> `scoop install mise`; winget setzt den PATH erst für neue Shells, deshalb sucht der
> Installer mise danach im Paketordner von winget und macht im selben Lauf weiter. Den
> Projekte-Ordner schreibt er dort in der Form `C:/Users/…` in die Personal-Config — die
> gilt in Git Bash, PowerShell und für Windows-Programme; liegt die Git Bash nicht unter
> `C:\Program Files\Git`, nennt er den Eintrag `CLAUDE_CODE_GIT_BASH_PATH` dafür.

### Unterstützte Git-Dienste

Jedes Projekt hat einen Git-Host. Er bestimmt, was das Kit bei Repo, CI und Renovate
übernimmt; der Arbeitszyklus mit git und just läuft mit jedem Dienst.

| Git-Dienst | Host | Was das Kit übernimmt | Für die Blocklist, wenn privat |
|---|---|---|---|
| GitHub (`github.com`) | `github` | Repo und Einstellungen, Dateien für CI, [Abhängigkeits-Updates](#abhängigkeits-updates) in allen vier Stufen | Organisationen, Konten, Repos |
| Azure DevOps Services (`dev.azure.com`, `ssh.dev.azure.com`, `*.visualstudio.com`) | `azure` | Dateien für CI, Renovate mit der [Stufe `all`](#abhängigkeits-updates); Repo und Pipeline legst du im Web an, siehe [Auf Azure DevOps](#auf-azure-devops) | Organisationen, Azure-Projekte, Repos |
| GitLab (`gitlab.com`) | `git` | nur Git | Gruppen, Untergruppen, Konten, Projekte |
| Codeberg (`codeberg.org`, Forgejo) | `git` | nur Git | Organisationen, Konten, Repos |
| Bitbucket (`bitbucket.org`) | `git` | nur Git | Workspaces, Repos |
| Andere Dienste und eigene Server, etwa GitHub Enterprise Server, Azure DevOps Server, GitLab, Forgejo, Gitea oder ein Bare-Repo auf einem NAS | `git` | nur Git | Servername, dazu Organisationen, Gruppen, Konten, Projekte und Repos |
| Ohne Remote, nur auf dem Rechner | `git` | nur Git | Namen von Firmen, Kunden und Personen |

**Nur Git** heißt: Das Kit legt kein Repo beim Dienst an und bringt keine Dateien für CI
und Renovate mit. Den Remote richtest du selbst ein, siehe [Ohne
GitHub](#ohne-github-nur-git). GitLab und Codeberg erkennt das Kit an der Adresse, eine
eigene Unterstützung ist geplant.

**Private Namen:** Git-Adressen enthalten oft den Namen einer Firma, eines Kunden oder
einer Person, und der Privacy-Lint erkennt Namen nicht von selbst. Die letzte Spalte
zeigt, welche Teile der Adresse du prüfen solltest; wie du sie einträgst, steht unter
[Private Namen sperren](#private-namen-sperren-blocklist).

### Ohne GitHub (nur Git)

Für Rechner ohne GitHub-Konto oder mit dem Verbot, Code dorthin zu pushen — etwa
Firmenrechner mit eigenem Git-Host. Voraussetzung ist nur, dass github.com **lesend**
erreichbar ist; ein Login braucht keiner dieser Schritte. Ist auch das Lesen gesperrt,
muss das Plugin (mit dem Template darin) über einen Firmen-Mirror oder Datenträger auf
den Rechner — einen eingebauten Pfad dafür hat das Kit nicht.

**Mit dem Installer:** Klon und `./install.sh` wie im [automatisierten
Weg](#automatisiert-empfohlen); die Frage „Ohne GitHub weitermachen?“ mit Ja
beantworten. Er erledigt dann die Schritte unten. Von Hand geht es so:

1. **Marketplace + Plugin** wie im manuellen Weg — die zwei `/plugin`-Befehle lesen nur.
2. **Personal-Config von Hand**, ohne `gh api`-Vorbefüllung. `CODING_KIT_GITHUB_LOGIN`
   entfällt; die Commit-Adresse für Projekte ohne Host steht unter
   `CODING_KIT_EMAIL_GIT`:

   ```bash
   mkdir -p ~/.claude
   cat > ~/.claude/coding-kit.env <<EOF
   CODING_KIT_GIT_AUTHOR_NAME="Vorname Nachname"
   CODING_KIT_DEFAULT_HOST="git"
   CODING_KIT_EMAIL_GIT="adresse@example.org"
   CODING_KIT_PROJECTS_DIR="$HOME/Coding-Projects"
   EOF
   chmod 600 ~/.claude/coding-kit.env
   ```

3. **Toolchain** wie im manuellen Weg (Schritt 4).

Das Template kommt mit dem Plugin; ein eigener Klon ist nicht nötig, und kein Skill fragt
dafür nach GitHub.

**Projekte anlegen:** `/new-project` fragt als Erstes nach dem Git-Host; vorgeschlagen
wird `CODING_KIT_DEFAULT_HOST` aus der Personal-Config — auf einem Rechner ohne GitHub
einmal `git` eintragen. Mit `git` legt es das Projekt per `git init` lokal an, ohne
Remote und ohne `gh`; Repo-Anlage, Repo-Settings, Topics und Push weist es als
übersprungen aus. Das Projekt bekommt dann weder `.github/` noch `renovate.json`, und
die Texte zu Commit-Adresse, Sicherheitsmeldung und Prüftor sprechen nicht von GitHub.
Einen Remote — etwa ein Bare-Repo auf einem NAS — setzt du später selbst (`git remote
add origin <url>`); den Umzug auf einen Host übernimmt `/coding-kit:update-conventions
host`.

Die projektübergreifende Discovery von `/update-conventions alle` findet lokale Projekte
über `.claude/template-version` unter `$CODING_KIT_PROJECTS_DIR`, das Marker-Topic braucht
sie dafür nicht.

**Commit-Identität:** Die [globalen Kit-Regeln](#globale-kit-regeln) verlangen die
Adresse des Projekt-Hosts aus der Personal-Config — für Projekte ohne Host
`CODING_KIT_EMAIL_GIT`, für GitHub-Projekte `CODING_KIT_EMAIL_GITHUB` (sonst die
Noreply-Adresse über `gh api user`). `/coding-kit:step-done` setzt sie **pro Repo**
(`git config --local`), damit eine Firmenadresse nicht in private Projekte wandert.

### Auf Azure DevOps

Für Projekte in einer Firma auf Azure DevOps Services (der Cloud-Dienst unter
`dev.azure.com`). Azure DevOps Server, im eigenen Rechenzentrum betrieben, läuft als
„nur Git". Das Kit ruft dabei kein `az` auf und fasst keinen Token an: Das Repo legst du
im Web an, der Skill verbindet das Projekt über die Clone-Adresse.

**Voraussetzungen:**

- Ein Azure-Projekt, in dem du Repos anlegen darfst — standardmäßig dürfen das nur
  Projekt-Admins; sonst legt ein Admin das leere Repo für dich an.
- Anmeldung für git: ein SSH-Schlüssel in deinem Profil (User settings → SSH public
  keys). **Azure nimmt nur RSA-Schlüssel an** — `ssh-keygen` erzeugt heute ED25519, also
  `ssh-keygen -t rsa -b 4096`. Oder HTTPS mit dem Git Credential Manager.
- Beim ersten Kontakt kennt ssh den Server noch nicht: einmal
  `ssh -T git@ssh.dev.azure.com` im Terminal ausführen und den Fingerabdruck bestätigen.
  Der Befehl endet auch bei erfolgreicher Anmeldung mit einem Fehler und „Shell access is
  not supported" — das ist richtig so.
- In der Personal-Config die Commit-Adresse für Azure-Projekte, meist die Firmenadresse
  (`CODING_KIT_EMAIL_AZURE`; fehlt sie, fragt `step-done`), und auf einem Firmenrechner
  `CODING_KIT_DEFAULT_HOST="azure"`. Organisation und Azure-Projekt stehen nur in der
  Adresse des Projekts, nie in der Personal-Config.

**Projekt anlegen:** `/new-project` mit Host `azure` zeigt die Schritte, um im Web ein
**leeres** Repo anzulegen (ohne README), fragt nach der Clone-Adresse und prüft sie mit
`template-sync.sh remote-check`: Zugangsdaten in der Adresse lehnt es ab, ohne den Server
zu fragen; verbunden wird nur ein erreichbares, leeres Repo. Azure-Projekte sind immer
privat — Azure DevOps legt keine öffentlichen Projekte mehr an. Das Projekt bekommt
`azure-pipelines.yml`, die PR-Vorlage unter `.azuredevops/` und — mit der Stufe `all` der
[Abhängigkeits-Updates](#abhängigkeits-updates) — `renovate.json`, aber kein `.github/`.

**Private Namen sperren:** Organisation und Azure-Projekt heißen oft wie eine Firma oder
ein Kunde. Das Template schreibt beide in keine Datei. Muss sie auch sonst keine Datei
im Projekt nennen, trag sie gleich nach dem Anlegen in die
[Blocklist](#private-namen-sperren-blocklist) ein.

**Danach im Web** (der Abschlussbericht nennt die Klicks):

- **Pipeline registrieren**, einmal nach dem ersten Push: Pipelines → New pipeline →
  Azure Repos Git → das Repo; meist erkennt Azure die `azure-pipelines.yml` selbst und
  zeigt sie zur Prüfung → Run (sonst: Existing Azure Pipelines YAML file →
  `/azure-pipelines.yml`). Sie läuft `just setup` und `just check` wie lokal, im Pool
  `Default` — also auf einem eigenen Agenten der Organisation. Für Microsoft-gehostete
  Agenten ändert man die Zeile `pool` in der Datei; die brauchen gekaufte Laufzeit.
- **Renovate** (Stufe `all`) läuft auf Azure nicht als App, sondern zentral in der
  Organisation über ihre Repos; `renovate.json` im Projekt wirkt erst dann. Ob es läuft,
  sieht man im Web: ein Work Item „Dependency Dashboard" unter Boards, Pull Requests und
  Branches `renovate/` unter Repos. Das Preset liegt auf GitHub —
  ein zentraler Lauf braucht für den Abruf einen GitHub-Token, sonst greift das
  Abruflimit von GitHub. Für das Anheben der Tools in `mise.lock` schaltet der Betreiber
  `mise` frei (`allowedUnsafeExecutions`) und nutzt ein Renovate-Image mit mise.

**Was entfällt:** Repo-Einstellungen, Beschreibung und Topics, Branch-Policies (jede
Policy auf `main` sperrt direkte Pushes), Work Items und der Wechsel auf öffentlich —
`go-public` verweist auf den Umzug nach GitHub. Bestandsprojekte mit Azure-Remote bekommen
beim nächsten `/coding-kit:update-conventions` den Host `azure` ohne Frage; der Umzug nach
Azure oder von dort weg geht mit `… host`.

## Tägliche Nutzung

Die Skills erscheinen namespaced als `/coding-kit:<skill>`:

Die Spalte **GitHub** sagt, was ohne GitHub bleibt — bei Host `azure` oder `git` oder ohne
angemeldetes `gh`: `–` = rein lokal über git und just, `teils` = der Skill läuft, einzelne Teilschritte
weist er als übersprungen aus (Details unter der Tabelle), `ja` = braucht einen Host, ohne
ist er gegenstandslos.

| Skill | GitHub | Zweck |
|-------|:------:|-------|
| `/coding-kit:new-project` | teils | **Der Orchestrator:** Short-Info → Abfragen (Git-Host/Abhängigkeits-Updates/Name/Lizenz/Stack/…, Sub-Skills aufrufbar) → Plan (auch mit den Voraussetzungen des Moduls, die mise nicht installiert) → leeres Repo anlegen (auf GitHub, im Web auf Azure DevOps oder nur lokal mit Git; auf GitHub gleich danach den Repo-Schutz — Rulesets und unveränderliche Releases, im Plan abwählbar, bei einem privaten Repo ohne bezahlten Plan erst mit `go-public`) und aus dem mitgelieferten Template befüllen (Renderer, Antworten-Datei und Basis-Snapshot im Erst-Commit), auf GitHub die Dependabot-Schalter der gewählten Stufe setzen, verifizieren, die Blocklist `private/blocklist.txt` anbieten, Erst-Commit nach OK; bei Stufe `all` auf GitHub nach dem Push bis zu fünf Minuten prüfen, ob Renovate anläuft (`dependency-updates.sh`). Trockenlauf: Argument `dry-run`. |
| `/coding-kit:add-feature` | – | Neue Aufgabe aufnehmen: erst das Problem, dann Beratung (stärkstes Gegenargument, Alternativen, eine von vier Empfehlungen — auch „nicht aufnehmen"), dann eine Datei `features/F-NNN-kurzname.md` mit Status `BACKLOG` und ein Vorschlag für die Reihenfolge; Umsetzungsideen nur als grobe Lösungsskizze. Startest du oder Claude selbst, angelegt wird nach deinem OK; danach bietet er einen eigenen Doku-Commit nur mit diesen Dateien an. |
| `/coding-kit:prep-step` | – | Feature vor der Umsetzung spezifizieren und planen: Größe S/M/L aus Aufwand, Unsicherheit und Reichweite; Spezifikation in der Tiefe je Größe (Abnahmekriterien, Randfälle, Nicht-Ziele, Tests, Einbettung; ab M Interview, bei L Example Mapping), darf abraten; neue Frameworks, Sprachen und Toolchains per Erkennungs-Skript gegen Fragment-Katalog und Stack-Module prüfen; Substeps planen, Ready prüfen, Status `PLANNED`; danach ein eigener Doku-Commit für Spezifikation und Plan, auf Rückfrage. |
| `/coding-kit:build-step` | – | Aufgabe plan-treu aus ihrer Feature-Datei umsetzen: Substep für Substep mit Verifikation und Selbst-Review (verständlich, einfach, sicher, lesbar, kein Workaround — gegen die `CODING-STANDARDS.md`, ohne sie gegen drei Abschnitte der Vorlage), Nicht-Ziele als Grenze, Abweichungen gesammelt für step-done. Vorhandene Fehler im berührten Code behebt er mit (bei großen Korrekturen erst nach Rückfrage); lässt der Plan keine saubere Lösung zu, hält er an, statt einen Workaround zu bauen. Jeder Substep endet mit einer step-done-Empfehlung (du prüfst und schließt selbst ab). |
| `/coding-kit:step-done` | – | Abschluss-Checkliste: Review nach denselben fünf Prüffragen wie build-step (gegen die `CODING-STANDARDS.md`, ohne sie gegen drei Abschnitte der Vorlage), vorhandene Fehler im berührten Code gleich mitbehoben, `just check`, unabhängiges Review durch einen nur lesenden Reviewer-Agenten mit frischem Kontext, fest auf Opus mit Effort `xhigh` (gegen Spezifikation und Maßstab; Befunde am Code nachgeprüft — auch an gleichartigen Stellen —, behoben oder mit Grund verworfen, die Liste steht in der Vorschau), Erkennungs-Backstop (in diesem Schritt neue Frameworks ohne Fragment, Sprachen ohne Modul, Tools ohne Vorlage), Backstop für geänderte managed Dateien ohne Registry-Zeile, Secrets-Scan, Privacy-Scan der lebenden Doku, Verbuchung in der Feature-Datei (Verlauf-Eintrag, Abnahmekriterien mit Beleg, Status `IN-PROGRESS` bzw. `DONE`, erzeugte Tabelle) und Commit nach einer gemeinsamen Freigabe (Vorschau vor dem Schreiben); ungesicherte Feature-Dateien einer anderen Nummer nennt die Vorschau, mit der Wahl zwischen eigenem Doku-Commit davor und Mitnehmen. |
| `/coding-kit:audit-code` | – | Vollaudit (Code, Security, Deps, Deployment) → `AUDIT-RESULTS.md`, fixt nichts. |
| `/coding-kit:teach-step` | – | Lehrer-Modus: Aufgabe aus ihrer Feature-Datei selbst umsetzen, der Skill leitet sokratisch an, prüft nach denselben fünf Fragen wie step-done, zeigt vorhandene Fehler als Hinweis und testet — schreibt nie Code. |
| `/coding-kit:name-it` | teils | Namenskandidaten nach Kriterien + Verfügbarkeits-Checks (GitHub/npm/PyPI, Domain optional). |
| `/coding-kit:choose-license` | – | Kurzinterview → Lizenz-Empfehlung (Default Apache-2.0, auch die Doppellizenz `MIT OR Apache-2.0`, „TBD" gültig); im Bestandsprojekt zieht sie Lizenzdateien, README-Abschnitt, Paketangaben, Antworten-Datei und lizenzabhängige managed Dateien nach — vorhandene Lizenzdateien nur nach Rückfrage, und haben andere beigetragen, mit dem Hinweis, dass ein Wechsel ihre Zustimmung brauchen kann. |
| `/coding-kit:choose-stack` | – | Modul-Empfehlung für Neuanlage oder Nachrüsten/Wechsel EINES Moduls im Bestand (Empfehlung aus den Projektsignalen, Render und Drei-Wege-Merge, Diff + Bestätigung, Snapshot nachgezogen); baut die vom Modul deklarierten Standards-Fragmente komponierbar ein (an ihre Stelle aus dem Render, per Skript), Eigenschafts-Fragmente nachrüstbar auf Bestätigung; hält die Begleithandlungen, die einzelne Fragmente beim Einbau verlangen, samt `FRAGMENTS`-Eintrag und `keep`-Zeilen (referenziert von new-project, update-conventions, prep-step, step-done), die Regel, vor der Installation die Voraussetzungen des Moduls zu zeigen (`## Prerequisites`; referenziert von new-project), und die Regel zum Erzeugen und Prüfen der `mise.lock` mit Plattform-Einträgen (Prüfung per `template-sync.sh lock-check`; referenziert von new-project, update-conventions). |
| `/coding-kit:define-requirements` | – | Interview → Ziele, Nicht-Ziele und Rahmenbedingungen im Überblick der Projekt-CLAUDE.md → je Kern-Feature eine Datei in `features/` (Status `BACKLOG`) mit empfohlener Reihenfolge; fragt die Eigenschafts-Trigger des Fragment-Katalogs ab. |
| `/coding-kit:refine-requirements` | – | Zurück zur Spec: Diagnose mit drei Pfaden; arbeitet auf den Ziel-Abschnitten der CLAUDE.md, den Feature-Dateien und ADRs; teilt Features (`SUPERSEDED`), streicht sie (`DROPPED`), datiert Entscheidungen, plant die Reihenfolge um. |
| `/coding-kit:update-conventions` | teils | Konventions-Sync Template → Projekte (nur abwärts), Update-Fenster aus dem CHANGELOG: managed Dateien per Drei-Wege-Merge gegen den Basis-Snapshot des Projekts (`scripts/template-sync.sh`) — Projektzusätze bleiben, Konflikte kommen mit Lösungsvorschlag, Listen wie die `.gitignore` behalten beide Seiten; eine Datei ohne Basis zieht er auf das Template um, ohne Projektinhalt zu verlieren (Zeilen-Nachweis per `template-sync.sh result-check`); eine Projektfassung, die Git ignoriert, wird nie übernommen oder überschrieben, und Dateien, die die neue `.gitignore` sichtbar machen würde, kommen vorher auf den Tisch; Diff + Bestätigung je Datei (einzelne Hunks einer Template-Änderung lassen sich mit Grund zurückstellen und kommen im nächsten Lauf wieder), je Standards-Fragment und je markierter seed-Zone (`section:NAME`; Zonen und Fragmente vergleicht und setzt das Skript ein, neue und gestrichene Zonen erkennt es an der Basis des letzten Syncs; eine fehlende Zone lässt sich mit Grund zurückstellen und kommt im nächsten Lauf wieder, und eine Zone an falscher Stelle setzt das Skript auf Ansage vor eine genannte Zeile); Abweichungs-Registry mit den Arten `skip`, `keep`, `adapt` samt Revision; erkennt bei jedem Lauf, wofür das Template inzwischen Module oder Fragmente hat und welche Tools es nicht kennt, und fragt nach Eigenschafts-Fragmenten, über die das Projekt noch nicht entschieden hat (dauerhafte Ablehnung als Rules-Zeile); meldet einen fehlenden Fragment-Slot in der `CODING-STANDARDS.md` und setzt ihn auf Wunsch wieder ein; prüft auf GitHub den Repo-Schutz (Rulesets für Standard-Branch und Release-Tags, unveränderliche Releases; `repo-protection.sh`), bietet ihn bis zur Entscheidung an (dauerhaft nein als Rules-Zeile `setting:repo-protection`), stellt ein abgeschaltetes Ruleset nach Rückfrage wieder her und hält den Block `repo-protection` der `CONTRIBUTING.md` passend dazu; prüft die Stufe der Abhängigkeits-Updates (Renovate, Dependabot-Schalter; `dependency-updates.sh`), schlägt Bestandsprojekten ohne Stufe eine vor und bietet bei Abweichungen Angleichen oder einen Wechsel an; ohne Argument nur das aktuelle Projekt, `alle` für alle, Modi `status` und `revise`; Migration für Projekte ohne Snapshot (erst die Registry, dann die Basis aus der Template-Historie) und für Altprojekte — deren alte Aufgabendateien löscht er erst, wenn ein Zeilen-Nachweis (`template-sync.sh migrate-check`) keinen Verlust mehr zeigt oder jeder gemeldete Bereich freigegeben ist; erkennt im Template entfernte/umbenannte Dateien (Rückbau/Umzug je Datei bestätigt); projektlokale Fragmente und Tools ohne Vorlage meldet er mit dem Angebot eines Übernahme-Vorschlags fürs Template (`propose-to-template`; mit Protokoll landen die Vorschläge zum Projekt, auch Fehler im Kit, in `private/template-migration/proposals.md` — die aus dem Abgleich der globalen Regeln bleiben im Chat); prüft die justfile per Skript auf die Pflicht-Rezepte und die Prüfungen in `check` und bietet an, Fehlendes aus der Vorlage einzufügen; prüft die `mise.lock` per Skript auf Plattform-Einträge für die CI und bietet `mise lock` an; bietet eine fehlende `private/blocklist.txt` an (nur Kommentare, die Namen trägt der Nutzer ein); markiert seinen Lauf für den Stop-Hook, der dann nur eine Notiz zeigt; führt je Lauf ein Protokoll in `private/template-migration/` des Projekts — den Kopfblock setzt `template-sync.sh log-start` bzw. `log-end`, jede Entscheidung steht mit Grund und Entscheider darin, auch bei einem abgebrochenen Lauf. Danach fragt er ohne Vorauswahl, ob `compare-template` das Projekt vollständig mit dem Template vergleichen soll — auch nach `status` und `revise`, bei `alle` einmal mit Auswahl der Projekte, nicht nach einem Abbruch und nicht bei `global` allein. Überträgt die Auto-Memory des Projekts auf diesem Rechner nach Freigabe in Graph oder `docs/notes.md` und löscht sie danach. Mit `global` gleicht er die globalen Kit-Regeln auf dem Rechner ab (`~/.claude/rules/coding-kit.md`, Ersteinrichtung und Migration einer alten Kit-Kopie in `~/.claude/CLAUDE.md` inklusive) und bietet zwei Settings an (Auto-Memory aus, Transkripte 365 Tage), prüft, ob mise in jeder Shell aktiv ist, und bietet sonst die Zeile für das Ende der Startdatei an; liegt der Projekte-Ordner der Personal-Config in einem Sync-Ordner (OneDrive, Dropbox, auf dem Mac auch iCloud und andere Cloud-Dienste), weist er darauf hin; jeder andere Lauf prüft die Regeln einmal mit; eine selbst angelegte CLAUDE.md fasst er nie an. |
| `/coding-kit:explain-level` | – | Antwortsprache und Erklär-Niveau festlegen: kurzes Interview (Programmieren, Shell, Git, Frameworks, Projekt-Werkzeuge, Code mitlesen) → Vorschlag für Stufe (`einsteiger`, `junior`, `fortgeschritten`, `senior`) und Notiz mit dem Stufentext der Kit-Regeln; schreibt die Werte nach Freigabe in die Personal-Config. Wirksam, sobald `/coding-kit:update-conventions global` die globalen Regeln neu erzeugt; jederzeit erneut aufrufbar. |
| `/coding-kit:check-upstreams` | teils | Watchliste externer Vorbild-Repos prüfen (`upstreams.json`), Neuerungen seit letztem Ref, Übernahme-Vorschläge. |
| `/coding-kit:go-public` | ja | Projekt nachträglich public machen: blockierendes Preflight-Audit (Secrets in der vollen Historie, Privacy inkl. Commit-Metadaten, Lizenz, `private/`-Hygiene), Datei-Nachzug **vor** dem Umstellen (update-conventions mit Sichtbarkeits-Prämisse), dann Sichtbarkeitswechsel bzw. Repo-Anlage + Push nur nach laufbezogener Freigabe; danach den Repo-Schutz (Rulesets, unveränderliche Releases; gefragt im Nachzug, damit der Abschnitt dazu schon in der `CONTRIBUTING.md` steht); Abschluss-Check (CodeQL, Settings, Repo-Schutz). |
| `/coding-kit:refine-prompt` | – | Übergebenen Prompt analysieren, Schwachstellen benennen, nach Best Practices neu formulieren und ausführen. |
| `/coding-kit:handoff` | – | Am Kontextlimit: kopierfertigen Handoff-Prompt für einen frischen Chat schreiben — übergibt nur, was aus der Session noch nicht dokumentiert ist, verweist sonst auf die Quelldateien; baut und ändert nichts. |
| `propose-to-template` *(Hintergrund)* | – | Kein Slash-Command — Claude startet ihn bei einem Fund: ein Tool ohne Vorlage, ein projektlokales Fragment, eine Abweichung an einer managed Datei, die allen Projekten nützt, eine globale Regel für die Kit-Datei oder ein Fehler im Kit (eine Skill-Anweisung, die nicht passte, ein Skript, das sich falsch verhielt). Erzeugt den Übernahme-Vorschlag fürs Template, generalisiert und personendatenfrei, kopierfertig als Issue (Standard, `gh`-Befehl als Text) oder als Prompt für eine Session im Kit-Repo; im Dateimodus hängt er das Issue als Abschnitt an die Vorschlagsdatei, die der Aufrufer nennt (`update-conventions` und `compare-template`: `private/template-migration/proposals.md`), ohne einen Fund doppelt einzutragen; sendet nichts ab. |
| `compare-template` *(Hintergrund)* | – | Kein Slash-Command — Claude startet ihn nach einem ausdrücklichen Ja am Ende von `/coding-kit:update-conventions` oder auf ausdrückliche Bitte. Vergleicht das Projekt vollständig mit dem aktuellen Template, unabhängig von Snapshot, Basis und früheren Läufen (`template-sync.sh compare`), lässt die Funde vom nur lesenden Agenten `deviation-analyst` beschreiben und schreibt den Bericht `private/template-migration/comparison.md`: jede Abweichung mit Ort, Art, Umfang, Grund samt Herkunft (Registry, Rückstellung, Protokoll, voriger Vergleich) und Kategorie — ohne belegten Grund „offen“ —, getrennt davon Konkretisierungen und was seit dem vorigen Vergleich behoben ist. Unveränderte Einträge übernimmt er aus dem vorigen Bericht, neu beschriebene Lücken im Template und Fehler im Kit gibt er an `propose-to-template` — übernommene nicht noch einmal; sonst ändert er nichts am Projekt und empfiehlt nichts. |

Was bei `teils` konkret entfällt — der Rest des Skills läuft lokal weiter:

- **`new-project`:** mit Host `git` die Repo-Anlage auf GitHub (Schritt 4a — stattdessen
  `git init`), der Repo-Schutz (4a), die Repo-Settings samt Topics (4c) und der Push.
  Instanziierung, Verifikation und Erst-Commit sind lokal; siehe
  [Ohne GitHub](#ohne-github-nur-git). Mit Host `azure` legst du das Repo im Web an,
  Repo-Schutz, Repo-Settings und Topics entfallen; siehe [Auf Azure DevOps](#auf-azure-devops).
- **`update-conventions`:** die projektübergreifende Discovery (`alle`) über das
  Marker-Topic (`gh search repos`), der Abgleich der Sichtbarkeit und der Repo-Schutz;
  lokale Projekte findet sie weiter über `.claude/template-version` unter
  `$CODING_KIT_PROJECTS_DIR`.
- **`name-it`:** der Verfügbarkeitscheck auf dem Host (nur GitHub prüft er); npm, PyPI
  und Domain bleiben.
- **`check-upstreams`:** der Vergleich der Commits über `gh api`; den aktuellen Ref holt
  er über `git ls-remote`, neue Releases per Websuche.

`step-done` braucht GitHub nicht: Die Commit-Adresse kommt aus der Personal-Config
(`CODING_KIT_EMAIL_GIT` bzw. `CODING_KIT_EMAIL_AZURE`), fehlt sie, fragt der Skill. Der
`ja`-Skill **`go-public`** dreht die Sichtbarkeit eines Repos auf GitHub; bei `git` und
`azure` (keine öffentlichen Projekte) verweist er auf den Host-Wechsel und bietet den
Preflight als reine Prüfung an.

Der übliche Zyklus: `add-feature` → `prep-step` → `build-step` → `step-done` (je Substep).
`step-done` rufst du bewusst selbst auf, wenn du den Substep geprüft hast — build-step
empfiehlt es nur. Jede Aufgabe ist eine Datei `features/F-NNN-kurzname.md`, die mitwächst
(Erfassung, Spezifikation, Plan, Verlauf); `features/INDEX.md` zeigt die empfohlene Reihenfolge
(Nummern verlinkt) und erzeugte Tabellen aller Features — offene oben, erledigte darunter.
Das Feld `status` im Kopfblock zeigt die Station: `BACKLOG` = nur aufgenommen (→
prep-step), `PLANNED` = geplant (→ build-step), `IN-PROGRESS` = erster Substep verbucht,
`DONE` = fertig; dazu `DROPPED` und `SUPERSEDED` für Verworfenes und Aufgegangenes. Für
die Implementierungsphase gibt es drei Wege: `build-step` baut diszipliniert, `teach-step`
leitet dich durch die eigene Umsetzung, oder du implementierst frei und schließt mit
`step-done` ab.

**Freigabe für Feature-Dateien:** Kein Skill schreibt ungefragt eine Feature-Datei,
`features/INDEX.md` oder die Ziel-Abschnitte der Projekt-CLAUDE.md — du siehst den Text
vorher und gibst ihn frei; lange Entwürfe liegen dafür in `private/`. `step-done`
bündelt das mit der Commit-Frage. Gepusht wird nie von einem Skill, nur auf deine Bitte.

**Modell des Reviewers:** Das unabhängige Review in `step-done` läuft fest auf Opus mit
Effort `xhigh`, egal auf welchem Modell der Chat läuft — so findet es fast so viel wie
Fable, für weniger als die Hälfte (gemessen in F-106). Läuft der Chat auf einem
günstigeren Modell wie Sonnet, ist das Review teurer, als es auf dessen Modell wäre.
Abweichen geht über Umgebungsvariablen, etwa im `env`-Block der Claude-Code-Einstellungen:
`CLAUDE_CODE_EFFORT_LEVEL` setzt den Effort — dann für den ganzen Chat und vor dem
Kopfblock des Reviewers; das Modell ändert nur `CLAUDE_CODE_SUBAGENT_MODEL` zusammen mit
`CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1`, und das gilt dann für alle Agenten.

Alle Skills sind **stack-agnostisch**: Sie rufen nur die just-Standardrezepte
(`just check` / `test` / `lint`) auf und lesen Projektspezifika (Graphiti-group_id,
Sprache der lebenden Doku, Sicherheits-Postur) aus der Projekt-CLAUDE.md — nichts ist
hartkodiert.

**Lizenz des Projekts:** `/new-project` fragt danach, Standard ist Apache-2.0. Zur Wahl
stehen auch die Doppellizenz `MIT OR Apache-2.0` — das Projekt bekommt `LICENSE-MIT` und
`LICENSE-APACHE`, Nutzer wählen eine der beiden — und „TBD" für eine noch offene Lizenz,
dann ohne Lizenzdatei und nur privat. Gewechselt wird mit `/coding-kit:choose-license`;
er überschreibt oder löscht keine Lizenzdatei ohne Rückfrage.

**Lizenzen der Abhängigkeiten:** In Projekten mit den Modulen go, python, rust und
ts-node prüft `just check` die Lizenzen der Laufzeit-Abhängigkeiten gegen
`license-policy.txt` im Projekt — keine GPL, AGPL oder LGPL, MPL ist erlaubt. Eine
bewusste Ausnahme steht dort als Zeile `except <Paket> <Grund>`; ein Paket, das ein
Bundler mit ausliefert, gehört in die Laufzeit-Abhängigkeiten.

### Private Namen sperren (Blocklist)

Der Privacy-Lint eines Projekts prüft vor jedem Commit die vorgemerkten Dateien
(`just setup` richtet den Hook ein). Lokale Pfade, IP- und E-Mail-Adressen findet er
selbst, Namen nicht: Die Firma in `https://github.com/<firma>/<repo>` fällt nur auf, wenn
sie in der Blocklist steht. Das ist die Datei `private/blocklist.txt` im Projekt, mit
einem Begriff je Zeile. `/coding-kit:new-project` bietet vor dem ersten Commit an, sie
anzulegen, `/coding-kit:update-conventions` auf jedem Rechner, auf dem sie fehlt. Sie
enthält dann nur erklärende Kommentare: Die Namen trägst du selbst im Editor ein, kein
Skill fragt danach oder liest die Datei. Gefüllt sieht sie etwa so aus:

```text
# Firma oder Kunde, auch so geschrieben wie in Git-Adressen
Muster GmbH
muster-gmbh
# Organisation, Gruppe oder Azure-Projekt
muster-org
# Zusatz in einem SSH-Alias, hier github.com-musterkunde
musterkunde
# eigener Git-Server
git.muster.example
```

- **Eintragen:** Namen von Firmen, Kunden und Personen, interne Projektnamen, die
  privaten Teile der Git-Adressen aus der Übersicht [Unterstützte
  Git-Dienste](#unterstützte-git-dienste), eigene Server und Namen in SSH-Aliasen.
- **Nicht eintragen:**
  - Namen, die im Projekt stehen müssen, etwa dein öffentliches GitHub-Konto in einem
    Link. Sonst lässt sich keine Datei mehr committen, die den Namen enthält; die
    `privacy-allowlist.txt` hebt die Blocklist nicht auf.
  - Passwörter und Tokens: Der Lint zeigt gefundene Begriffe im Klartext an.
- **Schreibweise:** Groß- und Kleinschreibung ist egal, sonst muss der Begriff genau
  stimmen. `Muster GmbH` findet also nicht `muster-gmbh`. Er zählt auch mitten im Wort:
  `kunde` sperrt auch „Kundendaten“, sehr kurze oder allgemeine Begriffe passen deshalb
  nicht. Alles nach einem `#` ist ein Kommentar.
- **Nach dem Anlegen:** `sh scripts/privacy-lint.sh --all` im Projekt prüft den aktuellen
  Inhalt aller Dateien, die Git schon verwaltet.
- **Grenzen:** Der Lint prüft Textdateien, aber keine Dateinamen, Commit-Messages und
  früheren Commits. Git ignoriert die Blocklist, deshalb fehlt sie auf jedem neuen
  Rechner; `/coding-kit:update-conventions` bietet sie dort an. In der CI fehlt sie.

**Beispiele je Git-Dienst** — alle Namen sind erfunden. Trag nur die Teile ein, die
privat sind und im Projekt nicht vorkommen müssen:

| Git-Dienst | Beispieladresse | Mögliche Einträge |
|---|---|---|
| GitHub | `https://github.com/muster-gmbh/muster-portal` | `muster-gmbh`, `muster-portal` |
| GitHub, Host-Alias in der SSH-Konfiguration | `github.com-musterkunde` | `musterkunde` |
| Azure DevOps über HTTPS | `https://dev.azure.com/muster-org/Muster%20Projekt/_git/muster-abrechnung` | `muster-org`, `Muster%20Projekt`, `Muster Projekt`, `muster-abrechnung` |
| Azure DevOps über SSH | `git@ssh.dev.azure.com:v3/muster-org/Muster%20Projekt/muster-abrechnung` | wie über HTTPS |
| Azure DevOps, ältere Adresse | `https://muster-org.visualstudio.com/Muster%20Projekt/_git/muster-abrechnung` | wie über HTTPS |
| GitLab | `git@gitlab.com:muster-gruppe/muster-team/muster-shop.git` | `muster-gruppe`, `muster-team`, `muster-shop` |
| Codeberg | `https://codeberg.org/erika-mustermann/muster-notizen` | `erika-mustermann`, `Erika Mustermann`, `muster-notizen` |
| Bitbucket | `https://bitbucket.org/muster-workspace/muster-app` | `muster-workspace`, `muster-app` |
| Eigener Server | `https://git.muster.example/muster-intern/muster-tool` | `muster.example` (sperrt auch `git.muster.example`), `muster-intern`, `muster-tool` |

In Adressen steht für ein Leerzeichen oft `%20` oder ein Bindestrich, im Text der Name
selbst. Deshalb stehen `Muster Projekt` und `Erika Mustermann` oben in zwei
Schreibweisen.

**Beispiel für einen blockierten Commit:** Steht `muster-gmbh` in der Blocklist und in
Zeile 12 der README, bricht der Commit mit dieser Meldung ab:

```text
README.md:12: blocklisted term leaked — muster-gmbh
privacy-lint: 1 finding(s) — fix or move to private/ before committing
```

Ersetze den Namen dann durch einen Platzhalter wie `<firma>` oder verschiebe den privaten
Text nach `private/`. Danach merkst du die Datei mit `git add README.md` neu vor und
committest noch einmal.

**Git-Adressen:** Den festen SSH-Benutzer der Git-Dienste, die das Kit erkennt —
`git@github.com`, `git@ssh.github.com`, `git@gitlab.com`, `git@codeberg.org` und
`git@ssh.dev.azure.com` —, lässt der Lint in jeder Datei durch, etwa in einer Lock-Datei
mit Git-Abhängigkeiten. Er prüft aber immer die ganze Adresse: Ein SSH-Alias wie
`git@github.com-<name>` oder ein Benutzer mit Passwort in einer URL ist ein Fund, und die
Meldung nennt die ganze Adresse. Eine Azure-Adresse mit der Organisation vor dem `@` und
der SSH-Benutzer eines eigenen Git-Servers sind ebenfalls ein Fund. Ist so eine Adresse
im Projekt in Ordnung, trag sie in die versionierte `privacy-allowlist.txt` ein, genau so,
wie der Lint sie meldet, und mit Grund. Einen Wert mit Benutzer und Passwort vor dem `@`
lehnt der Lint dort ab. Ein Name im Pfad einer Adresse (`git@github.com:<firma>/<repo>`)
fällt weiterhin nur über die Blocklist auf.

### Versionen veröffentlichen

Ein Projekt, das Versionen herausgibt, bekommt das Fragment `release`; `define-requirements`
(auch bei der Neuanlage), `choose-stack` und `update-conventions` fragen danach. Dann gehört
eine `CHANGELOG.md` dazu, und der Ablauf ist in jedem Modul derselbe:

1. Version und Datum in die `CHANGELOG.md` eintragen, die Version des Projekts anheben.
2. `just release-check vX.Y.Z` sagt, ob Tag, Version und Changelog zusammenpassen.
3. Committen, pushen, die CI abwarten, dann den Tag `vX.Y.Z` pushen.

Auf GitHub prüft der Workflow `release.yml` den Stand des Tags und veröffentlicht ihn mit dem
Text aus dem Changelog. In den Modulen rust und go hängt er fertige Archive für macOS, Linux
und Windows an, mit Prüfsummen und den Lizenztexten der Abhängigkeiten. Scheitert etwas,
erscheint nichts. Dieselben Archive baut `just dist` auf dem eigenen Rechner. Ohne GitHub läuft
alles bis zum Tag genauso, das Veröffentlichen geht von Hand. Die Regeln dazu stehen im Projekt
in der `CODING-STANDARDS.md`.

### Projektwissen: Graphiti oder `docs/notes.md`

Graphiti ist optional; das Kit läuft ohne vollständig. Wissen, das ein Projekt braucht
und das keinen Ort im Repo hat (Stolperfallen, Eigenheiten von Werkzeugen), liegt je
nach Projekt an einer von zwei Stellen:

- **Mit Graphiti-Block** in der Projekt-CLAUDE.md: im Graph, den mehrere Rechner
  erreichen. Ist er gerade nicht erreichbar, melden die Skills, was sie nicht schreiben
  konnten, samt Text zum Nachtragen.
- **Ohne Block:** in `docs/notes.md`. Das Template legt die Datei an, die CLAUDE.md lädt
  sie in jeder Session, und sie reist mit git.

Die Wahl trifft das Projekt (`/coding-kit:new-project` fragt danach), nicht der Rechner.
Die Auto-Memory von Claude Code ist in Projekten abgeschaltet (`.claude/settings.json`),
weil sie nur auf einem Rechner liegt. Graphiti nachrüsten:
`/coding-kit:update-conventions` mit `graphiti` in `OPTIONAL` und einer `GROUP_ID` in
`.claude/template-answers`.

### update-conventions: die Aufrufe

`/coding-kit:update-conventions` holt, was das Kit inzwischen anders macht — in Projekte
und auf den Rechner, immer nur abwärts und nie ohne deine Bestätigung je Datei bzw.
Abschnitt:

| Aufruf | Wann | Was passiert |
|--------|------|--------------|
| `/coding-kit:update-conventions` | im Projekt, nach einem Plugin-Update | Projekt abgleichen (managed Dateien, Fragmente, seed-Zonen, Lock-Datei, die [Abhängigkeits-Updates](#abhängigkeits-updates)), die Auto-Memory des Projekts auf diesem Rechner in Graph oder `docs/notes.md` übertragen; danach einmal die globalen Kit-Regeln, sofern eingerichtet |
| `… <pfad>` oder `… <name>` | ein anderes Projekt | wie oben, für dieses Projekt |
| `… alle` | alle Projekte auf einmal | Liste bestätigen, dann je Projekt; danach einmal die globalen Kit-Regeln |
| `… global` | Ersteinrichtung der Kit-Regeln, nach einer Änderung der Werte, nach dem Hinweis beim Session-Start | nur die [globalen Kit-Regeln](#globale-kit-regeln) und die zwei empfohlenen Settings, auch außerhalb eines Projekts |
| `… status` | vorher sehen, was käme | nur Bericht, schreibt nichts (auch nicht global) |
| `… revise` | die Abweichungs-Registry aufräumen | nur die Registry-Revision, ohne globale Regeln |
| `… Stufe <stufe>` | die [Abhängigkeits-Updates](#abhängigkeits-updates) wechseln | der Abgleich mit der neuen Stufe: `renovate.json` kommt oder geht, auf GitHub setzt er nach deiner Bestätigung die Dependabot-Schalter |
| `… host` | das Projekt auf einen anderen Git-Host bringen — zwischen GitHub, Azure DevOps und „nur Git" | Repo privat anlegen (auf Azure im Web, der Skill prüft die Adresse), alten `origin` unter dem Namen des alten Hosts behalten, neuen setzen, `HOST` umstellen; dann der Abgleich, der die Dateien des neuen Hosts anbietet und die des alten zum Entfernen. Push nur auf deine Bitte; Issues, Secrets und das alte Repo bleiben Handarbeit |

`global <ordner>` nimmt einen anderen Ordner als `~/.claude` — gedacht für Tests, das
echte `~/.claude` bleibt dabei unberührt.

Ein Bestandsprojekt ohne Eintrag `HOST` bekommt beim ersten Abgleich seinen Host: Liegt es
auf GitHub oder Azure DevOps, trägt der Skill `HOST=github` bzw. `HOST=azure` ohne Frage
ein; sonst fragt er, ob es bei Git bleibt oder auf einen Host umzieht. `… global` bietet an, eine Commit-Adresse unter dem
alten Schlüssel `CODING_KIT_GIT_NOREPLY_EMAIL` nach `CODING_KIT_EMAIL_GITHUB` umzubenennen.

### Stop-Hook

Das Plugin bringt einen **projekterkennenden** Stop-Hook mit: Endet ein Claude-Turn,
während im Projekt uncommittete Änderungen liegen, erinnert er an
`/coding-kit:step-done` — nur wo step-done passt, und je Stand nur einmal.

- **Feuert nur in Kit-Projekten:** erkannt an einer Datei `.claude/template-version`,
  an `features/INDEX.md` **oder** — bis zur Migration — an einer `PROGRESS.md` mit
  `FEATURE-INDEX`-Block. In allen anderen Repos ist der Hook vollständig still.
- **Je nach Art der Änderungen:**
  - Liegt alles Offene unter `features/` — eine Erfassung, ein Plan, eine Verbuchung —,
    blockiert er nicht, sondern zeigt dir eine Notiz: als Doku-Commit sichern oder liegen
    lassen.
  - Hat ein Template-Abgleich das Projekt geändert (Stempel `.claude/template-version`,
    Snapshot `.claude/template-base/` oder eine Sitzungsmarke, siehe unten), sagt die
    Notiz, dass die Commit-Frage am Ende des Abgleichs kommt.
  - Bei allem anderen blockiert er das Anhalten einmal und bittet Claude um
    `/coding-kit:step-done`.
- **Schweigt, wenn nichts Neues kommt:** solange Claude auf eigene Hintergrundaufgaben
  wartet, und bei jedem Stopp, an dem sich seit seiner letzten Ausgabe nichts geändert
  hat — etwa während Claude auf deine Freigabe wartet. Jede neue Änderung macht ihn
  wieder scharf.
- **Sitzungsmarke:** `/coding-kit:update-conventions` kennzeichnet seinen Lauf vor dem
  ersten Schreiben in ein Projekt und hebt das am Ende wieder auf
  (`hooks/stop-reminder.sh mark-sync <projekt> <sitzungs-id>`, `clear-sync <projekt>`).
  Die Marke gilt nur in derselben Sitzung und nur bis zum nächsten Commit; eine liegen
  gebliebene Marke dämpft den Hook also nie auf Dauer.
- **Ablage:** Der Fingerabdruck des letzten Stands und die Marke liegen als kleine Dateien
  im Git-Verzeichnis (`.git/coding-kit-stop-hook`, `.git/coding-kit-sync`), nie im
  Arbeitsbaum.
- **Loop-Schutz:** pro Stopp maximal eine Erinnerung (`stop_hook_active`).
- Als „uncommitted" zählen geänderte, gestagte und neue (nicht ignorierte) Dateien;
  `private/` und anderes Gitignoriertes lösen nichts aus.
- Abschalten: Plugin deaktivieren (`claude plugin disable coding-kit`) oder committen. 😉

### Session-Hinweis

Ein zweiter Hook läuft beim Start einer Session und meldet sich in einer Zeile, wenn die
[globalen Kit-Regeln](#globale-kit-regeln) einen Abgleich brauchen — Claude sagt es dir
dann einmal:

- `~/.claude/CLAUDE.md` ist noch eine Kopie der früheren Kit-Vorlage;
- die Kit-Regeln oder deine Werte haben sich seit dem letzten Abgleich geändert (etwa
  nach einem Plugin-Update oder einer Änderung der Personal-Config);
- die Personal-Config lässt sich nicht lesen.

Er liest nur, schreibt nichts und schweigt, wenn du die globalen Regeln nicht eingerichtet
hast oder eine eigene Datei unter `~/.claude/rules/coding-kit.md` liegt. Abgelehnte
Änderungen meldet er nicht erneut, erst die nächste Änderung des Kits oder der Werte.

## Abhängigkeits-Updates

Jedes Projekt wählt, wie seine Abhängigkeiten aktuell bleiben. Die Stufe steht als
`DEPENDENCY_UPDATES` in `.claude/template-answers`:

| Stufe | Was passiert | GitHub | Azure DevOps | nur Git |
|---|---|---|---|---|
| `none` | nichts; Updates machst du selbst | ja | ja | ja |
| `alerts` | der Git-Dienst warnt vor bekannten Sicherheitslücken in den Abhängigkeiten | ja — Dependabot-Warnungen | – | – |
| `security` | Warnungen und Pull Requests, die die Lücken schließen | ja — Dependabot-Sicherheitsupdates | – | – |
| `all` | Renovate schlägt jedes Update vor, mit dem [Preset](#renovate-preset) des Kits (`renovate.json`) | ja — Renovate-App, die Warnungen bleiben an | ja, wenn die Organisation Renovate laufen lässt | – |

**Renovate oder Dependabot:** Dependabot ist in GitHub eingebaut und kümmert sich in den
Stufen `alerts` und `security` nur um Sicherheitslücken; die beiden Schalter setzt das
Kit nach deiner Bestätigung selbst und liest sie danach zurück. Renovate schlägt bei
`all` jedes Update vor, auch für die Werkzeuge in `mise.lock` und die GitHub Actions.
Beide haben nie dieselbe Aufgabe: Bei `all` bleiben die Dependabot-Warnungen an, die
Dependabot-Sicherheitsupdates gehen aus, sobald Renovate läuft. Dependabot statt Renovate
für alle Updates ist keine Stufe des Kits.

**Je Git-Dienst:** Auf GitHub braucht `all` die Renovate-App für das Repo — ein Klick in
ihren Einstellungen, den das Kit nicht übernehmen kann; `/new-project` prüft nach dem
ersten Push bis zu fünf Minuten, ob sie anläuft. Auf Azure DevOps gibt es `none` und
`all`: Renovate läuft dort als Pipeline der Organisation, und Warnungen gibt es nicht —
GitHub Advanced Security for Azure DevOps kostet extra, und das Kit kann es weder
einschalten noch prüfen. Ohne Host (nur Git) gibt es nur `none`. Bietet ein Dienst eine
gewünschte Stufe nicht, gilt die höchste darunter, nie eine höhere.

**Vorauswahl und Wechsel:** `/new-project` fragt nach dem Git-Host die Stufe und schlägt
`CODING_KIT_DEFAULT_UPDATES` aus der [Personal-Config](#personal-config) vor (ohne Eintrag
`all`). Den Wert fragt der Installer ab, auf bestehenden Rechnern einmal
`/coding-kit:update-conventions global`. Jeder Abgleich prüft die Stufe
(`scripts/dependency-updates.sh`): Bestandsprojekten ohne Stufe schlägt er eine vor — mit
`renovate.json` `all`, sonst nach den Dependabot-Schaltern —, und bei einer Abweichung
bietet er an, anzugleichen, die Stufe zu ändern oder es diesmal zu lassen. Für einen
Wechsel ohne Anlass rufst du `/coding-kit:update-conventions Stufe <stufe>` auf;
`renovate.json` kommt oder geht dann mit dem Abgleich. Sein Bericht nennt die Stufe, bei Renovate das Datum der
letzten Änderung im Dashboard, wartende Freigaben und offene Warnungen.

## Renovate-Preset

`default.json` im Repo-Root ist ein Shareable Preset; Projekte mit der Stufe `all` der
[Abhängigkeits-Updates](#abhängigkeits-updates) binden es so an:

```json
{ "extends": ["github>xnyzer/coding-kit"] }
```

Inhalt: `config:recommended` + Digest-Pinning für GitHub Actions + Label `dependencies` +
die mise-Version der Azure-Pipeline + wöchentliches Anheben der Tools in `mise.lock`
(`mise lock --bump`, automatisch gemergt bei grüner CI).
Details und die App-Installation, die dein Klick bleibt: [docs/renovate-preset.md](docs/renovate-preset.md).

## Globale Kit-Regeln

Die Haus-Regeln des Kits für jede Claude-Session: Antwortsprache, Erklär-Niveau, Git- und
Commit-Regeln, Graphiti, Arbeitsweise. Sie kommen mit dem Plugin
(`plugins/coding-kit/global/coding-kit.md`) und liegen auf dem Rechner als
`~/.claude/rules/coding-kit.md` — Claude Code lädt jede Datei in `~/.claude/rules/` in
jeder Session, wie die CLAUDE.md. Eingerichtet und abgeglichen werden sie mit
`/coding-kit:update-conventions global`.

> **Was das Kit mit deinen globalen Claude-Einstellungen macht**
>
> - **Es legt eine eigene Datei an:** `~/.claude/rules/coding-kit.md`, nur nach deiner
>   Bestätigung. Sie gehört dem Kit; nach Plugin-Updates bietet `update-conventions` die
>   Änderungen abschnittsweise an, wieder mit Diff und Bestätigung.
> - **Deine `~/.claude/CLAUDE.md` schreibt das Kit nie.** Einzige Ausnahme: Sie ist eine
>   Kopie der früheren Kit-Vorlage (Titel „Globale House-Defaults — Claude Code",
>   darunter „Gepflegt als Vorlage im coding-kit …"). Dann bietet
>   `update-conventions global` an, den Kit-Teil herauszunehmen; persönliche Zeilen
>   bleiben, und du siehst den Diff vorher. Bleibt nichts Persönliches übrig, schlägt es
>   vor, die Datei zu löschen.
> - **Widersprüche:** Claude Code lädt CLAUDE.md und Kit-Regeln zusammen, ohne Vorrang.
>   Widersprechen sie sich, folgt Claude einer beliebigen Seite. Der Abgleich weist darauf
>   hin; auflösen kannst du es wie unter
>   [Eigene Abweichungen](#eigene-abweichungen-und-ergänzungen) beschrieben.
> - **Eine fremde Datei** unter `~/.claude/rules/coding-kit.md` — ohne die Kennung des
>   Kits in der ersten Zeile — fasst das Kit nicht an.
> - **Zwei Werte in `~/.claude/settings.json`** bietet `update-conventions global` an,
>   jeden einzeln mit Grund und mit Diff vor dem Schreiben; alle anderen Einträge bleiben
>   unverändert. Abgelehnt wird nichts geschrieben, der nächste Lauf fragt wieder.
>   - `"autoMemoryEnabled": false` schaltet die Auto-Memory von Claude Code für alle
>     Projekte ab. Sie liegt nur auf einem Rechner; Projektwissen gehört in den Graph
>     oder ins Repo (`docs/notes.md`). In Projekten aus dem Kit ist sie über deren
>     `.claude/settings.json` ohnehin aus, auch wenn du hier ablehnst. Notizen anderer
>     Projekte bleiben liegen, werden aber nicht mehr geladen.
>   - `"cleanupPeriodDays": 365` lässt Claude Code die lokalen Transkripte ein Jahr statt
>     30 Tage aufheben. Sie sind der Rückweg für Graphiti-Episoden, die der Server
>     verliert, und helfen, den Auto-Memory-Ordner eines Projekts zu finden. Dafür
>     brauchen sie mehr Platz auf der Platte.
> - Mit `CLAUDE_CONFIG_DIR` gilt statt `~/.claude` dieser Ordner.

### Antwortsprache und Erklär-Niveau

Drei Werte in der [Personal-Config](#personal-config) bestimmen, wie Claude mit dir
spricht:

```sh
CODING_KIT_REPLY_LANGUAGE=""  # Sprache der Antworten, z. B. Deutsch, English; leer = Claude-Standard
CODING_KIT_EXPLAIN_LEVEL=""   # einsteiger | junior | fortgeschritten | senior; leer = Claude-Standard
CODING_KIT_EXPLAIN_NOTE=""    # freier Text, präzisiert die Stufe; leer = keine Notiz
```

| Stufe | Wie Claude antwortet |
|-------|----------------------|
| `einsteiger` | wenig oder keine Programmiererfahrung: einfache Sprache, jeder Fachbegriff erklärt, eine Frage auf einmal, bei größeren Änderungen der Hinweis, was sich zu lesen lohnt |
| `junior` | Grundlagen sitzen, Frameworks und Werkzeuge sind neu: Zusammenhänge und das Warum erklärt, übliche Wege genannt und einer empfohlen |
| `fortgeschritten` | selbstständig: nur Neues, Ungewöhnliches und Abwägungen erklärt |
| `senior` | knapp und in Fachsprache, Trade-offs und Risiken, Details auf Nachfrage |

Die Notiz ergänzt die Stufe um das, was keine Stufe ausdrückt (z. B. „Python sicher, Git
und Frameworks neu"); bei einem Widerspruch gilt die Notiz. Das Niveau betrifft nur
Claudes Antworten, Rückfragen, Pläne und Zusammenfassungen — nie den Code, die Commits
oder die Doku im Projekt; dafür gelten die Coding-Regeln.

- **Setzen:** `/coding-kit:explain-level` — ein kurzes Interview zu Programmieren, Shell,
  Git, Frameworks und Projekt-Werkzeugen, danach ein Vorschlag für Stufe und Notiz.
  `update-conventions global` startet es selbst, wenn Werte fehlen. Einen Wert, den du
  bewusst leer lässt, fragt kein Lauf erneut ab.
- **Ändern:** `/coding-kit:explain-level` erneut aufrufen oder die Zeile in der env-Datei
  ändern — **danach `/coding-kit:update-conventions global`**. Nur die env-Datei zu ändern
  reicht nicht: Die Regeln auf dem Rechner entstehen erst beim Abgleich neu; der
  [Session-Hinweis](#session-hinweis) erinnert daran.

### Eigene Abweichungen und Ergänzungen

| Wunsch | Weg |
|--------|-----|
| Antwortsprache, Erklär-Niveau | die Werte oben — nicht die Regeldatei ändern |
| Eine Kit-Regel anders | den Abschnitt in `~/.claude/rules/coding-kit.md` ändern und darin eine eigene Zeile `<!-- override: Grund -->` ergänzen; der Abgleich lässt ihn dann stehen |
| Eine Kit-Regel gar nicht | die beiden `section:`-Markerzeilen des Abschnitts löschen; der Abgleich bietet ihn nie wieder an |
| Eigene Zusatzregeln | in `~/.claude/CLAUDE.md`, die das Kit nie anfasst |
| In einem Projekt anders | in der Projekt-CLAUDE.md, wo die Kit-Regel das vorsieht (z. B. der Languages-Block) |

Nicht das Gegenteil einer Kit-Regel in die CLAUDE.md schreiben — Claude folgt dann
beliebig einer Seite. Eine allgemein nützliche Regel aus deiner CLAUDE.md bietet der
Abgleich als Vorschlag fürs Kit an.

## Personal-Config

`~/.claude/coding-kit.env` (dotenv, shell-sourcebar, **nie committen**; mit
`CLAUDE_CONFIG_DIR` in diesem Ordner) — legt der Installer an. Enthält, was nicht zur
Laufzeit ermittelbar ist, plus Offline-Fallbacks:

| Schlüssel | Bedeutung |
|-----------|-----------|
| `CODING_KIT_GITHUB_LOGIN` | GitHub-Login (Fallback; primär via `gh api user`) |
| `CODING_KIT_GIT_AUTHOR_NAME` | Git-Autorname |
| `CODING_KIT_DEFAULT_HOST` | Git-Host, den `/new-project` vorschlägt: `github`, `azure` oder `git`; leer = `github` |
| `CODING_KIT_DEFAULT_UPDATES` | Stufe der [Abhängigkeits-Updates](#abhängigkeits-updates), die `/new-project` vorschlägt: `none` (nichts), `alerts` (nur Warnungen), `security` (Warnungen und Sicherheits-PRs) oder `all` (alle Updates über Renovate); leer = `all`, wo der Git-Host es bietet, sonst `none`. Bietet der Host die Stufe nicht, gilt die höchste darunter |
| `CODING_KIT_EMAIL_GITHUB` | Commit-Adresse für GitHub-Projekte (Noreply); der frühere Schlüssel `CODING_KIT_GIT_NOREPLY_EMAIL` gilt bis zur Umbenennung weiter |
| `CODING_KIT_EMAIL_AZURE` | Commit-Adresse für Azure-DevOps-Projekte (meist die Firmenadresse) |
| `CODING_KIT_EMAIL_GIT` | Commit-Adresse für Projekte ohne Host |
| `CODING_KIT_PROJECTS_DIR` | Wurzelverzeichnis der Projekte |
| `CODING_KIT_REPLY_LANGUAGE` | Antwortsprache der [globalen Kit-Regeln](#antwortsprache-und-erklär-niveau) |
| `CODING_KIT_EXPLAIN_LEVEL` | Erklär-Niveau: `einsteiger`, `junior`, `fortgeschritten` oder `senior` |
| `CODING_KIT_EXPLAIN_NOTE` | Notiz, die die Stufe präzisiert |

Die letzten drei setzt `/coding-kit:explain-level`; wirksam werden sie mit
`/coding-kit:update-conventions global`.

## Repo-Struktur

```
.claude-plugin/marketplace.json   Marketplace „xnyzer" (Quelle: dieses Repo)
plugins/coding-kit/               Das Plugin
  .claude-plugin/plugin.json      Name, Version (gilt für Skills und Template), Beschreibung
  CHANGELOG.md                    Ein CHANGELOG ab 1.0.0, darunter die eingefrorenen Reihen
  skills/<name>/SKILL.md          Die Skills (ein Ordner je Skill)
  agents/<name>.md                Agenten mit frischem Kontext, nur lesend (Reviewer für step-done,
                                  deviation-analyst für compare-template)
  hooks/hooks.json + *.sh         Projekterkennender Stop-Hook und Session-Hinweis
  global/coding-kit.md            Globale Kit-Regeln (→ ~/.claude/rules/coding-kit.md, deutsch)
  scripts/template-sync.sh        Rendern, Drei-Wege-Merge, Snapshot und Erkennung (von Skills aufgerufen)
  scripts/repo-protection.sh      Repo-Schutz auf GitHub prüfen und einrichten: Rulesets, unveränderliche Releases
  scripts/dependency-updates.sh   Stufe der Abhängigkeits-Updates prüfen (Renovate, Dependabot-Warnungen und
                                  -Sicherheitsupdates) und auf GitHub die Dependabot-Schalter setzen
  template/                       Projekt-Template (englisch): MANIFEST.md, core/, modules/
default.json                      Renovate-Shareable-Preset (Root = Preset-Konvention)
upstreams.json                    Watchliste für /check-upstreams (persistierte Refs)
docs/                             Pflege-Doku (Skill-Authoring, Renovate-Preset, Verlauf der TPL-Reihe)
install.sh                        Neuer-Rechner-Bootstrap (idempotent)
scripts/validate.py               Validator für Kit, Template und Vertrag (`just check` + CI)
scripts/version-rule.py           Versionsregel (Pre-Commit + CI, `just version-rule`)
scripts/script-tests.sh           Skript-Tests nur für die geänderten Gruppen (`just check` + Pre-Commit)
scripts/release-notes.sh          Text eines GitHub-Releases aus dem CHANGELOG (`just release-notes`)
scripts/publish-release.sh        GitHub-Release zu einem Tag anlegen (Workflow `.github/workflows/release.yml`, `just publish-release`)
tests/template-sync/              Tests der Skripte (`template-sync.sh`, `repo-protection.sh` und `dependency-updates.sh` mit nachgebautem `gh`), des Session-Hinweises, der Template-Skripte (Feature-Index, Lizenzprüfung, Release-Prüfung, Release-Archive) und der Release-Skripte (`release-notes.sh`, `publish-release.sh`) unter dash und bash, dazu mawk/gawk (`just test`)
features/                         Aufgaben (F-NNN): je Feature eine Datei, INDEX.md als Übersicht
private/                          Gitignoriert — private Notizen/Quellen
```

## Pflege

- Regeln für neue/geänderte Skills: [docs/skill-authoring.md](docs/skill-authoring.md).
- Installierte Version aktualisieren: `claude plugin marketplace update xnyzer`, dann
  `claude plugin update coding-kit@xnyzer` (voll qualifiziert — der kurze Name wird
  nicht gefunden); Session-Neustart wendet die Änderung an.
- Jede inhaltliche Änderung an Skills, Hooks, Skripten oder Template braucht eine Version
  über dem gepushten Stand in `plugin.json` und einen Eintrag in
  `plugins/coding-kit/CHANGELOG.md` (Template-Änderungen im Abschnitt `### Template`, den
  `/update-conventions` Projekten zeigt); `just version-rule` prüft das vor jedem Commit
  und in der CI.
- Releases: Jede Version ab 1.0.0 steht als Git-Tag `vX.Y.Z` und GitHub-Release mit
  ihrem CHANGELOG-Abschnitt auf der Repo-Seite; den Ablauf beschreibt die
  [CLAUDE.md](CLAUDE.md) (Konventionen). Das Release legt nach dem Push des Tags der
  Workflow `release.yml` an; von Hand geht dasselbe mit `just publish-release vX.Y.Z`.
- Skills und Template testen: `claude --plugin-dir plugins/coding-kit` — eine normale
  Session im Repo läuft mit dem installierten Plugin, nicht mit dem Arbeitsstand.
- `just setup` installiert die Git-Hooks (gitleaks, Validator, Versionsregel, die
  Skript-Tests). `just check` muss vor jedem Commit grün sein. Hook und `just check`
  lassen nur die Gruppen der Skript-Tests laufen, die eine Änderung betrifft — etwa nur
  die Installer-Fälle, wenn sich allein `install.sh` ändert; Änderungen an
  `template-sync.sh`, Template, globalen Regeln oder der Test-Harness lassen alle laufen.
  Die Zuordnung steht in `scripts/script-tests.sh`, `--list` zeigt die Auswahl;
  `sh tests/template-sync/run.sh GRUPPE…` startet einzelne Gruppen von Hand.
  `just check-all` prüft immer alles und ist das Gate der CI.
- Die Skript-Tests laufen parallel: je Gruppe und Shell ein Job, so viele gleichzeitig
  wie der Rechner Kerne hat, minus einen. Je fertigem Job erscheint eine Zeile mit Stand,
  Fehler stehen gesammelt am Ende. `TEST_JOBS=1` lässt sie nacheinander laufen,
  `sh tests/template-sync/run.sh --plan` zeigt die Jobs, ohne zu testen.
- Für Arbeit an den Skripten mawk und gawk installieren (`brew install mawk gawk`): Die
  Skript-Tests laufen dann zusätzlich mit ihnen. mawk ist das Standard-awk auf Debian und
  Ubuntu, gawk auf Fedora und Arch, und das macOS-awk nimmt mehr hin als beide. Für ein
  Release sind beide Pflicht (Release-Ablauf der [CLAUDE.md](CLAUDE.md)); sonst bleiben
  sie lokale Werkzeuge (GPL), nicht Teil der Toolchain.
- Aufgaben laufen als F-Nummern in `features/` — das Kit nutzt seine eigenen Skills
  (Dogfooding). `just features-index` erzeugt die Tabelle in `features/INDEX.md`; das
  Skript kommt aus dem Template (`plugins/coding-kit/template/core/scripts/`).

## Lizenz

Apache-2.0 — siehe [LICENSE](LICENSE).
