---
id: F-080
title: Stop-Hook nach Art der Änderung und eigene Doku-Commits der Skills
type: fix
status: DONE
size: M
created: 2026-11-22
done: 2026-12-02
depends-on:
superseded-by:
---

# F-080 — Stop-Hook nach Art der Änderung und eigene Doku-Commits der Skills

## Erfassung

**Problem:** Der Stop-Hook verlangt `/step-done`, sobald der Arbeitsbaum ungesicherte
Änderungen hat. Das passiert auch direkt nach `/add-feature`, das ausdrücklich „nicht
committen“ sagt, und mitten in update-conventions, bevor dessen Commit-Frage kommt. In vier
von fünf Migrationen musste Claude den Hinweis zurückstellen.

**Ziel:**
- **Ist:** Der Hook prüft nur, ob es ungesicherte Änderungen gibt. Eine neue
  BACKLOG-Datei bleibt bis zum nächsten step-done liegen und landet dann im Commit eines
  fremden Features.
- **Soll:** In diesen Fällen gibt der Hook einen passenden Hinweis oder schweigt, und eine
  Erfassung kann einen eigenen Doku-Commit bekommen.
- **Reproduzieren:** `/add-feature` ausführen, dann die Sitzung anhalten.

**Lösungsskizze:**
- Der Hook ordnet die offenen Änderungen ein: nur `features/` → Notiz „als Doku-Commit
  sichern oder liegen lassen“; ein Abgleich (Stempel, Snapshot oder Sitzungsmarke von
  update-conventions) → Notiz „die Commit-Frage kommt am Ende“; sonst der Hinweis auf
  step-done. Die Notizen blockieren nicht.
- Er schweigt, solange Claude auf Hintergrundaufgaben wartet, und mahnt denselben Stand
  nur einmal an.
- add-feature und prep-step bieten einen eigenen Doku-Commit an, nur nach Rückfrage;
  step-done nennt fremde Feature-Dateien vor seinem Commit. Das Kit macht es in seiner
  eigenen Historie schon so.

**Abhängigkeiten:** keine. F-027 betrifft denselben Hook, aber den Interpreter unter
Windows, nicht diese Logik.

**Noch zu analysieren:**
- Auch unter Windows bestätigt (2026-11-23): Der Hook blockierte nach jeder Antwort,
  während prep-step und add-feature auf Freigaben warteten und während step-done auf
  Prüfungen im Hintergrund wartete — dort mit offenem Code eines laufenden Abschlusses,
  ein Fall, den die Lösungsskizze noch nicht abdeckt. Abgedeckt durch R1 und R5 der
  Spezifikation.

## Spezifikation

Grundlage ist der Code-Stand vom 2026-12-02 (nach F-081) und die Hooks-Referenz von Claude
Code vom selben Tag:
- Der Hook (`hooks/stop-reminder.sh`) blockiert bei jeder offenen Änderung und verlangt
  step-done; welche Dateien sich geändert haben und worauf Claude gerade wartet, spielt
  keine Rolle.
- Claude Code gibt dem Stop-Hook `session_id` und die Liste `background_tasks` mit; sie
  ist leer, wenn nichts im Hintergrund läuft. Neben `decision: block` kennt jeder Hook
  `systemMessage`, eine Meldung an den Nutzer. Ob sie beim Stop-Hook ohne Blockieren
  erscheint, sagt die Referenz nicht ausdrücklich. Skill-Texte bekommen die Sitzungs-ID
  über `${CLAUDE_SESSION_ID}`.
- update-conventions ändert Snapshot und Stempel erst in A2 Schritt 9 und 11; die meisten
  Rückfragen kommen davor, in den Schritten 5 bis 8.
- add-feature sagt „nicht committen“, prep-step sagt nichts dazu. Das Kit committet
  Erfassungen und Pläne von Hand als eigene Doku-Commits.
- Die Bedingung „kein Feature IN-PROGRESS“ aus der Lösungsskizze trennt die Fälle nicht:
  Eine Erfassung während eines laufenden Features bleibt eine Erfassung.

### Regeln

**R1 — Hintergrund.** Ist `background_tasks` nicht leer, schweigt der Hook: Claude wartet
auf eigene Arbeit, wird geweckt, wenn sie fertig ist, und der nächste Stopp prüft neu.
Fehlt das Feld, gilt es als leer.

**R2 — Art der Änderungen.** Der Hook ordnet die offenen Änderungen einer von drei Arten
zu, in dieser Reihenfolge:
- **Abgleich:** `.claude/template-version` oder etwas unter `.claude/template-base/` ist
  geändert, oder eine gültige Sitzungsmarke liegt vor (R4).
- **Doku:** Alle Änderungen liegen unter `features/` — eine Erfassung, ein Plan, eine
  Verbuchung ohne Commit.
- **Arbeit:** alles andere.

**R3 — Ausgabe je Art.** Arbeit: blockieren mit dem Hinweis auf step-done wie bisher.
Abgleich und Doku: nicht blockieren — Claude hält an, der Nutzer sieht eine Notiz
(`systemMessage`, englisch wie jede Hook-Ausgabe, beginnend mit `[coding-kit]`):
- Abgleich: Die Commit-Frage kommt am Ende von update-conventions.
- Doku: als Doku-Commit sichern oder liegen lassen; step-done ist dafür nicht nötig.

**R4 — Sitzungsmarke.** `stop-reminder.sh mark-sync <projekt> <sitzungs-id>` legt im
Git-Verzeichnis des Projekts eine Marke mit der Sitzungs-ID und dem aktuellen Commit ab;
`stop-reminder.sh clear-sync <projekt>` entfernt sie. Gültig ist sie nur, solange die
Sitzungs-ID der des Stopps gleicht und kein neuer Commit dazugekommen ist.
update-conventions setzt sie je Projekt vor dem ersten Schreiben und entfernt sie am Ende
des Laufs, auch bei Abbruch.
- Gültig: Marke dieser Sitzung, seitdem kein Commit → Abgleich.
- Ungültig: Marke einer anderen Sitzung (ein abgebrochener Lauf von gestern), Marke von
  vor dem Commit des Abgleichs. Eine leere oder nicht eingesetzte Sitzungs-ID lehnt
  `mark-sync` ab.

**R5 — Einmal je Stand.** Nach einer Ausgabe merkt sich der Hook im Git-Verzeichnis einen
Fingerabdruck: Art, geänderte Pfade, Inhalt der Änderungen an versionierten Dateien und
Inhalt der neuen Dateien. Ist er beim nächsten Stopp gleich, schweigt der Hook.
- Schweigt: Claude wartet auf eine Freigabe, nichts hat sich geändert.
- Gibt wieder aus: eine Datei mehr oder weniger, ein geänderter Inhalt — auch in einer
  neuen, noch nicht versionierten Datei —, eine andere Art.
- Kann er sich den Stand nicht merken (Git-Verzeichnis nicht beschreibbar), gibt er wie
  bisher bei jedem Stopp aus.

**R6 — Doku-Commits der Skills.**
- add-feature bietet nach dem Schreiben einen eigenen Commit an (z. B.
  `docs: add F-NNN to the backlog`), prep-step nach Spezifikation und Plan
  (`docs: specify and plan F-NNN`); Prosa in der Commit-Sprache des Projekts. Der Commit
  umfasst nur die Dateien, die der Skill geschrieben hat (Feature-Datei,
  `features/INDEX.md`); andere offene Änderungen bleiben draußen. Waren diese Dateien
  schon vorher ungesichert geändert, sagt das der Vorschlag — der Commit nähme die
  früheren Änderungen mit. Vor dem Commit: Checks grün (`just check`, falls vorhanden),
  Commit-Adresse und Co-Authored-By wie step-done § 5a und § 5b. Nur nach Rückfrage, nie
  Push.
- step-done nennt in seiner Vorschau Feature-Dateien einer anderen Nummer, die ungesichert
  im Arbeitsbaum liegen, und fragt: eigener Doku-Commit davor (mit den Änderungen an
  `features/INDEX.md`, die bis dahin vorliegen) oder mitnehmen.

### Abnahmekriterien

- [x] AC-1 — Gegeben ein Kit-Projekt mit offener Code-Änderung, wenn der Stopp eine nicht
  leere Liste `background_tasks` mitbringt, dann gibt der Hook nichts aus. Negativ: Mit
  leerer Liste und ohne das Feld blockiert er mit dem Hinweis auf step-done. — belegt:
  Fälle zu Hintergrundaufgaben in `tests/template-sync/hook.sh` (laufende Aufgabe,
  Eingabe über mehrere Zeilen, der Feldname in Claudes Nachricht, Eingabe ohne das
  Feld), Gruppe `hook` grün; Gegenproben im Verlauf F-080a.
- [x] AC-2 — Gegeben offene Änderungen nur unter `features/`, wenn der Hook läuft, dann
  blockiert er nicht und gibt die Doku-Notiz aus; gegeben eine Änderung an
  `.claude/template-version` oder unter `.claude/template-base/`, dann die
  Abgleich-Notiz, auch wenn `features/` mitgeändert ist. Negativ: Kommt zu Änderungen
  unter `features/` eine Datei außerhalb dazu, blockiert er mit dem Hinweis auf
  step-done. — belegt: Fälle zur Art in `tests/template-sync/hook.sh` (nur
  Feature-Dateien, auch mit Leerzeichen und Umlauten im Namen und umbenannt;
  Verschiebung nach `features/`; gemischt; Stempel mit Feature-Dateien und Code; neue
  Datei im Snapshot), Gruppe `hook` grün; Gegenproben im Verlauf F-080a.
- [x] AC-3 — Gegeben eine gültige Marke (R4) und eine offene Code-Änderung, wenn der Hook
  läuft, dann gibt er die Abgleich-Notiz aus. Negativ: Mit einer Marke einer anderen
  Sitzung, einer Marke von vor dem letzten Commit oder nach `clear-sync` blockiert er;
  `mark-sync` mit leerer Sitzungs-ID endet mit Fehler und legt keine Marke an. — belegt:
  Fälle zur Marke in `tests/template-sync/hook.sh` (gleiche und andere Sitzung, Eingabe
  ohne Sitzung, Commit nach dem Setzen, `clear-sync`, leere, nicht eingesetzte und
  fehlende ID, außerhalb eines Repos), Gruppe `hook` grün; Gegenproben im Verlauf
  F-080a.
- [x] AC-4 — Gegeben ein Stopp mit Ausgabe, wenn der nächste Stopp denselben Stand findet,
  dann schweigt der Hook; nach einer neuen Datei, einer Inhaltsänderung an einer neuen
  oder versionierten Datei, einer gelöschten Datei oder einer neuen Marke gibt er wieder
  aus. Negativ: Ein Stopp mit `stop_hook_active` gibt nie etwas aus. — belegt: Fälle zu
  „einmal je Stand“ in `tests/template-sync/hook.sh` (gleicher Stand, geänderte
  versionierte und neue Datei, entfernte neue und gelöschte versionierte Datei, neue
  Marke, Inhalt hinter einem eingebetteten Repo) und zu `stop_hook_active`, Gruppe
  `hook` grün; Gegenproben im Verlauf F-080a.
- [x] AC-5 — Gegeben add-feature bzw. prep-step hat seine Dateien geschrieben, wenn der
  Skill endet, dann bietet er den Doku-Commit aus R6 nur mit diesen Dateien an; step-done
  nennt fremde Feature-Dateien in der Vorschau mit der Frage aus R6; update-conventions
  setzt und entfernt die Marke wie in R4; README, `hooks.json` und die Anleitung des
  Templates beschreiben das neue Verhalten. Negativ: Kein Skill committet ohne Rückfrage
  oder pusht. — belegt: Texte in add-feature § 5, prep-step § 1 und § 7, step-done § 4
  und § 5, update-conventions (Absatz „Sitzungsmarke für den Stop-Hook“), README,
  Template-Anleitung und CHANGELOG 3.11.0 mit `### Template`; eigenes und unabhängiges
  Review (Verlauf F-080b); `just check` grün, `just version-rule --since origin/main` OK.
- [x] AC-6 — Gegeben eine Session mit dem Arbeitsstand
  (`claude --plugin-dir plugins/coding-kit`) in einer Wegwerf-Kopie eines Kit-Projekts,
  wenn nach einer reinen Erfassung angehalten wird, dann zeigt Claude Code die
  Doku-Notiz, ohne dass Claude erneut antwortet; ein Testlauf von `mark-sync` aus dem
  Skill-Text von update-conventions legt eine Marke mit eingesetzter Sitzungs-ID an.
  — belegt: Testläufe A bis D im Print-Modus mit `--include-hook-events` (Verlauf
  F-080b); die Notiz kommt als Hinweis an den Nutzer („Stop says: …“), die interaktive
  Oberfläche ist dabei nicht eigens angesehen.

### Randfälle

- EC-1 — Repo ohne ersten Commit → offene Änderungen zählen wie bisher; Marke und
  Fingerabdruck arbeiten mit „noch kein Commit“.
- EC-2 — Pfade mit Leerzeichen oder Umlauten unter `features/`, eine Umbenennung
  innerhalb von `features/` → Doku. Eine Umbenennung von außerhalb nach `features/` →
  Arbeit.
- EC-3 — `${CLAUDE_SESSION_ID}` wird nicht eingesetzt (ältere Version von Claude Code) →
  `mark-sync` lehnt ab, update-conventions läuft ohne Marke weiter; den Abgleich erkennt
  der Hook dann ab Snapshot und Stempel.
- EC-4 — Worktree (`.git` ist dort eine Datei) → Marke und Fingerabdruck liegen im
  Git-Verzeichnis dieses Worktrees.
- EC-5 — Erfassung mitten in build-step, Code ist offen → add-feature bietet den Commit
  nur mit seinen Dateien an; der Hook mahnt wegen des Codes weiter step-done an.

### Nicht-Ziele

- Kein Raten aus Claudes letzter Nachricht oder dem Verlauf, ob Claude auf eine Antwort
  wartet.
- Keine Marke für step-done, build-step, add-feature und prep-step — deren Wartezeiten
  decken R1 und R5 ab.
- Der Start des Hooks unter Windows bleibt bei F-027.

### Tests

- AC-1 bis AC-4: Fälle in `tests/template-sync/hook.sh` (Gruppe `hook`, unter dash und
  bash).
- AC-5: Review der Skill- und Doku-Texte; `just check-all` und `just version-rule` grün.
- AC-6: manuell, wie im Kriterium beschrieben; Ergebnis im Verlauf.

### Einbettung

- Betroffen: `hooks/stop-reminder.sh`, `hooks/hooks.json` (Beschreibung),
  `tests/template-sync/hook.sh`, die Skills add-feature, prep-step, step-done und
  update-conventions, README (Stop-Hook, Skill-Tabelle),
  `template/core/HOW-TO-CODE-WITH-CLAUDE.md` (Abläufe) und CHANGELOG 3.11.0 mit
  `### Template`.
- Der bestehende Test „features/INDEX.md mit offenen Änderungen blockiert“ fällt jetzt
  unter Doku; er wird auf eine Code-Datei umgestellt, ein neuer Fall prüft die
  Doku-Notiz.
- Der Hook schreibt erstmals etwas: zwei kleine Dateien im Git-Verzeichnis, nie im
  Arbeitsbaum.
- Projekte bekommen Hook und Skills mit dem Plugin-Update, die Anleitung über
  update-conventions; keine Migration. Version 3.11.0 ist noch unveröffentlicht, also
  kein neuer Bump.
- Kein Widerspruch zu Zielen, Nicht-Zielen oder Strukturregeln; F-027 bleibt unberührt.

### Offene Fragen

- [x] [CLARIFY] (nicht blockierend) Zeigt Claude Code die `systemMessage` eines
  Stop-Hooks, der nicht blockiert? Die Referenz nennt das Feld für alle Hooks, für Stop
  aber nicht ausdrücklich. Geprüft wird von Hand in AC-6; erscheint die Notiz nicht, ist
  der Fall still — das ist mit der Entscheidung zur Hinweisform in Kauf genommen.
  — geklärt 2026-12-02: ja, Claude Code gibt sie als Hinweis an den Nutzer aus (Test A
  im Verlauf F-080b).

### Entscheidungen

- 2026-12-02 — Doku-Commits in add-feature, prep-step und step-done, wie empfohlen:
  Erfassung und Plan bekommen ihren eigenen Commit, fremde Feature-Dateien landen nicht
  still im Commit eines Features.
- 2026-12-02 — Notiz ohne Blockieren für Doku und Abgleich, wie empfohlen, statt
  Schweigen oder Blockieren mit anderem Text: Claude muss nicht antworten, der Nutzer
  sieht trotzdem, dass etwas liegt.
- 2026-12-02 — Einmal je Stand, wie empfohlen: Wartezeiten bleiben still. Preis: Ein
  fälschlich zurückgestellter Hinweis kommt erst mit der nächsten Änderung wieder.
- 2026-12-02 — Sitzungsmarke für den Abgleich, wie empfohlen, statt nur Snapshot und
  Stempel: Die meisten Rückfragen kommen vor Schritt 9. Die Bindung an Sitzung und
  Commit verhindert, dass eine liegen gebliebene Marke den Hook dauerhaft dämpft.
- 2026-12-02 — Die Bedingung „kein Feature IN-PROGRESS“ aus der Lösungsskizze entfällt:
  Sie trennt Erfassungen nicht von Arbeit.
- 2026-12-02 — step-done bietet für fremde Feature-Dateien kein „liegen lassen“ an: Die
  Tabelle in `features/INDEX.md` führt die neue Datei schon, und step-done erzeugt sie
  neu. Ohne die Datei wäre der Commit in sich falsch, und `just check` würde in der CI
  rot.

## Plan

**Größe:** M — etwa zehn Dateien und 300 Zeilen (Hook, Tests, vier Skills, README,
Anleitung, CHANGELOG); eine offene Frage zur Anzeige der Notiz; der Hook wirkt in jedem
Kit-Projekt.

**Ansatz:**
- Der Hook bleibt ein POSIX-Skript mit git, grep, sed, tr und xargs; nichts Neues kommt
  dazu.
- Verglichen wird mit dem letzten Commit, ohne Commit mit dem leeren Baum
  (`git hash-object -t tree /dev/null`). So braucht EC-1 keinen eigenen Weg.
- Die geänderten Pfade holt er wie `scripts/script-tests.sh`: `git diff --name-only
  --no-renames` gegen die Basis, dazu gestagte und neue, nicht ignorierte Dateien. Einen
  Pfad, den Git in Anführungszeichen setzt, erkennt er an seinem Anfang (`"features/…`).
- Der Fingerabdruck ist ein `git hash-object --stdin` über die Art, `git status
  --porcelain -z`, den Diff gegen die Basis (binär, ohne externe Diff-Programme) und die
  Hashes der neuen Dateien. Er liegt in `<git-dir>/coding-kit-stop-hook`, die Marke in
  `<git-dir>/coding-kit-sync`; `<git-dir>` liefert `git rev-parse --absolute-git-dir`,
  im Worktree dessen eigenes.
- `session_id` und `background_tasks` liest er mit grep und sed aus der Eingabe ohne
  Zeilenumbrüche. Steht ein Feldname in Claudes Text, ist er dort mit `\"` maskiert und
  passt nicht.
- `mark-sync` und `clear-sync` sind Befehle desselben Skripts, so kennt nur eine Datei
  das Format der Marke. Ohne Argument läuft es als Hook wie bisher. Die Sitzungs-ID darf
  nur Buchstaben, Ziffern, `-`, `_` und `.` enthalten; ein nicht eingesetztes
  `${CLAUDE_SESSION_ID}` fällt damit heraus.
- Der Ablauf des Doku-Commits steht einmal in add-feature § 5; prep-step und step-done
  verweisen darauf, für Adresse und Co-Authored-By auf step-done § 5a und § 5b.
  Committet werden nur die genannten Dateien (`git add` dieser Dateien, dann
  `git commit -- <dateien>`); andere gestagte Änderungen bleiben draußen.
- Verworfen:
  - die Marke als Befehl von `template-sync.sh`, dem Werkzeug der Skills — dann kennten
    zwei Skripte ihr Format;
  - eine Marke für alle Skills — eine vergessene Aufräumung dämpfte den Hook für den Rest
    der Sitzung;
  - den Abgleich nur an Stempel und Snapshot erkennen (siehe Entscheidungen).

### F-080a — Hook

- `hooks/stop-reminder.sh`: R1 bis R5, die Befehle `mark-sync` und `clear-sync`,
  Kopfkommentar mit Befehlen, Ausgaben und Exit-Codes.
- `tests/template-sync/hook.sh`: Fälle zu AC-1 bis AC-4 und zu EC-1 bis EC-4; der
  bisherige Fall mit `features/INDEX.md` wird auf eine Code-Datei umgestellt.
- `hooks/hooks.json` (Beschreibung), README § Stop-Hook, Eintrag in CHANGELOG 3.11.0.
- Erfüllt AC-1 bis AC-4.

### F-080b — Skills und Anleitung

- add-feature § 5: Doku-Commit statt „nicht committen“.
- prep-step § 7 und § 8: Doku-Commit nach dem Schreiben des Plans, dann die Frage nach
  dem Start.
- step-done § 5: fremde Feature-Dateien in der Vorschau, Antwort „eigener Doku-Commit
  davor“ oder „mitnehmen“.
- update-conventions: Marke je Projekt vor dem ersten Schreiben, Aufräumen am Ende des
  Laufs und bei Abbruch; der Modus `status` setzt keine.
- README (Skill-Tabelle), `template/core/HOW-TO-CODE-WITH-CLAUDE.md` (Zeilen und
  Beispieldialoge zu add-feature, prep-step und step-done), CHANGELOG 3.11.0 mit
  `### Template`.
- AC-6 prüfst du von Hand in einer Wegwerf-Kopie mit
  `claude --plugin-dir plugins/coding-kit`; die Session in diesem Repo läuft mit dem
  installierten Plugin 3.9.0. Die Anleitung dazu kommt mit dem Abschluss von F-080b.
- Erfüllt AC-5 und AC-6.

**Erkennung:** keine neuen Frameworks, Sprachen, Toolchains oder Dependencies.
**Neue Config:** keine; je Projekt zwei kleine Dateien im Git-Verzeichnis.

## Verlauf

### F-080a — fertig 2026-12-02

**Umgesetzt:**

- `hooks/stop-reminder.sh`:
  - Verglichen wird mit dem letzten Commit, vor dem ersten Commit mit dem leeren Baum im
    Hash-Format des Projekts. Die offenen Pfade kommen aus `git diff --name-only
    --no-renames` (Arbeitsbaum und Index) und den neuen, nicht ignorierten Dateien.
  - Die Art: Abgleich bei Stempel, Datei im Snapshot oder gültiger Marke; Doku, wenn
    alles unter `features/` liegt, auch in der Form, die git in Anführungszeichen setzt;
    sonst Arbeit. Nur Arbeit blockiert, Abgleich und Doku geben eine `systemMessage`.
  - Still bleibt er bei nicht leerer Liste `background_tasks` und bei einem Fingerabdruck
    wie bei der letzten Ausgabe: ein `git hash-object` über Art, `git status`, den Diff
    gegen die Basis und `cksum` der neuen Dateien, abgelegt in
    `.git/coding-kit-stop-hook`.
  - `mark-sync` schreibt die Marke `.git/coding-kit-sync` („Sitzungs-ID Commit“, `-`
    vor dem ersten Commit), `clear-sync` löscht sie; der Kopf des Skripts beschreibt
    Befehle, Dateien und Exit-Codes.
- `tests/template-sync/hook.sh`: Fälle zu AC-1 bis AC-4 und EC-1 bis EC-4, dazu ein
  schreibgeschütztes Git-Verzeichnis und ein SHA-256-Repo ohne Commit (beide
  übersprungen, wo die Umgebung das nicht hergibt). Der alte Fall mit geänderter
  `features/INDEX.md` prüft jetzt eine Code-Datei.
- Beschreibung in `hooks.json`, README § Stop-Hook, CHANGELOG 3.11.0.
- Belege:
  - Gruppe `hook`: 261 Prüfungen, 0 Fehler; `just check` grün, `just check-all` grün
    (6.735 Prüfungen).
  - Gegenproben in Kopien des Kits, je eine Zeile des Hooks verfälscht: keine Prüfung
    von `background_tasks` und `stop_hook_active`, ohne die eine oder andere Form von
    `features/`, ohne Stempel, Marke ohne Commit- oder Sitzungsvergleich, ohne Prüfung
    der Sitzungs-ID, Fingerabdruck ohne Art, Diff oder neue Dateien, ohne Vergleich mit
    dem letzten Stand, ohne leeren Baum, Eingabe nicht auf eine Zeile gebracht, dazu
    die Rücknahme der drei Review-Korrekturen. Jede macht die Gruppe rot, mit 3 bis 12
    Fehlern.
  - An einem Klon des Kits braucht der Hook 0,3 s; der zweite Stopp mit gleichem Stand
    bleibt still.

**Entscheidungen:**

- Die Pfade gelten relativ zur Wurzel des Arbeitsbaums. Ein Kit-Projekt in einem
  Unterordner eines größeren Repos bleibt deshalb bei „Arbeit“ wie bisher; Monorepos
  regelt F-076.
- Scheitert git beim Auflisten, zählt das als offene Arbeit, nie als Grund zu schweigen.

**Abweichung vom Plan:**

- Die neuen Dateien gehen mit `cksum` statt mit ihrem git-Hash in den Fingerabdruck
  (Befund 1 des Reviews); `cksum` ist POSIX wie die übrigen Werkzeuge.
- Den Satz der README, dass update-conventions die Marke setzt, bringt F-080b.

**Funde:**

- Vorhandener Fehler behoben: In einem Repo ohne Commit blockierte der Hook immer, weil
  `git diff HEAD` dort scheitert; belegt durch die Fälle „no commit yet“.
- Der Test-Helfer `repo` committet jetzt über `tgit`, damit Hooks und Signierung des
  Rechners die Testcommits nicht stören.
- Unabhängiges Review, drei Befunde, alle am Code bestätigt und behoben:
  1. `git hash-object` brach am ersten nicht lesbaren neuen Eintrag ab, etwa einem
     eingebetteten Repo, und ließ alle Dateien danach aus dem Fingerabdruck; eine
     Änderung dort blieb still. Jetzt `cksum`, das weiterläuft; ein Fall prüft es.
  2. Der leere Baum wurde ohne `-C` im Format des Ordners berechnet, in dem der Hook
     läuft; in einem SHA-256-Projekt ohne Commit blockierte er dann auch bei reinen
     Feature-Dateien. Beide `hash-object`-Aufrufe laufen jetzt im Projekt; ein Fall mit
     SHA-256-Repo prüft es.
  3. Zu EC-2 fehlte ein Fall mit Leerzeichen im Namen; ergänzt.
- Offen für F-080b: ob Claude Code die Notiz anzeigt (AC-6).

### F-080b — fertig 2026-12-02

**Umgesetzt:**

- add-feature § 5: Vor dem Schreiben merkt sich der Skill mit
  `git status --porcelain -- features/`, ob seine Dateien schon ungesichert geändert
  sind. Danach bietet er einen eigenen Doku-Commit nur mit diesen Dateien an: nach OK,
  mit grünem `just check`, Commit-Adresse und Body-Ende wie step-done § 5a und § 5b,
  `git add` und `git commit` mit genau diesen Pfaden, ohne Push. Der Abschnitt hält den
  Ablauf für alle Skills.
- prep-step: merkt den Stand in § 1, bevor etwas geschrieben wird; § 7 bietet nach dem
  Plan den Commit `docs: specify and plan F-NNN` an, bei M und L einen für Spezifikation
  und Plan.
- step-done: § 4 sucht ungesicherte Feature-Dateien einer anderen Nummer, § 5 nennt sie
  in der gemeinsamen Frage mit der Wahl „eigener Doku-Commit davor“ oder „mitnehmen“.
- update-conventions: Absatz „Sitzungsmarke für den Stop-Hook“ am Anfang des Ablaufs —
  `mark-sync` mit `${CLAUDE_SESSION_ID}` vor dem ersten Schreiben in ein Projekt (A2 bis
  A6), `clear-sync` am Ende des Laufs und bei Abbruch; scheitert `mark-sync`, geht es
  ohne Marke weiter; `status` und `revise` setzen keine.
- README (Stop-Hook, Skill-Tabelle), `template/core/HOW-TO-CODE-WITH-CLAUDE.md` (Zeilen
  und Beispieldialoge zu add-feature, prep-step und step-done), `docs/skill-authoring.md`
  (Sitzungs-ID im Skill-Text, Doku-Commit), CHANGELOG 3.11.0 mit `### Template`.
- Belege:
  - `just check` mit allen Gruppen grün (6.735 Prüfungen),
    `just version-rule --since origin/main` OK.
  - Testläufe mit `claude -p --plugin-dir plugins/coding-kit --output-format
    stream-json --include-hook-events` in einem Wegwerf-Klon des Kits; das Plugin aus
    dem Arbeitsstand ersetzte das installierte:
    - A: eine Feature-Datei angelegt → der Stop-Hook gibt ohne Blockade die
      Doku-Notiz aus; Claude Code zeigt sie dem Nutzer als „Stop says: …“ (Stufe
      `notice`), Claude antwortet nicht erneut.
    - B: `/coding-kit:update-conventions status` mit vorgegebener Sitzungs-ID → im
      geladenen Skill-Text steht diese ID statt `${CLAUDE_SESSION_ID}`.
    - C: `mark-sync` mit dieser ID, dann in derselben Sitzung eine Code-Datei →
      Abgleich-Notiz statt Blockade.
    - D: nach `clear-sync` eine Änderung an der Code-Datei → Blockade mit dem Hinweis
      auf step-done.
  - Klon und Testsitzung sind danach gelöscht; die Läufe kosteten zusammen etwa
    0,10 USD.

**Entscheidungen:**

- Die Prüfung von Hand für AC-6 hat auf Wunsch des Nutzers Claude übernommen, im
  Print-Modus. Belegt ist das Hinweis-Ereignis, das Claude Code an den Nutzer gibt; die
  interaktive Oberfläche ist dabei nicht eigens angesehen.

**Abweichung vom Plan:**

- AC-6 lief im Print-Modus statt von Hand (siehe Entscheidungen).
- `docs/skill-authoring.md` kam dazu: Die Checkliste von add-skill verlangt, neue Muster
  dort festzuhalten.

**Funde:**

- Offene Frage der Spezifikation geklärt: Die `systemMessage` eines nicht blockierenden
  Stop-Hooks erscheint beim Nutzer (Test A).
- Stolperfalle beim Testen: `claude -p` nimmt nach `--disallowedTools` alle folgenden
  Wörter als Werkzeugnamen; der Prompt muss direkt nach `-p` stehen.
- Unabhängiges Review, drei Befunde, alle am Code bestätigt und behoben:
  1. Der Absatz zur Marke nannte auch `revise`; der Modus endet ohne Commit-Frage, die
     Notiz hätte eine Frage versprochen, die nie kommt. `revise` setzt jetzt keine
     Marke; A3, A5 und A6 münden in A2 mit Commit-Frage, A4 hat einen eigenen
     Commit-Vorschlag.
  2. Nur Exit 2 von `mark-sync` war behandelt. Jetzt geht es bei jedem Scheitern ohne
     Marke weiter.
  3. prep-step sollte sich den Stand erst in § 7 merken, geschrieben wird aber schon
     davor. Der Schritt steht jetzt in § 1.
