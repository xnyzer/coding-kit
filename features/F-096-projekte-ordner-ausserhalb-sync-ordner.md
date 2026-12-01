---
id: F-096
title: Projekte-Ordner außerhalb synchronisierter Ordner vorschlagen
type: feature
status: DONE
size: M
created: 2026-11-23
done: 2026-12-01
depends-on:
superseded-by:
---

# F-096 — Projekte-Ordner außerhalb synchronisierter Ordner vorschlagen

## Erfassung

**Problem:** Der Installer schlägt als Projekte-Ordner `~/Documents/Coding-Projects`
vor. Unter Windows ist der Dokumente-Ordner oft auf OneDrive umgeleitet, und ein leeres
`~/Documents` daneben führt den Vorschlag zusätzlich in die Irre; unter macOS
synchronisiert iCloud mit „Schreibtisch & Dokumente“ denselben Ort. Git-Repos in einem
Sync-Ordner führen leicht zu Konflikten, Sperren und kaputten `.git`-Ordnern.

**Ziel:** Als Nutzer möchte ich, dass das Kit einen Projekte-Ordner außerhalb
synchronisierter Ordner vorschlägt und mich warnt, wenn mein gewählter Ordner in einem
liegt, damit meine Repos nicht vom Sync-Dienst beschädigt werden.

**Lösungsskizze:**
- Erkennen, ob ein Ordner unter einem Sync-Dienst liegt: OneDrive (Umgebungsvariablen
  `OneDrive`, umgeleiteter Dokumente-Ordner), iCloud Drive, ggf. Dropbox — wie das je
  Plattform zuverlässig geht, ist zu prüfen.
- Im Installer dann einen Ort außerhalb vorschlagen, etwa direkt im Home-Ordner.
- Eine bestehende Personal-Config mit einem Projekte-Ordner im Sync-Ordner melden
  (Installer, `update-conventions global`) — nur Hinweis, nichts verschieben.

**Abhängigkeiten:** keine; berührt dieselbe Stelle im Installer wie F-067
(`default_projects_dir`).

## Spezifikation

### Abnahmekriterien

- [x] AC-1 — Gegeben ein Rechner ohne Personal-Config, wenn der Installer nach dem
  Projekte-Ordner fragt, dann schlägt er auf jeder Plattform `~/Coding-Projects` vor
  (unter Windows in der Form `C:/…`) — auch wenn es `~/Documents` oder einen
  xdg-Dokumente-Ordner gibt.
  — belegt: Testgruppe install, Fälle `ready` (`~/Coding-Projects` trotz `Documents`)
  und `win-config` (`X:/test-home/Coding-Projects`)
- [x] AC-2 — Gegeben ein Pfad unter einem Sync-Ordner — OneDrive laut einer der
  Umgebungsvariablen `OneDrive`, `OneDriveConsumer`, `OneDriveCommercial`, oder
  `~/Dropbox` —, wenn `template-sync.sh synced-folder PFAD` ihn prüft, dann meldet es den
  Dienst und den Sync-Ordner; ein Pfad außerhalb, auch der Home-Ordner über dem
  Sync-Ordner, ergibt „nicht synchronisiert“. Pfade in den Formen `C:/…`, `C:\…` und
  `/c/…` gelten als gleich, Laufwerkspfade ohne Rücksicht auf Groß- und Kleinschreibung.
  — belegt: Testgruppe `synced`, 27 Fälle je Shell (drei Pfadformen, beliebige
  Schreibweise, drei OneDrive-Variablen, Dropbox, Nachbarordner, Home-Ordner darüber)
- [x] AC-3 — Gegeben eine Antwort des Installers, die in einem Sync-Ordner liegt, wenn er
  sie prüft, dann warnt er mit dem Dienst und fragt „Trotzdem verwenden?“ mit Vorgabe
  Nein; bei Nein fragt er den Ordner neu, bei Ja gilt er. Ein Ordner außerhalb geht ohne
  Rückfrage durch.
  — belegt: Testgruppe install, Fälle `synced-no`, `synced-yes` und `ready` (lokaler
  Ordner ohne Rückfrage)
- [x] AC-4 — Gegeben eine bestehende Personal-Config, deren `CODING_KIT_PROJECTS_DIR` in
  einem Sync-Ordner liegt, wenn der Installer läuft oder `/coding-kit:update-conventions
  global` (auch im Modus `status`), dann erscheint ein Hinweis mit Dienst und Ordner und
  dem Satz, dass nichts verschoben wird; die Config bleibt unverändert. Liegt der Ordner
  außerhalb oder fehlt der Schlüssel, erscheint kein Hinweis.
  — belegt: Testgruppe install, Fälle `exists-synced` und `exists`; update-conventions
  G1; `synced-folder --config` auf dem Windows-Rechner (`synced` im echten OneDrive,
  `local` für die eigene Config, `none` für eine leere)
- [x] AC-5 — Gegeben ein Mac, wenn ein Pfad unter `~/Library/Mobile Documents` (iCloud
  Drive) oder `~/Library/CloudStorage` geprüft wird, dann meldet `synced-folder` ihn als
  synchronisiert. Ein Pfad unter `~/Documents` bzw. `~/Desktop` gilt genau dann als
  synchronisiert, wenn macOS diesen Ordner als Cloud-Ordner meldet (`isUbiquitousItem`).
  Belegt mit echten Ordnern und ausgeschaltetem „Schreibtisch & Dokumente“; „an“ ist nur
  mit einer Attrappe belegt.
  — belegt: Testgruppe `synced` (Fälle „macOS“, „Linux“ und „MINGW64“); auf dem Mac
  (macOS 26) unter dash und bash: ein Pfad in iCloud Drive und einer in einem echten
  Ordner unter `CloudStorage` sind `synced`, `~/Documents` und `~/Desktop` mit „aus“
  `local`
- [x] AC-6 — Gegeben ein solcher Treffer, wenn Installer oder
  `/coding-kit:update-conventions global` darauf hinweist, dann nennt der Hinweis iCloud
  Drive, einen Cloud-Speicher oder den Sync von „Schreibtisch & Dokumente“ (meist
  iCloud); ein lokaler Ordner ergibt keinen Hinweis.
  — belegt: Testgruppe install (Fälle `mac-icloud`, `mac-storage`, `mac-docs`,
  `mac-local`, `exists-mac`); der Befehl aus G1 mit Test-Configs auf dem Mac (`icloud`
  und `local`), der Text von G1 im Review

### Randfälle

- EC-1 — Die OneDrive-Variablen fehlen oder sind leer → keine OneDrive-Erkennung, kein
  Fehler.
- EC-2 — Der Pfad ist der Sync-Ordner selbst oder endet mit `/` → synchronisiert.
- EC-3 — Ein Nachbar mit gleichem Anfang (`…/OneDrive-Backup`, `…/Dropbox2`) → nicht
  synchronisiert.
- EC-4 — Sync-Ordner mit Leerzeichen und Strich, etwa `OneDrive - Firma` → richtig
  erkannt, nichts im Pfad wird von der Shell ausgewertet.
- EC-5 — Installer ohne Terminal (Vorgaben) → der Vorschlag liegt außerhalb, keine
  Rückfrage; wird nach einem Nein neu gefragt, ist die Vorgabe wieder
  `~/Coding-Projects`.
- EC-6 — `osascript` fehlt, scheitert oder antwortet nicht mit `true` → `~/Documents` und
  `~/Desktop` gelten als lokal, ohne Fehlermeldung.
- EC-7 — Der Projekte-Ordner existiert noch nicht → geprüft wird der vorhandene Ordner
  `~/Documents` bzw. `~/Desktop`.
- EC-8 — Andere Groß- und Kleinschreibung auf dem Mac (`~/documents/…`) → wie
  `~/Documents`; das Dateisystem unterscheidet sie in der Voreinstellung nicht.

### Nicht-Ziele

- Bestehende Projekte verschieben oder die Personal-Config umschreiben — nur Hinweise.
- Das Google-Drive-Laufwerk unter Windows (`G:`), Netzlaufwerke, symbolische Links
  auflösen.
- Weitere Sync-Clients unter Linux außer `~/Dropbox`.
- Eine Prüfung je Projekt in `/coding-kit:new-project`; die Config-Prüfung deckt den
  Ordner ab.
- Auf dem Mac den genauen Dienst hinter `~/Library/CloudStorage`, `~/Documents` oder
  `~/Desktop` bestimmen oder Sync-Einstellungen ändern.

### Tests

- AC-1, AC-3, EC-5: Fälle in der Testgruppe install — Vorschlag ohne Config (auch mit
  `~/Documents`), Antwort in einem Test-OneDrive mit Nein, dann Ja.
- AC-2, EC-1–EC-4: neue Testgruppe `synced` für `synced-folder` mit gesetzten und leeren
  Umgebungsvariablen und den drei Pfadformen.
- AC-4: Fälle für `synced-folder --config` (Schlüssel im Sync-Ordner, außerhalb,
  fehlend) und ein Installer-Fall mit bestehender Config; manuell
  `/coding-kit:update-conventions global status` mit einer Config im Test-OneDrive.
- AC-5, EC-6–EC-8: Testgruppe `synced` mit Attrappen für `uname` und `osascript`, damit
  die Einstellung des Rechners nie mitspielt, auch mit Nachbarordnern; manuell auf dem
  Mac mit echten Ordnern in iCloud Drive und `CloudStorage` und mit „aus“.
- AC-6: Testgruppe install mit Treffer und lokalem Ordner; für update-conventions der
  Befehl aus G1 mit einer Test-Config, den Text von G1 prüft das Review.

### Einbettung

- Berührt: `install.sh` (Vorschlag, Rückfrage, Hinweis bei bestehender Config),
  `plugins/coding-kit/scripts/template-sync.sh` (neuer Befehl `synced-folder`),
  `/coding-kit:update-conventions` Teil G (Hinweis), README (Beispiele mit
  `$HOME/Documents/Coding-Projects`, Hinweis zu Sync-Ordnern), Tests.
- Plugin-Inhalt (Skript und Skill): neue Version und CHANGELOG-Eintrag; kein
  Template-Inhalt.
- Eine Änderung an `template-sync.sh` startet im Hook alle Testgruppen; der Beleg für
  F-098 AC-7 (Commit nur an `install.sh`) kommt deshalb nicht aus F-096a.
- F-096c: Skript, Installer, Skill, README und Tests; der CHANGELOG-Eintrag kommt unter
  3.9.0, solange die Version nicht gepusht ist.
- Kein Widerspruch zu Zielen oder Nicht-Zielen; der Installer bleibt der einzige, der
  die Personal-Config anlegt.

### Entscheidungen

- 2026-11-25 — Vorschlag `~/Coding-Projects` auf allen Plattformen statt des
  Dokumente-Ordners: liegt praktisch nie in einem Sync-Ordner und braucht keine
  Erkennung. Vom Nutzer gewählt.
- 2026-11-25 — Erkannt werden die üblichen Dienste: OneDrive unter Windows, iCloud Drive
  samt „Schreibtisch & Dokumente“ und `~/Library/CloudStorage` auf dem Mac, `~/Dropbox`
  überall. Vom Nutzer gewählt.
- 2026-11-25 — Im Installer warnen und nachfragen statt nur warnen oder ablehnen: Wer
  bewusst so arbeitet, kann es. Vom Nutzer gewählt.
- 2026-11-25 — Die Erkennung steht als Befehl in `template-sync.sh`, den Installer und
  update-conventions teilen — eine Stelle mit Tests statt zweier Kopien.
- 2026-11-25 — Die Mac-Erkennung ist ein eigener Substep auf dem Mac; F-096 bleibt bis
  dahin `IN-PROGRESS`. Vom Nutzer gewählt.
- 2026-12-01 — „Schreibtisch & Dokumente“ erkennt `isUbiquitousItem` über `osascript`.
  Verworfen: die Finder-Einstellung (gemeldeter Fehler trotz laufendem Sync), Verweise
  in iCloud Drive (der für `Desktop` fehlt bei leerem Ordner) und eine Warnung für jeden
  Ordner unter `~/Documents` (Fehlalarme). Der Dienst bleibt offen, weil ab macOS 15
  auch andere Anbieter diese Ordner synchronisieren können.
- 2026-12-01 — „An“ wird nicht mit der echten Einstellung belegt: Das Einschalten lädt
  alle Projekte hoch, nach dem Ausschalten bleiben sie in iCloud und die lokalen Ordner
  sind leer. Verworfen: ein Testkonto mit eigenem Apple-Account (zu aufwendig für einen
  Hinweis). Vom Nutzer gewählt.
- Alternative verworfen: Dokumente-Ordner behalten und nur bei Sync ausweichen — der
  Vorschlag hinge an einer Erkennung, die auf dem Mac unsicher ist.

### Offene Fragen

- [x] [CLARIFY] Woran sich „Schreibtisch & Dokumente“ auf dem Mac erkennen lässt —
  geklärt 2026-12-01: über `isUbiquitousItem`, „an“ nicht real geprüft (siehe
  Entscheidungen).

## Plan

**Größe:** M — sechs bis acht Dateien (`install.sh`, `template-sync.sh`,
update-conventions, README, CHANGELOG und `plugin.json`, Tests der Gruppe install und
eine neue Gruppe `synced`), eine offene Frage (Mac-Erkennung), keine Migration.

**Ansatz:** `template-sync.sh synced-folder PFAD` vergleicht einen Pfad mit einer Liste
von Sync-Ordnern: die Werte von `OneDrive`, `OneDriveConsumer`, `OneDriveCommercial`
und `$HOME/Dropbox` (F-096a), dazu die Mac-Orte (F-096c). Beide Seiten werden vorher
vereinheitlicht — `\` → `/`, `/c/…` → `C:/…`, ohne `/` am Ende, Laufwerkspfade ohne
Rücksicht auf Groß- und Kleinschreibung. Ein Treffer ist Gleichheit oder der Sync-Ordner
plus `/` als Anfang. Ausgabe eine Zeile `synced<TAB>DIENST<TAB>ORDNER` oder `local`,
Exit 0. `synced-folder --config DATEI` liest `CODING_KIT_PROJECTS_DIR` mit dem
vorhandenen Parser (`load_env`), ohne die Datei auszuführen, und gibt ohne Schlüssel
`none` aus. Installer und Skill werten nur diese Zeile aus.

Verworfen: die Erkennung im Installer und als Anweisung im Skill — zwei Kopien, die
Fassung im Skill nicht testbar.

### F-096a — Erkennung und Installer

- `template-sync.sh`: Befehl `synced-folder` (OneDrive, Dropbox), Hilfe und
  Kopfkommentar.
- `install.sh`: `default_projects_dir` liefert `$HOME/Coding-Projects`, die Logik mit
  `~/Documents` und `xdg-user-dir` entfällt. Nach der Antwort `synced-folder`; bei
  `synced` Warnung und „Trotzdem verwenden?“ mit Vorgabe Nein, bei Nein neu fragen. Bei
  bestehender Config ein Hinweis aus `synced-folder --config`.
- Tests: neue Gruppe `synced`; in install Vorschlag, Rückfrage Nein/Ja und bestehende
  Config, die xdg-Fälle angepasst.
- README: Beispiele mit `$HOME/Coding-Projects`, ein Satz zu Sync-Ordnern.
- Version 3.8.4 mit CHANGELOG-Eintrag (3.8.3 ist gepusht).
- Erfüllt AC-1, AC-2, AC-3, den Installer-Teil von AC-4, EC-1–EC-5.

### F-096b — Hinweis in update-conventions global

- Teil G, G1: `synced-folder --config <config>/coding-kit.env`; bei `synced` ein
  Hinweis im Bericht, auch im Modus `status`; nichts schreiben.
- CHANGELOG-Eintrag für den Skill unter 3.8.4, solange sie nicht gepusht ist.
- Manuell: `global status` mit einer Test-Config im Test-OneDrive.
- Erfüllt AC-4.

### F-096c — Mac-Erkennung (auf dem Mac)

- `template-sync.sh`: Nur auf dem Mac (`uname -s` ist `Darwin`) prüft `synced-folder`
  zusätzlich `~/Library/Mobile Documents` (`icloud`) und `~/Library/CloudStorage`
  (`cloudstorage`) über den Pfad. Liegt der Pfad unter `~/Documents` oder `~/Desktop`,
  fragt es macOS über `osascript` nach diesem Ordner; nur `true` zählt
  (`desktop-documents`). Der Ordner geht als Argument hinein, nie als Teil des
  Skripttexts. Auf dem Mac gilt der Vergleich ohne Rücksicht auf Groß- und
  Kleinschreibung. Dazu Hilfe und Kopfkommentar.
- `install.sh`: verständliche Namen für die drei neuen Dienste in Rückfrage und Hinweis,
  Kopfkommentar.
- `/coding-kit:update-conventions` G1 nennt dieselben Dienste (Änderung über
  `/add-skill`).
- README (Installer und Skill-Tabelle) und CHANGELOG unter 3.9.0.
- Tests: in `synced` die Antworten `true` und `false`, Fehler und fehlendes `osascript`,
  Nachbarordner, ein noch nicht vorhandener Projekte-Ordner, andere Schreibweise und
  dass außerhalb des Macs nichts gefragt wird; in install je neuem Dienst ein Treffer,
  ein lokaler Ordner und der Hinweis bei bestehender Config.
- Manuell auf dem Mac: echte Ordner in iCloud Drive und `CloudStorage`, `~/Documents`
  mit „aus“ und `synced-folder --config` mit einer Test-Config.
- `osascript` gehört zu macOS, es kommt keine Dependency dazu.
- Erfüllt AC-5, AC-6, EC-6–EC-8.

**Erkennung (Standards und Module):** entfällt — keine neue Sprache, kein Framework,
keine Dependency. Keine neue Config; die OneDrive-Variablen werden nur gelesen.

## Verlauf

### F-096a — fertig 2026-11-25

- **Umgesetzt:** `template-sync.sh synced-folder PFAD` bzw. `--config DATEI` vergleicht
  einen Pfad mit den Sync-Ordnern aus `OneDrive`, `OneDriveConsumer`,
  `OneDriveCommercial` und `~/Dropbox` (nur wenn es ihn gibt), beide Seiten
  vereinheitlicht (`sync_form`); Ausgabe `synced`, `local` oder `none`. `--config` liest
  `CODING_KIT_PROJECTS_DIR` mit `load_env`, ohne die Datei auszuführen. `install.sh`
  schlägt `~/Coding-Projects` vor (die Logik mit `~/Documents` und `xdg-user-dir`
  entfällt), fragt vor einem Ordner in einem Sync-Ordner „Trotzdem verwenden?“ und
  weist bei bestehender Config auf einen solchen Ordner hin. Neue Testgruppe `synced`,
  neue Fälle in install, README, Version 3.8.4.
- **Entscheidungen:** keine über die Spezifikation hinaus.
- **Abweichung vom Plan:**
  - Liegt schon die Vorgabe in einem Sync-Ordner (der Home-Ordner selbst in OneDrive)
    und ist die Eingabe zu Ende, bricht der Installer ab, statt endlos neu zu fragen;
    dafür meldet `ask_value` das Ende der Eingabe (`ANSWER_AT_END`).
  - `--config` liest `~`, `$HOME` und `${HOME}` am Anfang als Home-Ordner, weil die
    README die Config von Hand mit `$HOME` zeigt.
  - Die Testpfade heißen `C:/Profiles/u/…`: Die Privacy-Prüfung meldet `/Users/<name>`
    als lokalen Pfad.
- **Messung:** install 376 Checks in 975 s (zwei Jobs parallel), synced 54 Checks.
- **Funde:** keine; das unabhängige Review fand nichts.

### F-096b — fertig 2026-11-25

- **Umgesetzt:** `/coding-kit:update-conventions` Teil G, G1 ruft `template-sync.sh
  synced-folder --config <config>/coding-kit.env` auf; bei `synced` steht ein Hinweis
  mit Dienst und Ordner im Bericht (auch im Modus `status`), samt dem Satz, dass das Kit
  nichts verschiebt. CHANGELOG unter 3.8.4, README-Zeile des Skills.
- **Entscheidungen:**
  - Die Skill-Übersicht in `HOW-TO-CODE-WITH-CLAUDE.md` bleibt unverändert: Sie ist
    Template-Inhalt und ginge in alle Projekte, für einen Hinweis ohne eigene Aktion.
  - Der Hinweis erscheint in jedem Lauf von Teil G, nicht nur mit `global`, weil G1
    dort immer läuft.
- **Abweichung vom Plan:** Einen ganzen Lauf des Skills gab es nicht (die Session läuft
  mit dem installierten Plugin); belegt ist der Befehl, den G1 aufruft, auf dem
  Windows-Rechner mit dem echten OneDrive.
- **Funde:** Das unabhängige Review fand, dass der Satz „nichts wird verschoben“ als
  Anweisung an den Skill statt als Teil des Hinweises stand; behoben.

### F-096c — fertig 2026-12-01

- **Umgesetzt:** `template-sync.sh synced-folder` prüft auf dem Mac zusätzlich iCloud
  Drive (`icloud`) und `~/Library/CloudStorage` (`cloudstorage`) über den Pfad. Liegt der
  Pfad unter `~/Documents` oder `~/Desktop`, fragt `mac_in_cloud` macOS über `osascript`
  nach diesem Ordner (`isUbiquitousItem`); nur `true` zählt (`desktop-documents`). Der
  Vergleich ignoriert dort Groß- und Kleinschreibung. `install.sh` nennt die Dienste mit
  verständlichen Namen, G1 von update-conventions gibt dieselben Namen vor. README,
  CHANGELOG unter 3.9.0, neue Fälle in `synced` und install.
- **Entscheidungen:** Bei `CloudStorage` steht der gemeinsame Ordner in der Ausgabe,
  nicht der Ordner des Dienstes: Dessen Name enthält oft eine E-Mail-Adresse.
- **Abweichung vom Plan:** keine.
- **Prüfung der Tests:** Zehn absichtliche Fehler in einer Kopie des Skripts (etwa ohne
  Mac-Prüfung, jede Antwort zählt, Nachbarordner treffen) ließen die Gruppe `synced`
  jeweils scheitern.
- **Funde:**
  - Das unabhängige Review fand zwei unklare Stellen, beide behoben: In G1 stand eine
    Anweisung an den Skill mitten im Hinweistext, und der Kommentar zu `SYNC_NAME` sagte
    nicht, dass der Text auf „liegt in“ folgt.
  - Für F-093: Der Privacy-Lint des Templates meldet auch den Benutzer in
    HTTPS-Klon-Adressen von Azure DevOps als E-Mail. Der Validator des Kits erlaubt ihn
    über eine zweite Liste (`ALLOWED_URL_USER_HOSTS`), die in der Skizze von F-093 fehlt.
