---
id: F-093
title: Git-Adressen streng prüfen und die Blocklist anbieten
type: fix
status: DONE
size: L
created: 2026-11-23
done: 2026-12-02
depends-on: F-069
superseded-by:
---

# F-093 — Git-Adressen streng prüfen und die Blocklist anbieten

## Erfassung

**Problem:** Zieht ein Projekt eine Abhängigkeit direkt aus einem Git-Repo, steht in
der Lock-Datei eine SSH-Adresse wie `git+ssh://git@<host>/org/repo`. Der Privacy-Lint
des Templates meldet `git@<host>` als E-Mail-Adresse und blockiert den Commit, obwohl
darin keine Personendaten stehen. Der Validator des Kits erlaubt solche Adressen, ist
aber zu großzügig und übersieht Namen und Zugangsdaten. Namen von Firmen, Kunden und
Personen findet der Lint nur über die `private/blocklist.txt`. Auf sie weist kein Skill
hin, deshalb fehlt sie leicht.

**Ziel:**
- **Ist:**
  - Der Lint meldet den SSH-Benutzer öffentlicher Git-Hosts in jeder Datei. Eine Zeile
    in der Allowlist (F-069c) hilft, gibt aber auch SSH-Aliase wie `git@<host>-<name>`
    frei, weil nur der erkannte Teil der Adresse zählt.
  - Der Validator lässt solche Aliase durch, ebenso jeden Benutzer vor `@` bei Azure
    DevOps, auch Personennamen und Zugangstoken, und E-Mail-Adressen, deren Domain nur
    auf eine erlaubte endet.
  - `/coding-kit:new-project` und `/coding-kit:update-conventions` erwähnen die
    Blocklist nicht.
- **Soll:**
  - Beide erlauben die festen SSH-Benutzer der öffentlichen Git-Hosts, in jeder Datei
    und ohne Rücksicht auf Groß- und Kleinschreibung.
  - Ausnahmen und Freigaben in der Allowlist gelten nur für die ganze Adresse: Nach dem
    Host geht sie nicht weiter, und in einer URL steht nichts zwischen `://` und dem
    Benutzer.
  - Azure-Adressen mit der Organisation vor dem `@` bleiben ein Fund, bis das Projekt
    sie freigibt. Dasselbe gilt für selbst betriebene Hosts.
  - Der Validator nutzt für erlaubte Domains dieselben Regeln wie der Lint.
  - `new-project` bietet vor dem ersten Commit an, eine `private/blocklist.txt`
    anzulegen, in der nur erklärende Kommentare stehen. `update-conventions` weist
    darauf hin, wenn sie in einem Projekt fehlt; eine Datei nur mit Kommentaren genügt.
  - Die Namen trägt der Nutzer selbst im Editor ein. Kein Skill fragt danach, liest oder
    zeigt den Inhalt der Datei, und eine vorhandene wird nie geändert.
- **Reproduzieren:** `git+ssh://git@<host>` bei einem öffentlichen Host in einer
  `package-lock.json` → der Lint meldet eine E-Mail. Ein erfundenes Token vor `@` in
  einer Azure-Adresse → der Validator meldet nichts.

**Lösungsskizze:**
- Feste Liste in Lint und Validator: die SSH-Benutzer von GitHub, GitLab, Codeberg und
  Azure DevOps. Jeder führt sie selbst, weil der Lint in Projekten allein läuft;
  gemeinsame Testfälle halten beide gleich. `ALLOWED_URL_USER_HOSTS` entfällt, die
  betroffenen Beispiele im Kit werden umgeschrieben.
- Der Kopf der `privacy-allowlist.txt` nennt selbst betriebene Hosts und Azure als
  Beispiele.
- `new-project` macht das Angebot in der Abschlussprüfung (Schritt 4f),
  `update-conventions` prüft nur, ob die Datei da ist, und bietet sie an, wenn sie
  fehlt. Anlegen lässt sie ein Befehl in `template-sync.sh`; ihre englischen Kommentare
  fassen den README-Abschnitt „Private Namen sperren“ kurz zusammen. `go-public` nennt
  die festen SSH-Benutzer bei den erlaubten Werten.
- Verworfen:
  - Den Benutzer jeder URL erlauben: Interne Git-Hosts fielen nicht mehr auf.
  - Nur auf die Allowlist verweisen: Jedes betroffene Projekt bräuchte dieselbe Zeile.
  - Die Listen des Validators übernehmen: Auch der Lint übersähe Namen und Token.
  - Azure erlauben, wenn der Benutzer der Organisation im Pfad gleicht: Sie kann wie
    eine Person oder ein Kunde heißen; ein passendes Passwort ginge mit durch.
  - Die Namen im Chat abfragen: Sie stünden dann im Gesprächsverlauf.
  - Der Hinweis im Installer: Er richtet den Rechner ein, die Blocklist gehört aber zum
    Projekt.

**Grenze:** Ein Name im Pfad einer erlaubten SSH-Adresse (`git@<host>:<kunde>/repo`)
fällt nur noch über die Blocklist auf, wie bei HTTPS-Adressen schon heute.

**Abhängigkeiten:** F-069 (neuer Lint, Allowlist als Rückfall). Die Host-Liste berührt
F-053 und F-054, die weitere Git-Hosts bringen.

**Noch zu analysieren:** beantwortet in der Spezifikation (Entscheidungen vom
2026-12-02).

## Spezifikation

Grundlage ist der Code-Stand vom 2026-12-02 (nach F-101), nachgestellt in einem
Wegwerf-Ordner:
- **Lint:** Eine SSH-Adresse in einer `package-lock.json` ist ein Fund. Mit
  `allow git@github.com` geht auch der Alias `git@github.com-<name>` durch. Ohne die
  Zeile nennt die Meldung beim Alias nur `git@github.com`. Wer sie abschreibt, gibt also
  genau den harmlosen Teil frei.
- **Validator:** Kein Fund bei einem Token in einer Azure-Adresse, beim SSH-Alias, bei
  `<name>@notexample.com` und bei `https://<user>:git@github.com/…`. Ein Fund dagegen bei
  `<name>@example.net`, das der Lint erlaubt.
- Der Lint läuft in Projekten nur im Pre-Commit-Hook, nicht in der CI. Der Validator hat
  keine eigenen Tests, er läuft nur über das Repo.
- Die `.gitignore` des Templates sperrt `private/blocklist.txt` auch im Kit-Repo; eine
  Vorlagendatei dort ließe sich nicht committen.
- Ohne `ALLOWED_URL_USER_HOSTS` werden sechs Stellen des Kits zum Fund: Testadressen in
  `tests/template-sync/host.sh` und ein Kommentar in `template-sync.sh`.

### Stories (nach Priorität)

1. Als Nutzer committe ich eine Lock-Datei mit einer Git-Abhängigkeit über SSH von einem
   öffentlichen Host, ohne dass der Lint blockiert und ohne eigene Allowlist-Zeile.
2. Als Nutzer sehe ich in jeder Meldung die ganze Adresse. So gebe ich nie nur den
   harmlosen Teil frei, und Aliase, Benutzer und Passwörter in Adressen fallen auf.
3. Als Pfleger des Kits verlasse ich mich darauf, dass Validator und Lint dieselben
   Adressen erlauben.
4. Als Nutzer bekomme ich in jedem neuen Projekt und auf jedem Rechner die Blocklist
   angeboten, ohne Namen im Chat zu nennen.

### Regeln mit Beispielen

**R1 — Feste SSH-Benutzer.** In jeder Datei frei, ohne Allowlist und ohne Rücksicht auf
Groß- und Kleinschreibung: `git@github.com`, `git@ssh.github.com`, `git@gitlab.com`,
`git@codeberg.org` und `git@ssh.dev.azure.com` — je ein Eintrag für jeden Host, den das
Kit erkennt (MANIFEST § Hosts). Lint und Validator führen die Liste je selbst, weil der
Lint in Projekten allein läuft.
- Frei: `git@github.com:<org>/<repo>.git`, `git+ssh://git@github.com/<org>/<repo>.git` in
  einer `package-lock.json`, `ssh://git@ssh.github.com:443/<org>/<repo>`,
  dieselben Adressen in Großbuchstaben, `https://git@github.com/<org>/<repo>`.
- Fund: `<name>@github.com` (ein anderer Benutzer), `git@<eigener-host>`, der SSH-Benutzer
  von Bitbucket.

**R2 — Ganze Adresse.** Eine Ausnahme aus R1 und eine Zeile der Allowlist gelten nur,
wenn die Adresse für sich steht:
- **Nach dem Host geht sie nicht weiter.** Folgt direkt ein Buchstabe oder eine Ziffer,
  auch nach `-`, `_` oder `.`, gehört das zur Adresse: `git@github.com-<name>` mit einem
  echten Namen statt `<name>` ist ein SSH-Alias und ein Fund. Kein Weitergehen: ein Punkt
  am Satzende, `:` oder `/` mit Pfad, ein Platzhalter wie `-<name>`.
- **In einer URL steht nichts zwischen `://` und dem Benutzer.** Die URL reicht zurück
  bis zum letzten Leerzeichen, Anführungszeichen oder einer Klammer. Steht dort etwas,
  etwa ein Benutzer mit Passwort vor `git@github.com`, gehört es zur Adresse.
- **Die Meldung nennt die ganze Adresse**, mit Fortsetzung und mit dem, was nach `://`
  davor steht. Das gilt für jede gemeldete E-Mail-Adresse, nicht nur für die aus R1:
  Ein Token in einer Azure-Adresse erscheint mit dem Benutzer davor.

**R3 — Allowlist.** `allow <Wert> <Grund>` gibt genau die gemeldete ganze Adresse frei,
ohne Rücksicht auf Groß- und Kleinschreibung, auch mit Fortsetzung
(`git@<host>-<name>`).
- `allow git@<host>` gibt `git@<host>-<name>` nicht frei.
- Ein Wert mit `:` vor dem `@` (Benutzer und Passwort) ist eine ungültige Zeile und
  blockiert wie jede ungültige Zeile.
- Azure-Adressen mit der Organisation vor dem `@` (`<org>@dev.azure.com`,
  `<org>@vs-ssh.visualstudio.com`) und selbst betriebene Hosts (`git@<host>`) sind ein
  Fund, bis eine Zeile sie freigibt. Der Kopf der `privacy-allowlist.txt` nennt beide als
  Beispiele und erklärt die ganze Adresse.

**R4 — Erlaubte Domains.** Der Validator erlaubt dieselben wie der Lint (F-069, R7) und
sucht Adressen mit demselben Muster: `example.com`, `example.net` und `example.org` samt
Subdomains, die Endungen `.example`, `.test`, `.invalid` und `.localhost`,
GitHub-noreply-Adressen und `anthropic.com`. Eine Domain zählt nur ganz oder ab einem
Punkt.
- Frei: `<name>@mail.example.com`, `<name>@example.net`, `<name>@ci.test`.
- Fund: `<name>@notexample.com`, `<name>@example.com.evil.de`, `<name>@example.co`.

**R5 — Gemeinsame Testfälle.** Eine Fall-Datei `tests/privacy-cases.txt`: je Zeile
`clean <Text>` oder `find <ganze Adresse> <Text>`, das `@` als `{at}`, damit die Datei
selbst nichts meldet; `#` beginnt einen Kommentar. `privacy.sh` prüft damit den Lint, der
Validator bei jedem Lauf sich selbst. Stimmt ein Fall nicht, nennt der Fund die Zeile.
Die Fälle decken R1, R2 und R4 ab. Fälle mit Allowlist bleiben in `privacy.sh`, weil der
Validator keine Allowlist kennt.

**R6 — Blocklist anlegen.** Neuer Befehl `template-sync.sh blocklist <projekt>`:

| Zustand | Ergebnis |
|---------|----------|
| `private/blocklist.txt` fehlt | Er legt sie an, nur mit englischen Kommentaren: was hinein gehört und was nicht, dass Git sie ignoriert, Verweis auf `private/README.md`. `private/` legt er bei Bedarf an. Ausgabe `created`. |
| Sie ist da, auch leer oder nur mit Kommentaren | Er liest und ändert nichts. Ausgabe `exists`. |
| Git ignoriert den Pfad nicht (alte `.gitignore`, kein Git-Repo) | Er legt nichts an. Ausgabe `not-ignored`. |

Kein Skill fragt nach Namen, liest die Datei oder zeigt ihren Inhalt.

**R7 — Angebot in den Skills.**
- `new-project` § 4f bietet das Anlegen vor dem Personendaten-grep und der
  Commit-Freigabe an. Nach dem OK ruft er den Befehl auf und sagt, dass der Nutzer die
  Namen jetzt selbst im Editor einträgt und danach Bescheid gibt. Lehnt der Nutzer ab,
  nennt der Abschlussbericht es bei dem, was aufgeschoben wurde.
- `update-conventions` A2 Schritt 11 prüft nur, ob die Datei da ist. Fehlt sie, bietet
  er das Anlegen mit demselben Befehl an, im Modus `status` berichtet er nur.
- `go-public` Schritt 2 nennt die festen SSH-Benutzer aus R1 bei den erlaubten Werten.

**R8 — Bestehende Projekte.** Lint und Allowlist-Kopf kommen über `update-conventions`.
Der Abschnitt `### Template` im CHANGELOG sagt:
- Zeilen `allow git@<host>` für die Hosts aus R1 sind überflüssig und können raus.
- Eine Adresse mit Fortsetzung oder mit etwas vor dem Benutzer ist jetzt ein Fund, auch
  wenn eine alte Zeile ihren Anfang freigab.

### Abnahmekriterien

- [x] AC-1 — Gegeben die SSH-Benutzer aus R1 in jeder Schreibweise und Form (scp, `ssh://`
  mit Port, `git+ssh://`, `https://`) in einer Text- und in einer Lock-Datei, wenn Lint
  und Validator prüfen, dann gibt es keinen Fund, ohne Allowlist. Negativ: Ein anderer
  Benutzer vor einem Host aus R1, ein selbst betriebener Host und der SSH-Benutzer von
  Bitbucket sind ein Fund. — belegt: R1-Fälle in `tests/privacy-cases.txt` in Validator
  und Lint (`just check`); Lock-Dateien in `privacy.sh` („privacy git addresses: SSH
  users of git dependencies in a lock file pass“); Gegenproben (Verlauf F-093a, F-093b).
- [x] AC-2 — Gegeben eine Adresse, die nach dem Host weitergeht, oder eine URL mit etwas
  zwischen `://` und dem Benutzer, wenn Lint und Validator prüfen, dann ist sie ein Fund,
  und die Meldung nennt die ganze Adresse. Negativ: Punkt am Satzende, `:` oder `/` mit
  Pfad, ein Platzhalter `-<name>` und eine Klammer oder ein Anführungszeichen vor der URL
  machen keinen Fund. — belegt: R2-Fälle in Validator und Lint; „privacy git addresses:
  an SSH alias in a lock file is found whole“; Gegenproben (Verlauf F-093a, F-093b).
- [x] AC-3 — Gegeben eine Allowlist-Zeile mit einer ganzen Adresse, wenn der Lint prüft,
  dann ist genau diese Adresse frei, auch mit Fortsetzung und in anderer Schreibweise.
  Negativ: `allow git@<host>` gibt `git@<host>-<name>` nicht frei, ein Wert mit `:` vor
  dem `@` ist eine ungültige Zeile, und Azure mit Organisation sowie ein selbst
  betriebener Host bleiben ohne Zeile ein Fund. — belegt: Prüfungen „privacy git
  addresses: …“ in `privacy.sh`; Gegenprobe mit erlaubtem Passwort (Verlauf F-093b).
- [x] AC-4 — Gegeben die Domains aus R4, wenn der Validator prüft, dann erlaubt er genau
  die Werte, die der Lint erlaubt. Negativ: Eine Domain, die nur auf eine erlaubte endet,
  ist ein Fund. — belegt: R4-Fälle in `tests/privacy-cases.txt` im Validator
  (`just validate`) und dieselben zehn Fälle ohne Fortsetzung im Lint; Mutationsprobe
  der Domain-Regeln (Verlauf F-093a).
- [x] AC-5 — Gegeben die Fall-Datei, wenn `just validate` und die Skript-Tests laufen,
  dann bestehen beide mit denselben Fällen. Negativ: Ändert man eine Regel in nur einem
  der beiden Skripte, wird dessen Prüfung rot; eine fehlende Datei oder eine unlesbare
  Zeile ist ein Fund. Die Fall-Datei selbst meldet weder Validator noch Lint noch
  gitleaks. — belegt: `just validate` und die Gruppe `privacy` mit derselben Fall-Datei;
  Gegenproben in beiden Skripten, fehlende Datei und unlesbare Zeile (Verlauf F-093a,
  F-093b); Lint und `gitleaks dir` über die Fall-Datei ohne Fund.
- [x] AC-6 — Gegeben das Kit ohne `ALLOWED_URL_USER_HOSTS`, wenn `just check-all` läuft,
  dann ist es grün, und die umgeschriebenen Tests in `host.sh` prüfen dieselben Adressen
  wie vorher. Negativ: Kein Test fällt weg. — belegt: `just check-all` (6.114
  Skript-Prüfungen, 0 rot); Gruppe `host` vorher und nachher 354 Prüfungen.
- [x] AC-7 — Gegeben ein Projekt ohne Blocklist, wenn `template-sync.sh blocklist` läuft,
  dann entsteht die Datei nach R6, und der Lint findet mit ihr keinen Begriff. Negativ:
  Eine vorhandene Datei bleibt Byte für Byte gleich, und ohne Ignore-Regel entsteht
  nichts. — belegt: Prüfungen „blocklist: …“ in `privacy.sh` (`just check-all`);
  Gegenproben (Verlauf F-093c).
- [x] AC-8 — Gegeben `new-project`, `update-conventions` und `go-public`, wenn man sie
  liest, dann folgen sie R7. Negativ: Keiner fragt nach Namen, liest oder zeigt den
  Inhalt der Blocklist oder ändert eine vorhandene; im Modus `status` legt
  `update-conventions` nichts an. — belegt: `new-project` § 4f, `update-conventions` A2
  Schritt 11 und Modus `status` sowie `go-public` Schritt 2 gegen R7 gelesen; die Suche
  über alle Skills findet keine Stelle, die die Blocklist liest, zeigt oder nach Namen
  fragt, und der Personendaten-grep in § 4f läuft nur über die Dateien des Erst-Commits.
- [x] AC-9 — Gegeben das Kit, wenn man Lint-Kopf, Allowlist-Kopf, README und CHANGELOG
  liest, dann beschreiben sie R1 bis R8, und der CHANGELOG hat `### Template` mit den
  Schritten aus R8. `just check-all` und `just version-rule` sind grün. — belegt: Lint-
  und Allowlist-Kopf (F-093b), README-Abschnitt „Private Namen sperren“ und CHANGELOG
  3.11.0 mit `### Template` gegen R1 bis R8 gelesen; `just check-all` (6.378
  Skript-Prüfungen, 0 rot), `just version-rule`.

### Randfälle

**Daten**
- EC-1 — Eine Adresse aus R1 ganz oder teils in Großbuchstaben → frei; Allowlist-Werte
  zählen ebenso ohne Rücksicht auf Groß- und Kleinschreibung.
- EC-2 — Mehrere Adressen in einer Zeile, etwa eine erlaubte und ein Alias → jede wird
  einzeln geprüft und gemeldet.
- EC-3 — URL in Klammern, spitzen Klammern oder Anführungszeichen → wie ohne; das
  Zeichen davor gehört nicht zur URL.
- EC-4 — Token als Benutzer (`https://<token>@github.com`) → Fund mit dem Token, wie
  heute. Benutzer und Token (`https://<user>:<token>@<host>`) → Fund mit beiden.
- EC-5 — Adresse am Zeilenende oder vor `"`, `'`, `)` → keine Fortsetzung.

**Zustände**
- EC-6 — Projekt mit `allow git@github.com` → die Zeile bleibt gültig und harmlos; der
  CHANGELOG nennt sie als überflüssig.
- EC-7 — Eine Datei mit Alias, die bisher eine alte Zeile freigab → beim nächsten Commit
  dieser Datei ein Fund, die Meldung nennt den Alias.
- EC-8 — Blocklist leer oder nur mit Kommentaren → `exists`, unverändert; der Abgleich
  bietet nichts an.
- EC-9 — `private/` fehlt → der Befehl legt den Ordner an.

**Fehler**
- EC-10 — Git ignoriert `private/blocklist.txt` nicht → `not-ignored`, nichts angelegt;
  der Skill nennt den Grund und verweist auf den Abgleich der `.gitignore`.
- EC-11 — Schreiben scheitert (keine Rechte) → Fehlermeldung und Exit-Code ungleich 0,
  keine halbe Datei.
- EC-12 — Fall-Datei fehlt oder hat eine Zeile ohne `clean`/`find` → Fund im Validator,
  roter Test in `privacy.sh` (fail closed).

**Sicherheit und Datenschutz**
- EC-13 — Passwort oder Token in einer gemeldeten Adresse → die Meldung zeigt es, wie
  heute; der Lint läuft nur lokal. Die Allowlist nimmt keinen Wert mit Passwort an.
- EC-14 — Name im Pfad einer erlaubten Adresse (`git@github.com:<kunde>/<repo>`) → fällt
  nur über die Blocklist auf (Grenze aus der Erfassung).
- EC-15 — Inhalt der Blocklist → kein Skill und kein Befehl liest ihn; der Befehl prüft
  nur, ob die Datei da ist.

**Migration**
- EC-16 — Bestehendes Projekt ohne Blocklist → `update-conventions` bietet das Anlegen
  an, mit `alle` je Projekt.
- EC-17 — Projekt mit eigenen Allowlist-Zeilen → sie überstehen den Abgleich wie bisher
  (F-069); nur der Kopf ändert sich.

### Nicht-Ziele

- Namen im Pfad erlaubter Adressen erkennen; das bleibt Sache der Blocklist.
- Weitere feste SSH-Benutzer wie Bitbucket oder eigene Server. Neue kommen mit der
  Host-Erkennung (MANIFEST § Hosts), etwa durch F-053 und F-054.
- IP- und Pfad-Regeln des Validators an den Lint angleichen.
- Die Blocklist füllen, Namen vorschlagen, ihren Inhalt prüfen oder eine vorhandene
  ändern.
- Alte Allowlist-Zeilen automatisch entfernen.
- Ein Hinweis im Installer und ein Lint-Lauf in der CI.

### Tests

- AC-1, AC-2, AC-4 → die gemeinsamen Fälle aus R5, im Validator und in `privacy.sh`; dazu
  in `privacy.sh` Fälle in einer Lock-Datei.
- AC-3 → Fälle zu R8 der Allowlist in `privacy.sh`, erweitert um ganze Adressen, Alias
  und Passwort.
- AC-5 → beide Läufe grün; Gegenprobe in einer Wegwerf-Kopie: je eine Regel in nur einem
  Skript geändert, der Lauf wird rot; dazu `gitleaks` über die Fall-Datei.
- AC-6 → `just check-all`; die Zahl der Tests in `host.sh` vorher und nachher.
- AC-7 → Skript-Tests für `blocklist`: anlegen, vorhandene Datei (Prüfsumme gleich),
  ohne Ignore-Regel, ohne `private/`, danach ein Lint-Lauf ohne Fund.
- AC-8 → Check: Skill-Texte gegen R7 lesen, dazu eine Suche über alle Skills, dass keiner
  den Inhalt liest oder zeigt. Ein eigener Skill-Lauf folgt mit dem nächsten neuen
  Projekt.
- AC-9 → Check: Texte gegen R1 bis R8 lesen, `just check-all`, `just version-rule`.

### Einbettung

- **Template, managed:** `scripts/privacy-lint.sh` und der Kopf der
  `privacy-allowlist.txt`. Projekte bekommen beide über `update-conventions`; ihre
  `allow`-Zeilen bleiben (F-069). Keine neue Template-Datei, das MANIFEST bleibt.
- **Plugin:** `template-sync.sh` bekommt den Befehl `blocklist`, der Kommentar zu Azure
  wird umgeschrieben. Skills `new-project`, `update-conventions` und `go-public` über
  `/add-skill`.
- **Kit:** `scripts/validate.py`, neu `tests/privacy-cases.txt`, `privacy.sh`, `host.sh`
  und die Zuordnung der Fall-Datei in `scripts/script-tests.sh`.
- **Doku und Version:** README (Abschnitt „Private Namen sperren“: Angebot in
  `new-project` und `update-conventions`, ganze Adresse), CHANGELOG mit `### Template`,
  neue Version über 3.10.0.
- **Rückweg:** Nichts wird gelöscht oder überschrieben; eine angelegte Blocklist lässt
  sich von Hand entfernen.
- **Andere Features:** F-053 und F-054 ergänzen bei einem neuen öffentlichen Host mit
  festem SSH-Benutzer beide Listen und einen Fall in der Fall-Datei. Neue Aufgaben
  entstehen nicht.
- **Ziele:** F-093 dient den Zielen, Projekte aufzusetzen und aktuell zu halten, und der
  Publishing-Hygiene; es widerspricht keinem Nicht-Ziel. Das Kit hat keine ADRs.

### Offene Fragen

Keine.

### Entscheidungen

- 2026-12-02 — Die Meldung nennt die ganze Adresse, und die Allowlist gibt genau sie
  frei, auch mit Fortsetzung. Ein Wert mit Benutzer und Passwort ist nie freigebbar.
  Verworfen: eine Adresse mit Fortsetzung nie freigeben (ein bewusst öffentlicher Alias
  ließe sich nicht committen) und nur den erkannten Teil mit Hinweis melden (bliebe
  missverständlich). Entscheidung des Nutzers nach Empfehlung.
- 2026-12-02 — Gemeinsame Fall-Datei; der Validator prüft sich bei jedem
  `just validate` selbst. Verworfen: ein eigener Python-Testlauf (mehr Teile: Datei,
  Rezept, CI-Schritt) und zwei Listen von Hand (so sind beide auseinandergelaufen).
  Entscheidung des Nutzers nach Empfehlung.
- 2026-12-02 — Die Blocklist legt ein Befehl in `template-sync.sh` an, mit englischen
  Kommentaren wie alle Template-Inhalte. Verworfen: Kommentare in der Doku-Sprache (je
  Sprache ein eigener Text) und der Text im Skill (kein Test für „nie überschreiben“).
  Entscheidung des Nutzers nach Empfehlung.
- 2026-12-02 — `update-conventions` bietet das Anlegen an, statt nur hinzuweisen.
  Entscheidung des Nutzers nach Empfehlung.
- 2026-12-02 — Alte Allowlist-Zeilen nennt nur der CHANGELOG. Verworfen: eine eigene
  Erkennung im Abgleich und ein Fund im Lint, der Projekte wegen einer harmlosen Zeile
  blockiert. Entscheidung des Nutzers nach Empfehlung.
- 2026-12-02 — Die feste Liste umfasst nur die Hosts, die das Kit erkennt; Bitbucket und
  eigene Server laufen über die Allowlist. Grund: Die Liste folgt einer prüfbaren Regel
  statt einer Auswahl.
- 2026-12-02 — `go-public` kommt dazu, obwohl die Erfassung es nicht nennt: Seine
  eigenen Suchen würden die festen SSH-Benutzer sonst weiter melden.

## Plan

**Größe:** L. Der Lint ist ein Sicherheits-Gate in jedem Projekt, dazu kommen etwa 15
Dateien in Template, Plugin und Kit. Einen Spike braucht es nicht: Die Nachstellung hat
die Fehler belegt, und die Regeln stehen mit Beispielen fest.

**Ansatz:** Zuerst der Validator mit der gemeinsamen Fall-Datei, weil er das Kit selbst
prüft und sonst die Beispiele der nächsten Schritte falsch bewertet. Dann der Lint gegen
dieselben Fälle, zuletzt Blocklist, Skills und Doku. Lint und Validator gehen gleich vor:
Sie finden eine Adresse mit dem bisherigen Muster, ergänzen sie um die Fortsetzung nach
dem Host und den Teil der URL davor und prüfen erst dann die Ausnahmen, und zwar nur für
die ganze Adresse. Jeder Teilschritt läuft für sich, hat einen eigenen Commit und endet
mit grünem `just check`. Alle teilen sich die unveröffentlichte Version 3.11.0, weil ein
Befehl dazukommt und sich das Verhalten des Lints ändert. Der Release gehört nicht zu
F-093.

Neue Frameworks, Abhängigkeiten, Sprachen oder Werkzeuge kommen nicht dazu, ebenso keine
Config und keine Endpunkte. Neu ist der Befehl `template-sync.sh blocklist PROJECT`.

Verworfen:
- Ein einziges größeres Suchmuster für die ganze Adresse: Es wäre schwer zu lesen und
  müsste in zwei Dialekten (awk und Python) gleich bleiben. Treffer plus Blick davor und
  danach ist in beiden Skripten derselbe kurze Schritt.
- Die Blocklist direkt an ihren Platz schreiben: Bricht das Schreiben ab, bliebe eine
  halbe Datei liegen (EC-11).
- Eine eigene Testgruppe für die Blocklist: Die Gruppe `privacy` prüft schon Lint und
  Blocklist; eine neue Gruppe bräuchte eigene Zuordnung und Lane.

### F-093a — Gemeinsame Fälle und Validator

- Neu `tests/privacy-cases.txt` nach R5: je SSH-Benutzer aus R1 ein Fall, dazu
  Schreibweisen und Formen (scp, `ssh://` mit Port, `git+ssh://`, `https://`), Fortsetzung
  und ihre Gegenbeispiele, URL mit Benutzer oder Token davor, mehrere Adressen in einer
  Zeile, Klammern und Anführungszeichen, Domains und ähnlich aussehende Domains nach R4
  (EC-1 bis EC-5).
- `scripts/validate.py`:
  - sucht Adressen mit dem Muster des Lints und meldet die ganze Adresse (R2);
  - erlaubt die SSH-Benutzer aus R1 und die Domains aus R4 nur für die ganze Adresse;
  - `ALLOWED_URL_USER_HOSTS` entfällt;
  - neue Prüfung: Sie liest die Fall-Datei und vergleicht je Fall das Ergebnis. Eine
    Abweichung, eine fehlende Datei oder eine unlesbare Zeile ist ein Fund mit
    Zeilennummer (EC-12).
- Kit-Beispiele: `host.sh` setzt die Adressen mit Organisation oder Token vor dem `@` erst
  beim Testlauf zusammen; der Kommentar in `template-sync.sh` schreibt `<org>@`.
- Version 3.11.0 in `plugin.json` und ein CHANGELOG-Eintrag „— unveröffentlicht“, weil
  der Kommentar in `template-sync.sh` zum Plugin gehört.
- Gegenprobe in einer Wegwerf-Kopie: Eine Regel des Validators geändert, dann wird
  `just validate` rot.
- Erfüllt AC-4, AC-6 und den Validator-Teil von AC-1, AC-2 und AC-5.

### F-093b — Lint und Allowlist

- `privacy-lint.sh` geht vor wie der Validator (R1, R2). Die Allowlist gilt nur für die
  ganze Adresse; ihr Leser nimmt Werte mit Fortsetzung an und lehnt einen Wert mit `:`
  vor dem `@` mit eigener Meldung ab (R3). Der Kopf beschreibt SSH-Benutzer und ganze
  Adresse.
- Kopf der `privacy-allowlist.txt`: selbst betriebene Hosts und Azure als Beispiele, die
  ganze Adresse und warum ein Wert mit Passwort nie hineingehört.
- `privacy.sh` liest dieselbe Fall-Datei wie der Validator. Dazu kommen Fälle in einer
  Lock-Datei (AC-1), die Allowlist-Fälle zu R3 und EC-6/EC-7. `scripts/script-tests.sh`
  ordnet die Fall-Datei der Gruppe `privacy` zu.
- CHANGELOG mit `### Template` nach R8.
- Gegenprobe: Eine Regel des Lints geändert, dann wird die Gruppe `privacy` rot; dazu
  `gitleaks` über die Fall-Datei.
- Erfüllt AC-1, AC-2, AC-3 und AC-5.

### F-093c — Blocklist, Skills und Doku

- `template-sync.sh blocklist PROJECT` nach R6. Er prüft zuerst, ob die Datei da ist,
  auch als Link, dann, ob Git den Pfad ignoriert. Die Kommentare schreibt er in eine
  temporäre Datei neben dem Ziel und schiebt sie erst danach an ihren Platz. Kopf und
  `usage` nennen den Befehl.
- Tests in `privacy.sh`: anlegen, vorhandene Datei (gleiche Prüfsumme, auch leer), ohne
  Ignore-Regel, ohne Git, ohne `private/`; die neue Datei hat nur Kommentarzeilen, und
  der Lint findet mit ihr keinen Begriff.
- Über `/add-skill`: `new-project` (§ 4f und Abschlussbericht), `update-conventions` (A2
  Schritt 11 und Modus `status`) und `go-public` (Schritt 2) nach R7.
- README (Abschnitt „Private Namen sperren“) und CHANGELOG.
- `just check-all` und `just version-rule`.
- Erfüllt AC-7, AC-8 und AC-9.

## Verlauf

### F-093a — fertig 2026-12-02

**Umgesetzt:**

- Neue Fall-Datei `tests/privacy-cases.txt` mit 53 Fällen zu R1, R2 und R4: je
  SSH-Benutzer aus R1 einer, Schreibweisen und Formen, die Fortsetzung nach dem Host mit
  Gegenbeispielen, Benutzer oder Token vor dem Host einer URL, Adressen im Pfad, in den
  Parametern und hinter `#` einer URL, ein Fall für jedes Zeichen, das die URL davor
  beendet, mehrere Adressen in einer Zeile, Domains und ähnlich aussehende Domains.
  `{at}` steht für das `@`.
- `scripts/validate.py`: `email_leaks` sucht Adressen mit dem Muster des Lints,
  `whole_address` macht jede ganz — mit der Fortsetzung nach dem Host und, an der
  Benutzer-Stelle einer URL, mit dem Teil nach `://`. Frei sind nur ganze Adressen: die
  SSH-Benutzer aus R1 (`SSH_USERS`, ohne Rücksicht auf Groß- und Kleinschreibung) und
  die Domains aus R4 (`ALLOWED_EMAIL_RE`). `ALLOWED_URL_USER_HOSTS` und die alte Liste
  der Domain-Endungen sind weg. `check_privacy_cases` prüft bei jedem `just validate`
  jeden Fall; eine Abweichung, eine fehlende Datei oder eine unlesbare Zeile ist ein Fund
  mit Zeilennummer.
- Kit-Stellen: `host.sh` setzt fünf Clone-URLs mit Organisation oder Token vor dem `@`
  erst beim Lauf zusammen (`HOST_AT`), der Kommentar in `template-sync.sh` schreibt
  `<org>@`. Version 3.11.0 mit CHANGELOG-Eintrag „— unveröffentlicht“.
- Belege über die Tests hinaus:
  - Vor dem Umschreiben meldete der neue Validator genau die sechs Kit-Stellen, danach
    nichts.
  - Mutationsprobe im Speicher: Jede einzelne geänderte Regel macht die Selbstprüfung
    rot — SSH-Benutzer, Domain-Regeln, Trennzeichen der Fortsetzung, Pfadzeichen, jedes
    Zeichen, das die URL davor beendet, `%` vor dem `@`, die Länge des letzten Labels.
    Nur das Zeilenende kann die zeilenweise Fall-Datei nicht prüfen; ein direkter Aufruf
    belegt es. Eine fehlende Fall-Datei und eine unlesbare Zeile sind je ein Fund.
  - Die zehn R4-Fälle ohne Fortsetzung geben im heutigen Lint dasselbe wie im Validator.
  - Die Gruppe `host` hat vorher und nachher 354 Prüfungen.

**Entscheidungen:**

- Die Suche nach Adressen beginnt nur dort, wo kein Adresszeichen davor steht, oder genau
  an der Stelle, an der die vorige Suche aufhörte (`next_email`). Ohne das `\b` des alten
  Musters war sie auf langen Zeichenfolgen ohne `@` quadratisch: 2 Millionen Zeichen
  liefen über zwei Minuten, jetzt 0,03 Sekunden. Über alle 280 Texte des Kits findet sie
  dieselben 188 Adressen wie die einfache Suche.
- Den Anfang des Worts vor einer Adresse sucht der Validator Zeichen für Zeichen
  rückwärts, wie der Lint bei lokalen Pfaden. Das Wort endet an Leerzeichen, Tab,
  Zeilenende, Anführungszeichen und Klammern. `\r`, `\f` und `\v` gehören nicht dazu,
  weil kein Fall sie prüfen kann; Zeilen trennt der Validator am `\n`.

**Abweichung vom Plan:** Steht die Adresse hinter dem ersten `/`, `?` oder `#` nach
`://`, also im Pfad, in den Parametern oder im Anker einer URL, zählt davor nichts mit.
Grund: Dort ist sie nicht der Benutzer, und ein Link mit `?from=` und einer SSH-Adresse
wäre sonst ein falscher Fund. Die schnelle Suche (Entscheidungen) kam aus dem
Selbst-Review dazu.

**Funde:**

- Selbst-Review: die quadratische Suche, behoben (siehe Entscheidungen).
- Unabhängiges Review, zwei Befunde, beide am Code bestätigt und behoben:
  1. Kein Fall trennte die Zeichen, die die URL vor einer Adresse beenden, und die
     Pfadzeichen `?` und `#` (AC-5). Die Mutationsprobe zeigte dieselbe Lücke bei allen
     Grenzzeichen, bei `/`, bei `%` und bei der Länge des letzten Labels; alle bekamen
     Fälle.
  2. Kommentare in Validator, Fall-Datei und CHANGELOG schrieben dem Lint eine Liste und
     Fälle zu, die er erst mit F-093b bekommt; jetzt beschreiben sie den Stand nach
     F-093a.
- Offen bis F-093b: AC-1, AC-2 und AC-5 sind auf der Seite des Validators belegt, die
  Seite des Lints fehlt noch.

### F-093b — fertig 2026-12-02

**Umgesetzt:**

- `privacy-lint.sh` (Template) geht vor wie der Validator: `whole_address` macht jede
  gefundene Adresse ganz. Die Fortsetzung nach dem Host liest es Zeichen für Zeichen
  vorwärts bis zum letzten Buchstaben oder zur letzten Ziffer, das Wort davor rückwärts
  bis zu Leerzeichen, Tab, Anführungszeichen oder Klammer; hinter `/`, `?` oder `#` nach
  dem letzten `://` zählt davor nichts. `allowed_mail` erlaubt die SSH-Benutzer aus R1
  (`ssh_user`, ohne Rücksicht auf Groß- und Kleinschreibung) und die Doku-Domains, nur
  für die ganze Adresse. Der Kopf beschreibt die Regeln.
- `read_allowlist` nimmt ganze Adressen an, auch mit Fortsetzung und mit dem Teil, der in
  einer URL davor steht (etwa `$TOKEN`), und lehnt einen Wert mit `:` vor dem `@` mit
  eigener Meldung ab. Für einen Wert mit Teil davor gibt `from_user` zusätzlich die
  Adresse ab dem Benutzernamen frei.
- Kopf der `privacy-allowlist.txt`: ganze Adresse, typische Zeilen (eigener Git-Server,
  Azure mit Organisation) und warum Zugangsdaten nie hineingehören.
- `privacy.sh` schickt die 54 gemeinsamen Fälle durch den Lint
  (`run_shared_privacy_cases`; eine fehlende Datei und eine unlesbare Zeile sind rot),
  dazu zwei Prüfungen mit Lock-Dateien und zehn zur Allowlist. `script-tests.sh` ordnet
  die Fall-Datei der Gruppe `privacy` zu. Alle Gruppen zusammen haben 6.312 Prüfungen.
- Validator und Fall-Datei nennen den Lint wieder als zweiten Nutzer der Fälle. Der
  CHANGELOG hat `### Template` mit den Schritten aus R8.
- Belege über die Tests hinaus:
  - Alle 54 Fälle geben mit System-awk und mawk dasselbe wie der Validator.
  - Gegenproben in Kopien des Kits, je ein Fehler im Lint: ohne GitLab-Benutzer 9
    Prüfungen rot, ohne Fortsetzung 27, Anführungszeichen ohne Grenze 3, `?` ungeprüft
    3, Passwort erlaubt 3; ohne Fall-Datei und mit unlesbarer Zeile je 3.
  - Der Lint und `gitleaks dir` melden in der Fall-Datei nichts.

**Entscheidungen:**

- Die Fortsetzung liest der Lint Zeichen für Zeichen statt mit einem Suchmuster über den
  Rest der Zeile. Mit dem Suchmuster wurde er bei vielen Adressen in einer Zeile
  quadratisch (System-awk, 1.000 Adressen 0,63 statt 0,04 Sekunden); jetzt 0,06
  Sekunden, 2.000 Adressen 0,16 Sekunden.
- Ein Wert mit Teil vor der Adresse gibt auch die Adresse ab dem Benutzernamen frei. In
  der Allowlist steht er ohne URL, dort findet der Lint nur diesen Teil; der Text ist in
  der versionierten Datei ohnehin veröffentlicht.
- Ein Wert mit Benutzer und Passwort bekommt eine eigene Meldung, damit niemand ihn für
  einen Tippfehler hält.

**Abweichung vom Plan:** keine.

**Funde:**

- Selbst-Review: die quadratische Fortsetzung, behoben (siehe Entscheidungen).
- Vorhandener Fehler aus F-069: Die E-Mail-Suche des Lints ist auf langen Folgen von
  Adresszeichen quadratisch (20.000 Zeichen 1,15 Sekunden, 300.000 über vier Minuten,
  System-awk und mawk). Entscheidung des Nutzers: eigene Aufgabe F-102 statt Umbau in
  diesem Schritt.
- Unabhängiges Review, zwei Befunde, beide am Code bestätigt und behoben:
  1. Eine gemeldete Adresse mit Teil vor dem Benutzer (eine Variable wie `$GITHUB_TOKEN`
     direkt vor `@github.com` in einer URL, ebenso mit `!`, `~`, `&`, `=`, `;`, `,` oder
     `*`) ließ sich nicht freigeben (AC-3). Der Leser nimmt jetzt alles an, was der Lint
     vor der Adresse melden kann, außer `:`, `/`, `?` und `#`. Der neue Test zeigte eine
     Folgelücke: In der Allowlist selbst fand der Lint den Wert ohne URL; das löst
     `from_user`. Neuer gemeinsamer Fall mit `$TOKEN`.
  2. Ein Kommentar in `scan_emails` behauptete, `whole_address` rufe `match()` auf; er
     beschreibt jetzt die Positionen. Der gleichlautende Kommentar in `scan_ips` stimmt.

### F-093c — fertig 2026-12-02

**Umgesetzt:**

- `template-sync.sh blocklist PROJECT` (R6): Er prüft zuerst, ob `private/blocklist.txt`
  da ist, auch leer oder als Link (`exists`, nichts gelesen), dann mit
  `git check-ignore`, ob Git den Pfad ignoriert (`not-ignored`, nichts geschrieben).
  Sonst schreibt er die englischen Kommentare in eine temporäre Datei neben dem Ziel, die
  danach an ihren Platz wandert (`created`). Kopf und `usage` nennen den Befehl.
- Tests in `privacy.sh` (`run_blocklist_cases`): anlegen samt `private/`, nur
  Kommentarzeilen, kein Rest der temporären Datei, der Lint findet mit der neuen Datei
  keinen Begriff — er prüft dafür eine Kopie von ihr —, zweiter Lauf; eine vorhandene Datei — leer, mit Begriffen oder als Link
  — bleibt unverändert; ohne Ignore-Regel und ohne Git entsteht nichts; ein
  schreibgeschützter Ordner und ein harter Abbruch mitten im Schreiben hinterlassen keine
  `blocklist.txt`; Aufruf ohne oder mit fehlendem Projekt. Alle Gruppen zusammen haben
  6.378 Prüfungen.
- Skills über `/add-skill` nach R7: `new-project` § 4f bietet die Blocklist vor dem
  Personendaten-grep an und wartet, bis der Nutzer die Namen eingetragen hat; lehnt er
  ab, nennt der Abschlussbericht sie. Der Personendaten-grep läuft nur über die Dateien,
  die der Erst-Commit aufnimmt, nie über `private/`. `update-conventions` A2 Schritt 11
  prüft nur, ob die Datei da ist, und bietet sie an; der Modus `status` berichtet nur.
  Bei `not-ignored` verweisen beide auf den Abgleich der `.gitignore`. `go-public`
  Schritt 2 zählt die festen SSH-Benutzer als ganze Adresse zu den erlaubten Werten,
  dazu jetzt auch `anthropic.com` und 0.0.0.0, 127.0.0.1 und 255.255.255.255.
- README: Der Abschnitt „Private Namen sperren“ nennt das Angebot, ein neuer Absatz
  „Git-Adressen“ erklärt feste SSH-Benutzer, ganze Adresse und Allowlist, die
  Skill-Tabelle ist ergänzt. Der CHANGELOG nennt Befehl und Skills, unter `### Template`
  auch die Skill-Übersicht und den Hinweis für den Abgleich.
- Belege über die Tests hinaus: Gegenproben in Kopien des Kits — ohne die Prüfung auf
  eine vorhandene Datei 21 Prüfungen rot, ohne die Ignore-Prüfung 12, direktes Schreiben
  statt der temporären Datei 3 (seit dem Test für den harten Abbruch), ein Begriff in der
  Vorlage der Blocklist 6. Die Suche über alle Skills findet keine Stelle, die die
  Blocklist liest, zeigt oder nach Namen fragt.

**Entscheidungen:**

- Die neue Blocklist hat die Rechte 0600, wie `mktemp` sie anlegt; sie ist privat, nur
  der Nutzer liest und schreibt sie.
- Den harten Abbruch stellt ein Ersatz für `cat` nach, der eine halbe Zeile schreibt und
  den Befehl beendet. Nur so lässt sich belegen, dass die temporäre Datei eine halbe
  Blocklist verhindert.

**Abweichung vom Plan:**

- Die Skill-Übersicht im Template (`HOW-TO-CODE-WITH-CLAUDE.md`) und die Zeilen der
  README-Skill-Tabelle kamen dazu: Die Checkliste von `/add-skill` verlangt sie bei
  geänderten Pflege-Skills. Weil Template-Inhalt betroffen ist, nennt der CHANGELOG sie
  unter `### Template`.
- Mehr Tests als geplant: Link, fehlgeschlagenes Schreiben, harter Abbruch und Aufruf
  ohne Projekt.

**Funde:**

- Selbst-Review: Die Gegenprobe zeigte, dass kein Test die temporäre Datei absicherte;
  der Test für den harten Abbruch schließt die Lücke.
- Unabhängiges Review, vier Befunde, alle am Code bestätigt und behoben:
  1. Die Prüfung, dass der Lint aus der neuen Blocklist keinen Begriff liest, konnte
     nicht scheitern: Ihr Text hatte mit der Blocklist nichts gemeinsam (AC-7). Jetzt
     prüft der Lint eine Kopie der Blocklist selbst; mit einem Begriff in ihrer Vorlage
     wird die Prüfung rot.
  2. Der Personendaten-grep in `new-project` § 4f lief über den ganzen Baum, direkt nach
     dem Füllen der Blocklist, und hätte ihre Zeilen in den Gesprächsverlauf geholt
     (AC-8). Er läuft jetzt nur über die Dateien des Erst-Commits, nie über `private/`.
  3. Bei `not-ignored` nannten beide Skills nur den Grund, nicht den Weg zurück zur Regel
     (EC-10). `new-project` verweist jetzt auf die `.gitignore` aus dem Render,
     `update-conventions` auf ihren Abgleich in Schritt 4.
  4. Vorhandener Fehler: In der Liste erlaubter Werte von `go-public` fehlte
     `anthropic.com`, das jedes Template-Projekt im Co-Authored-By führt; die Greps
     hätten es gemeldet. Gleichartig fehlten 0.0.0.0, 127.0.0.1 und 255.255.255.255, die
     der Lint ebenfalls erlaubt. Alle vier stehen jetzt in der Liste.
