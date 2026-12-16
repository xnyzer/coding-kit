---
id: F-074
title: Abhängigkeits-Updates je Projekt wählen und prüfen
type: feature
status: DONE
size: L
created: 2026-11-22
done: 2026-12-16
depends-on:
superseded-by:
---

# F-074 — Abhängigkeits-Updates je Projekt wählen und prüfen

## Erfassung

**Problem:** Dass eine `renovate.json` im Repo liegt, heißt nicht, dass Renovate läuft.
Eine Bestandsaufnahme über zehn GitHub-Repos fand Renovate nur in zwei Repos aktiv. Drei
hatten die Datei, aber die App war für sie nie freigegeben, und sie hatten 10 bis 18
offene Sicherheitswarnungen. Kein Skill prüft das nach dem Anlegen.

**Ziel:** Als Nutzer möchte ich je Projekt wählen, ob und wie Abhängigkeiten
aktualisiert werden — nichts, nur Warnungen, Sicherheits-PRs oder alle Updates —, und
dass das Kit beim Anlegen und im Abgleich prüft, ob die Wahl greift, damit Abhängigkeits-
und Sicherheitsupdates nicht unbemerkt ausbleiben.

**Lösungsskizze:**
- *Stufen:* Jedes Projekt wählt in seinen Antworten (`DEPENDENCY_UPDATES`) eine Stufe:
  nichts, nur Warnungen, Warnungen + Sicherheits-PRs (Dependabot) oder alle Updates
  (Renovate). Welche Stufen ein Git-Dienst bietet, steht in MANIFEST § Hosts.
- *Vorauswahl:* `CODING_KIT_DEFAULT_UPDATES` in der Personal-Config; der Installer
  fragt, `update-conventions global` fragt einmal nach.
- *Prüfen und einrichten:* ein Skript nach dem Muster von `repo-protection.sh` — auf
  GitHub Renovate-Aktivität, wartende Freigaben, offene Warnungen und die
  Dependabot-Schalter, die es nach Bestätigung setzt; auf Azure Branches `renovate/`.
- *new-project* fragt die Stufe, setzt die Schalter und wartet bei Renovate bis zu fünf
  Minuten nach dem Push.
- *update-conventions* schlägt Bestandsprojekten eine Stufe vor, prüft sie in jedem
  Lauf und bietet Angleichen oder einen Stufenwechsel an.
- *Ausgelagert:* Dependabot-Versionsupdates → F-122, erzeugte Dateien → F-123.

**Abhängigkeiten:** keine. F-053 und F-054 bringen Renovate für ihre Hosts mit, die
Prüfung wird so gebaut, dass sie dort andocken.

**Analysiert:** siehe Spezifikation, Absatz Grundlage.

## Spezifikation

Grundlage ist eine Bestandsaufnahme über die elf nicht archivierten GitHub-Repos eines
Kontos (2026-12-15, nur gelesen). Sechs haben eine `renovate.json`, nur in zwei läuft
Renovate (Dashboard-Issue oder PRs von `renovate[bot]`); die vier anderen — darunter ein
Projekt, das elf Tage alt ist — haben 0 bis 28 offene Dependabot-Warnungen. Auch „aktiv"
genügt nicht: Ein aktives Projekt hatte 35 offene Warnungen, weil jedes Update im Dashboard
auf Freigabe wartet. Die Warnungen waren überall an, die Dependabot-Sicherheitsupdates nur
in einem Repo. Kein Skill prüft das heute.

Geklärt per Doku und Probe:
- Die kostenlose Mend-App führt keine eigenen Befehle aus (`postUpgradeTasks`).
- Der normale `gh`-Login (Recht `repo`) liest die Dependabot-Warnungen; die Schalter für
  Warnungen und Sicherheitsupdates lesen und setzen braucht Admin-Rechte am Repo.
- Mend nennt keine Zeit für den ersten Lauf: neue Repos stündlich, ein Push stößt einen
  Lauf früher an.
- `gh issue list --author app/renovate` findet das Dashboard nicht; die Suche über den
  Titel findet es (Autor `renovate[bot]`).
- Ohne Konfigurationsdatei öffnet Renovate in einem erfassten Repo einen Onboarding-PR
  („Configure Renovate", Branch `renovate/configure`); wird er ungemergt geschlossen, lässt
  Renovate das Repo in Ruhe.
- Auf Azure DevOps legt Renovate das Dashboard als Work Item an; das Kit liest Azure nicht.

**Stufen** (Wert `DEPENDENCY_UPDATES` in den Antworten):

| Stufe | Wert | GitHub | Azure DevOps | nur Git |
|---|---|---|---|---|
| Nichts | `none` | ja | ja | ja |
| Nur Warnungen | `alerts` | Dependabot-Warnungen an, Sicherheitsupdates aus | — | — (kommt mit F-087) |
| Warnungen + Sicherheits-PRs | `security` | Warnungen und Dependabot-Sicherheitsupdates an | — | — |
| Alle Updates | `all` | Renovate (App) mit dem Kit-Preset, Warnungen an | Renovate (Lauf der Organisation oder Mend-Cloud) | — |

### Abnahmekriterien

- [x] AC-1 — Gegeben Antworten mit `DEPENDENCY_UPDATES=all` auf `github` oder `azure`,
  wenn gerendert wird, dann enthält der Render `renovate.json`; bei `none`, `alerts` und
  `security` nicht. Fehlt der Schlüssel, rendert das Projekt wie bisher (`all` auf
  `github` und `azure`, `none` auf `git`). Negativfall: Ein unbekannter Wert oder einer,
  den der Host nicht bietet (etwa `security` auf `azure`, `all` auf `git`), bricht den
  Render mit einer Meldung ab. — belegt: Gruppe `render` (Fälle „updates …“: jede Stufe
  auf `github`, `none` und `all` auf `azure`, `none` auf `git`, fehlender und leerer
  Schlüssel, unbekannte, nicht angebotene und doppelte Werte, unbekannte Bedingung im
  MANIFEST), Probe-Render aus dem Arbeitsstand je Host und Stufe.
- [x] AC-2 — Gegeben `CODING_KIT_DEFAULT_UPDATES` in der Personal-Config, wenn das Skript
  die Vorauswahl für einen Host liest, dann nennt es diesen Wert, sofern der Host ihn
  bietet; sonst die höchste Stufe des Hosts, die nicht über dem Eintrag liegt (Reihenfolge
  `none` < `alerts` < `security` < `all`), mit `unsupported` und dem Wert. Ohne Eintrag
  nennt es `all`, wo der Host es bietet, sonst `none`. Negativfall: Ein ungültiger Wert
  wird mit `invalid` und dem Wert gemeldet; vorgewählt ist dann der Wert ohne Eintrag. —
  belegt: Gruppe `host` (Fälle „default-updates …“, darunter ein Host mit Lücke in einer
  Kopie des Skripts: Wunsch `security`, Ergebnis `alerts`).
- [x] AC-2a — Gegeben die Kit-Regeln, dann steht in ihrem Kopf der Schlüssel
  `CODING_KIT_DEFAULT_UPDATES` mit einer Kommentarzeile, die die vier Werte und die
  Bedeutung von „leer" nennt; `set-global` schreibt ihn mit diesem Kommentar in die
  Personal-Config. Gegeben `install.sh`, wenn es die Personal-Config anlegt, dann fragt es
  nach dem Host die Vorauswahl ab — alle vier Stufen, mit dem Hinweis, dass der Git-Dienst
  eines Projekts sie begrenzen kann, Vorauswahl `all` — und schreibt sie über
  `set-global`. Negativfall: Eine ungültige Eingabe wird abgelehnt und die Frage
  wiederholt; endet die Eingabe vorher, gilt die Vorauswahl wie bei den anderen Fragen
  des Installers. — belegt: Gruppe `global` (`set-global` mit Kommentar, leerem und
  ungültigem Wert, Reihenfolge der Schlüssel), Gruppe `install` (Frage, Hinweis,
  ungültige Eingaben, Ende der Eingabe, Zeile samt Kommentar); Probeläufe des Installers
  mit und ohne GitHub gegen einen Stellvertreter-Ordner.
- [x] AC-2b — Gegeben ein Rechner, dessen Personal-Config den Schlüssel nicht hat, wenn
  `/coding-kit:update-conventions global` läuft, dann meldet `render-global` ihn als
  `missing`, und der Skill fragt einmal nach der Vorauswahl (die vier Stufen, Vorauswahl
  `all`) und schreibt sie nach Freigabe über `set-global`. Negativfall: Ein bewusst leerer
  Wert (`empty`) gilt als Antwort, es kommt keine Frage; `status` fragt nicht und schreibt
  nichts. — belegt: `update-conventions global` gegen einen Stellvertreter-Ordner in einer
  echten Sitzung mit dem Arbeitsstand: fehlender Schlüssel → eine Frage mit den vier
  Stufen und Vorauswahl `all`; bewusst leerer Wert → keine Frage; Gruppe `global`
  (`render-global` meldet `missing`, `empty`, `set`).
- [x] AC-3 — Gegeben ein Projekt auf `github` mit angemeldetem `gh`, wenn das Prüfskript
  `check` läuft, dann nennt es zeilenweise: Repo, Stufe, ob Renovate aktiv ist (Dashboard
  von `renovate[bot]` mit Nummer und Datum der letzten Änderung, sonst Zahl der
  Update-PRs von `renovate[bot]`), einen offenen Onboarding-PR, die Zahl der Updates, die
  im Dashboard auf Freigabe warten, Warnungen an/aus, die Zahl offener Warnungen,
  Sicherheitsupdates an/aus/pausiert, Issues an/aus — und als Letztes `ok` oder
  `mismatch` mit den Abweichungen von der Stufe. Es ändert nichts. Negativfall: Eine
  `renovate.json` ohne Dashboard und ohne Update-PR gilt nicht als aktiv; ein Issue
  „Dependency Dashboard" von jemand anderem als `renovate[bot]` zählt nicht; ein
  Onboarding-PR zählt nicht als Aktivität. — belegt: Gruppe `updates` (Dashboard,
  fremdes Dashboard, Update-PRs, keins von beidem, Onboarding-PR, alle Zeilen in ihrer
  Reihenfolge, kein schreibender Aufruf); echter, nur lesender Lauf über die elf eigenen
  Repos, deckungsgleich mit der Bestandsaufnahme vom 2026-12-15.
- [x] AC-4 — Gegeben eine Abweichung bei den Schaltern auf `github`, wenn das Prüfskript
  `apply` läuft, dann setzt es Warnungen und Sicherheitsupdates auf den Zielstand der
  Stufe (`alerts`: Warnungen an, Sicherheitsupdates aus; `security`: beide an; `all`:
  Warnungen an, Sicherheitsupdates aus, sobald Renovate aktiv ist), liest danach zurück
  und endet nur dann erfolgreich, wenn der Stand passt. Negativfall: Bei `none` ändert es
  nichts; verweigert GitHub eine Änderung, endet es mit Fehler und der Meldung von GitHub.
  — belegt: Gruppe `updates` (je Stufe, Reihenfolge Warnungen vor Sicherheitsupdates,
  verspätete Übernahme, Verweigerung, Änderung ohne Wirkung, keine Admin-Rechte); echte
  Läufe an einem Wegwerf-Repo mit `security` (auch von ausgeschalteten Warnungen aus),
  `alerts` und `none`.
- [x] AC-5 — Gegeben ein Projekt auf `azure` mit Stufe `all`, wenn `check` läuft, dann
  sucht es mit den normalen Git-Zugangsdaten nach Branches `renovate/` auf `origin`
  (`git ls-remote`): Treffer → aktiv; keiner → `unknown`, nie „nicht aktiv", denn mit
  Freigabe im Dashboard entstehen keine Branches. Kein `az`, keine Frage nach einem Token.
  Negativfall: Ohne Remote oder wenn `ls-remote` scheitert, meldet es `unknown` und endet
  ohne Fehler. — belegt: Gruppe `updates` mit lokalem Bare-Repo als `origin` (mit und ohne
  Branches `renovate/`, ein Branch `chore/renovate/…` zählt nicht, ohne `origin`,
  unerreichbarer `origin`, kein Aufruf von `gh`).
- [x] AC-6 — Gegeben ein Projekt auf `git` (oder einem Host ohne Zeile für Stufen), wenn
  `check` läuft, dann meldet es nur die Stufe `none` und `ok` und ruft weder `gh` noch
  das Netz. Welche Stufen ein Host bietet und wie sie eingerichtet und geprüft werden,
  steht in MANIFEST § Hosts; Skills und Skript lesen dort bzw. verzweigen nach dem Host,
  sodass F-053 und F-054 nur ihre Zeile und ihren Zweig ergänzen. — belegt: Gruppe
  `updates` (Fall `git` ohne einen Aufruf von `gh`), Gruppe `host` (`template-sync.sh
  updates` auch für einen erkannten Host ohne Stufen), MANIFEST § Hosts.
- [x] AC-7 — Gegeben new-project, dann fragt Schritt 2 nach dem Host die Stufe — nur die,
  die der Host bietet, Vorauswahl nach AC-2 — und der Plan nennt Stufe und Schalter. Auf
  `github` setzt 4c die Schalter per `apply` (Teil der Plan-Bestätigung). Bei `all` auf
  `github` prüft der Skill nach dem ersten Push bis zu 5 Minuten alle 30 Sekunden; ist
  Renovate aktiv, nennt der Bericht das. Sonst nennt er die zwei möglichen Gründe (App für
  dieses Repo nicht freigegeben; erster Lauf steht noch aus), den Link zu den
  App-Einstellungen und was „All repositories" gegenüber „Only select repositories"
  bewirkt, und bietet an: **erneut prüfen** oder **später** (der nächste Abgleich prüft).
  Das Projekt gilt in jedem Fall als angelegt; der Abschlussbericht nennt eine offene
  Prüfung. Negativfall: Bei `none` setzt er keinen Schalter und wartet nicht; auf `azure`
  wartet er nicht, der Bericht nennt, woran man Renovate im Web erkennt. — belegt:
  Trockenlauf in einer echten Sitzung mit dem Arbeitsstand (`claude -p --plugin-dir`):
  Frage 2 nach dem Host mit Vorauswahl `all`, auf `azure` nur `none` und `all`; der Plan
  nennt Stufe und Schalter; bei `none` kein Schalter und kein Warten; Ende vor
  „Ausführen?". Das Warten nach dem Push steht im Skill-Text; ein echter Lauf mit neuem
  Repo steht aus.
- [x] AC-8 — Gegeben ein Abgleich (A2 Schritt 2), wenn `DEPENDENCY_UPDATES` fehlt, dann
  schlägt er einen Wert vor — `renovate.json` vorhanden → `all`; sonst nach den Schaltern
  (Sicherheitsupdates an → `security`, Warnungen an → `alerts`); sonst die Vorauswahl nach
  AC-2; auf `git` `none` — und trägt ihn nach Bestätigung ein, vor dem Rendern. Ebenso A3
  Schritt 1 bei der Migration. Negativfall: Ohne Bestätigung bleibt der Schlüssel leer,
  der Render folgt AC-1 (wie bisher), und der nächste Lauf fragt wieder. — belegt:
  `status` an einem echten Projekt mit `renovate.json` ohne Stufe: Vorschlag `all`, das
  Projekt danach unverändert; Skill-Text A2 Schritt 2 (Vorschlag auch, wenn `check`
  scheitert) und A3 Schritte 1 und 4.
- [x] AC-9 — Gegeben `check` meldet `mismatch`, dann bietet der Abgleich je Abweichung an:
  **angleichen** (Vorauswahl; Schalter per `apply`), **Stufe ändern** oder **diesmal
  nicht**. Ist bei `all` Renovate nicht aktiv: Gründe und Link wie AC-7, dazu **erneut
  prüfen**, **Stufe ändern** oder **diesmal nicht**. Will der Nutzer ohne Anlass die Stufe
  wechseln, sagt er es beim Aufruf; der Wechsel ändert die Antworten, der Render bietet
  `renovate.json` als `new` bzw. `removed` an (Schritt 4), danach `apply`. Jede
  Entscheidung kommt ins Protokoll des Laufs. Negativfall: `status` berichtet nur und
  schreibt nichts, auch keinen Schalter. — belegt: Abgleich an einem Klon ohne Remote mit
  `Stufe none` beim Aufruf: Antwortzeile und `renovate.json` als `removed`, die Prüfung
  übersprungen; `status` am echten Projekt nennt die Angebote ohne Frage und schreibt
  nichts; Gruppe `updates` (`--answers` für den Stand in `<tmp>`).
- [x] AC-10 — Gegeben ein Abgleich oder `status`, dann steht im Bericht eine Zeile zur
  Stufe: Stufe, Zustand, bei Renovate auf `github` Datum der letzten Dashboard-Änderung,
  wartende Freigaben und offene Warnungen (beide nur, wenn mehr als null). Negativfall:
  Bei `none` steht dort nur die Stufe. — belegt: `status` am echten Projekt: Zeile zur
  Stufe mit Zustand, Renovate, Warnungen und Sicherheitsupdates; Skill-Text A2 Schritt 2,
  Berichtszeile.
- [x] AC-11 — Gegeben die Doku, dann erklärt das README des Kits in einem Abschnitt die
  vier Stufen, Renovate gegenüber Dependabot (und dass nie beide dieselbe Aufgabe haben),
  was auf GitHub, Azure DevOps und „nur Git" geht, die Vorauswahl über
  `CODING_KIT_DEFAULT_UPDATES` und den Stufenwechsel über den Abgleich; der Abschnitt
  „Renovate-Preset", die Tabelle der Git-Dienste und die Personal-Config verweisen darauf.
  MANIFEST § Answers (Schlüssel), § Hosts (Stufen je Host, Einrichten, Prüfen) und die
  Bedingung für `renovate.json` (§ Policies, Core-Tabelle) beschreiben den Vertrag;
  `docs/renovate-preset.md` ersetzt „bewusst nicht gescriptet" durch die Prüfung.
  Negativfall: `just check` scheitert, wenn MANIFEST und Template nicht zusammenpassen
  (Validator kennt die neue Bedingung). — belegt: README-Abschnitt
  „Abhängigkeits-Updates“ mit Verweisen aus Renovate-Preset, Git-Diensten, Azure DevOps,
  den Aufrufen von update-conventions und der Personal-Config; `docs/renovate-preset.md`;
  MANIFEST (F-074a, F-074b); Validator und Gegenprobe aus F-074a.

### Randfälle

- EC-1 — `gh` nicht angemeldet → Schritt übersprungen mit Hinweis `gh auth login`
  (Host-Regel); der Lauf geht weiter.
- EC-2 — Issues im Repo abgeschaltet → Renovate kann kein Dashboard anlegen; aktiv nur
  über Update-PRs, keine Zahl wartender Freigaben; der Bericht nennt es.
- EC-3 — Keine Admin-Rechte (etwa ein fremdes Repo) → Schalter `unreadable`; ihre Prüfung
  und `apply` entfallen mit Hinweis, Renovate und offene Warnungen werden trotzdem
  gelesen, soweit erlaubt.
- EC-4 — Stufe `all`, Renovate nicht aktiv, Dependabot-Sicherheitsupdates an → kein
  Angebot zum Abschalten, bis Renovate läuft; der Bericht nennt sie als Übergang.
- EC-5 — Dashboard offen, aber seit mehr als 30 Tagen unverändert → aktiv mit Datum und
  dem Hinweis, im Dashboard das Kästchen für einen neuen Lauf anzuhaken; ändert es sich
  danach nicht, erfasst die App das Repo vermutlich nicht mehr.
- EC-6 — Stufe ≠ `all`, aber die App erfasst das Repo (Onboarding-PR offen oder
  Renovate aktiv) → `mismatch`; Empfehlung: den Onboarding-PR ungemergt schließen oder
  das Repo in den App-Einstellungen abwählen.
- EC-7 — `.github/dependabot.yml` vorhanden → der Bericht nennt es; bei `all` mit
  Hinweis auf doppelte PRs. Die Entscheidung Dependabot statt Renovate regelt F-122.
- EC-8 — Renovate-Konfiguration unter anderem Namen (`.renovaterc`,
  `.github/renovate.json` …) → zählt für den Vorschlag in AC-8 nicht; die Frage kommt wie
  ohne Datei, und der Bericht nennt die Datei.
- EC-9 — Host-Wechsel (A6) auf einen Host, der die Stufe nicht bietet → der Wechsel fragt
  nach einer Stufe des neuen Hosts, bevor er rendert.

### Nicht-Ziele

- Dependabot-Versionsupdates (`dependabot.yml`) als Alternative zu Renovate → F-122.
- Regel für erzeugte Dateien, die Bot-PRs rot machen → F-123.
- Stufe „Nur Warnungen" ohne Host (lokaler Scan) → F-087.
- GitLab und Forgejo → F-053, F-054 (je eine Zeile in § Hosts und ein Zweig im Skript).
- Die Renovate-App installieren oder für ein Repo freigeben — bleibt ein Klick des
  Nutzers; mit normalem Token gibt es dafür keine Schnittstelle.
- GitHub Advanced Security for Azure DevOps — kostenpflichtig, das Kit kann es weder
  setzen noch prüfen; das README nennt es.
- Updates im Dashboard freigeben, PRs mergen oder schließen — das tut das Kit nie.
- new-project schreibt nicht in die Personal-Config; die Vorauswahl setzen nur der
  Installer, `update-conventions global` und der Nutzer von Hand.

### Tests

- AC-1, AC-11 (Vertrag): Gruppe `render` — `renovate.json` je Stufe und Host, fehlender
  Schlüssel, ungültiger und nicht angebotener Wert; Validator in `just check`.
- AC-2: neue Fälle wie bei `default-host` (Eintrag, kein Eintrag, ungültig, nicht
  angeboten, je Host).
- AC-2a: Gruppe `install` (Frage, ungültige Eingabe, Ende der Eingabe, Zeile samt
  Kommentar in der erzeugten Personal-Config); Gruppe `global` für `set-global` und
  `render-global` mit dem neuen Schlüssel.
- AC-2b: Gruppe `global` (`missing`, `empty`, `set`); manuell ein Lauf
  `update-conventions global` gegen einen Stellvertreter-Ordner (`global <ordner>`).
- AC-3 bis AC-6: neue Gruppe für das Prüfskript mit nachgebautem `gh` (Muster
  `protection.sh`): aktiv über Dashboard, über PRs, nicht aktiv, fremdes Dashboard,
  Onboarding-PR, Issues aus, keine Admin-Rechte, `apply` je Stufe samt Zurücklesen und
  Verweigerung, `none`, Azure mit und ohne Branches (lokales Bare-Repo als `origin`),
  `git`. Die Gegenprobe mit eingebauten Fehlern wie bei F-073.
- AC-3 (echt): `check` gegen eigene Repos, nur lesend, Ergebnis gegen die
  Bestandsaufnahme oben.
- AC-4 (echt): `apply` an einem Wegwerf-Repo — nur nach deiner Freigabe, danach löschen.
- AC-7 bis AC-10: manuell — `status` an einem echten Projekt (nur lesend); ein Abgleich
  an einem Klon im Scratchpad mit vorbereiteten Antworten; new-project im Trockenlauf.

### Einbettung

- MANIFEST § Answers, § Hosts, § Policies und Core-Tabelle; der Validator.
- `template-sync.sh`: Render-Bedingung für `renovate.json`, Vorauswahl aus der
  Personal-Config (neben `default-host`); `template-sync.sh` bleibt ohne Netz.
- Neues Skript unter `plugins/coding-kit/scripts/` (prüfen, einrichten) nach dem Vorbild
  von `repo-protection.sh`.
- Skills: new-project (Schritte 2, 3, 4c, nach dem Push, Abschlussbericht);
  update-conventions (A2 Schritt 2 und 4, `status`, A3 Schritte 1 und 4, A6, Teil G:
  G1 und G2).
- Kit-Regeln (`plugins/coding-kit/global/coding-kit.md`, Kopf mit den Schlüsseln) und
  `install.sh`.
- README (neuer Abschnitt, Renovate-Preset, Git-Dienste, Personal-Config),
  `docs/renovate-preset.md`, CHANGELOG mit `### Template`, Plugin-Version.
- Folge-Nummern: F-122 (Dependabot-Versionsupdates), F-123 (erzeugte Dateien); F-053 und
  F-054 bekommen je einen Punkt (unten); F-087 bringt auf `git` die Stufe `alerts` — seine
  Skizze („ersetzt die Renovate-Prüfung") passe ich bei dessen prep-step an.
- Kein Widerspruch zu Zielen, Nicht-Zielen oder Rahmenbedingungen: Die Skripte bleiben
  POSIX-Shell und awk, GitHub-Teile fallen ohne GitHub weg.

### Offene Fragen

Keine blockierende.

### Entscheidungen

- 2026-12-15 — Stufen statt Pflicht: Jedes Projekt wählt `none`, `alerts`, `security`
  oder `all`; das Kit prüft, ob die Wahl greift. Die Skizze wollte Renovate für jedes neue
  Projekt verlangen; entschieden für die Wahl, weil das Kit keinem Nutzer ein Werkzeug
  aufzwingen soll.
- 2026-12-15 — Zuschnitt: Dependabot-Versionsupdates → F-122, erzeugte Dateien → F-123.
- 2026-12-15 — Die Stufe steht in den Antworten (`DEPENDENCY_UPDATES`), weil sie über
  Dateien entscheidet und nur eine gespeicherte Wahl prüfbar ist; verworfen: Registry
  (der Renderer liest sie nicht) und Ableiten (Wahl und Fehler wären nicht zu
  unterscheiden).
- 2026-12-15 — Vorauswahl aus der Personal-Config (`CODING_KIT_DEFAULT_UPDATES`), ohne
  Eintrag `all`, wo der Host es bietet. Bietet der Host den Eintrag nicht, gilt die
  höchste Stufe darunter, nie eine höhere als gewünscht.
- 2026-12-15 — Festgelegt wird die Vorauswahl beim Einrichten (der Installer fragt nach
  dem Host) und auf bestehenden Rechnern einmal in `update-conventions global`; der
  Schlüssel steht mit Kommentar und den möglichen Werten in den Kit-Regeln und kommt so
  über `set-global` in die Personal-Config — derselbe Weg wie beim Standard-Host.
  Verworfen: new-project merkt sich die Wahl (neuer Schreibweg in die Personal-Config) und
  „nur von Hand" (der Schlüssel bliebe meist unbekannt).
- 2026-12-15 — new-project wartet nach dem Push bis zu 5 Minuten und bietet dann
  „erneut prüfen" oder „später" an. Einen Stufenwechsel bietet es nicht an — der läuft
  wie jeder Wechsel über den Abgleich, sonst bräuchte new-project einen zweiten Commit.
- 2026-12-15 — Das Kit setzt die Dependabot-Schalter nach Bestätigung selbst und liest
  nach (Muster Repo-Schutz).
- 2026-12-15 — Stufenwechsel über den normalen Abgleich, ohne eigenes Argument.
- 2026-12-15 — Die Ersatz-Sicherheitsupdates der Skizze („an, solange kein aktives
  Renovate") entfallen: Wer Sicherheits-PRs ohne Renovate will, wählt `security`. Es
  bleibt nur der Übergang aus EC-4.
- 2026-12-15 — Auf Azure gibt es `none` und `all`; GitHub Advanced Security for Azure
  DevOps wird keine Stufe, weil das Kit es weder setzen noch prüfen kann.
- 2026-12-15 — Ein eigenes Skript statt eines Befehls in `template-sync.sh`: Es ruft
  GitHub auf wie `repo-protection.sh`, `template-sync.sh` bleibt ohne Netz.
- 2026-12-16 — F-074d nimmt zwei Punkte aus dem Bau von F-074a auf: die Template-Texte,
  die Renovate ohne Bedingung nennen, und die Zahl der `key`-Zeilen in explain-level.
  Beide gehören zur Einführung der Stufen; eine eigene Nummer lohnt nicht.

## Plan

**Größe:** L — ein neues Skript mit eigener Testgruppe, Änderungen an `template-sync.sh`,
MANIFEST, Installer und Kit-Regeln, zwei Skills und das README: rund 20 Dateien und deutlich
über 500 Zeilen. Dazu kommt Unsicherheit, die sich erst am echten GitHub zeigt (wann
Renovate zum ersten Mal läuft, was GitHub beim Setzen der Schalter antwortet).

**Ansatz:** Was sich am Repo feststellen lässt, stellt ein Skript fest; die Skills fragen
und erklären. Die Stufe ist ein Wert der Antworten wie `HOST`: Der Renderer entscheidet
damit über `renovate.json`, das neue Skript `dependency-updates.sh` prüft damit das Repo
und richtet die Dependabot-Schalter ein — nach dem Muster von `repo-protection.sh`
(`check` liest nur, `apply` ändert und liest zurück). Welche Stufen ein Host bietet,
steht in MANIFEST § Hosts und im Skript als eine Liste je Host; `just check` vergleicht
beide. Ein neuer Host (F-053, F-054) ergänzt die Zeile, die Liste und einen Zweig im
Skript.

Verworfen:
- Die Prüfung in `template-sync.sh`: Das Skript bleibt ohne Netz.
- Die Prüfung als reine Anweisung in den Skills, mit `gh`-Aufrufen im Text: Zwei Skills
  müssten dieselben Abfragen kennen, nichts davon wäre getestet — und die Abfrage, die das
  Dashboard nicht findet (`--author app/renovate`), zeigt, wie leicht das schiefgeht.
- Warten im Skript (`--wait`): new-project ruft `check` bis zu zehnmal im Abstand von 30
  Sekunden auf. So bleibt das Skript ohne Zeitsteuerung und schnell testbar.

Alle Substeps kommen in die Version 3.22.0. Das CHANGELOG bekommt einen Abschnitt
`### Template`: Die Antwort `DEPENDENCY_UPDATES` ist neu, und `renovate.json` hängt an der
Stufe; Projekte ohne den Wert rendern wie bisher, bis der Abgleich ihn vorschlägt.

### F-074a — Stufe in den Antworten, Render und Vorauswahl

Zuerst die Tests, die rot sein müssen, dann der Code.

- **MANIFEST:** § Answers `DEPENDENCY_UPDATES`; § Hosts eine Spalte „Dependency updates"
  statt „Renovate" (Stufen je Host, wie sie eingerichtet und geprüft werden); § Policies
  die Bedingung `updates:LEVEL`; in der Core-Tabelle `renovate.json` mit `updates:all`.
- **`template-sync.sh`:** Der Render liest die Stufe (fehlt sie: `all` auf `github` und
  `azure`, `none` auf `git`), verweigert unbekannte und nicht angebotene Werte und
  wendet `updates:` an. Neuer Befehl `default-updates ENV HOST` neben `default-host`.
  `set-global` und `render-global` kennen `CODING_KIT_DEFAULT_UPDATES`.
- **Kit-Regeln:** die Zeile des Schlüssels mit Kommentar im Kopf von
  `global/coding-kit.md`.
- **`install.sh`:** die Frage nach dem Host, Schreiben über `set-global`.
- **Validator:** kennt `updates:` und vergleicht die Stufen je Host mit MANIFEST § Hosts.
- **Tests:** Gruppen `render`, `global`, `install` und die Fälle von `default-host`;
  Gegenprobe durch eingebaute Fehler.
- **Probe:** aus dem Arbeitsstand je Host und Stufe rendern; ein Probelauf des Installers
  gegen einen Stellvertreter-Ordner.
- `plugin.json` und CHANGELOG 3.22.0, README-Zeilen zu Installer und Personal-Config.
- Erfüllt AC-1, AC-2, AC-2a und von AC-11 den Vertrag im MANIFEST.

### F-074b — Prüfskript `dependency-updates.sh`

- **`check PROJECT`:** liest `HOST` und Stufe aus den Antworten. Auf `github` über `gh`:
  Dashboard über die Titelsuche (Autor `renovate[bot]`), Update-PRs und Onboarding-PR von
  `renovate[bot]`, Issues an/aus, wartende Freigaben im Dashboard, Warnungen und
  Sicherheitsupdates, offene Warnungen (mit Seiten über 100 hinaus). Auf `azure`
  `git ls-remote` nach `renovate/`. Auf `git` nur die Stufe. Zeilen, Zustände und
  Exit-Codes im Kopf des Skripts, wie bei `repo-protection.sh`.
- **`apply PROJECT`:** nur `github`; setzt die Schalter auf den Zielstand der Stufe und
  liest zurück (AC-4, EC-4).
- **Tests:** neue Datei `tests/template-sync/updates.sh` mit Gruppe `updates` und
  nachgebautem `gh` (Muster `protection.sh`), Azure mit einem lokalen Bare-Repo als
  `origin`; Zuordnung in `scripts/script-tests.sh`. Gegenprobe.
- **Echt:** `check` gegen eigene Repos, nur lesend, verglichen mit der Bestandsaufnahme.
  `apply` an einem Wegwerf-Repo — Anlegen, Setzen und Löschen nenne ich vorher einzeln und
  führe sie erst nach deiner Freigabe aus.
- CHANGELOG 3.22.0, README-Zeile zum Skript.
- Erfüllt AC-3 bis AC-6; EC-1 bis EC-6.

### F-074c — new-project

- **Über /add-skill:** Schritt 2 fragt nach dem Host die Stufe (`default-updates`),
  Schritt 3 nennt sie im Plan, 4b schreibt sie in die Antworten, 4c setzt die Schalter
  (`apply`), nach dem Push wartet der Skill bei `all` auf `github` (bis zu zehnmal `check`
  im Abstand von 30 Sekunden) und bietet danach „erneut prüfen" oder „später" an; der
  Abschlussbericht nennt Stufe und Ergebnis, auf `azure` woran man Renovate im Web
  erkennt.
- **Probe:** new-project im Trockenlauf in einer echten Sitzung (`--plugin-dir`, ohne
  Schritte nach außen).
- CHANGELOG 3.22.0.
- Erfüllt AC-7; EC-1.

### F-074d — update-conventions und Doku

- **Über /add-skill:** A2 Schritt 2 schlägt bei fehlendem Wert eine Stufe vor, prüft sie
  (`check`) und bietet Angleichen, Stufe ändern oder Diesmal nicht an, samt Protokoll;
  Schritt 4 nimmt `renovate.json` bei einem Wechsel als `new` bzw. `removed`; `status`
  berichtet nur; A3 Schritte 1 und 4, A6 (EC-9); G1 und G2 fragen die Vorauswahl einmal
  nach (AC-2b).
- **Doku:** README-Abschnitt zu den Stufen (Renovate gegenüber Dependabot, je Git-Dienst,
  Vorauswahl, Wechsel); Verweise aus „Renovate-Preset", der Tabelle der Git-Dienste und
  der Personal-Config; `docs/renovate-preset.md`.
- **Template-Texte:** Sätze, die Renovate ohne Bedingung nennen („Renovate keeps the
  dependencies fresh"), so fassen, dass sie für jede Stufe stimmen — in den
  `CODING-STANDARDS.part.md` von python und ts-node, den Kommentaren zur `mise.toml` in
  den justfiles (core und Module) und in `mise.toml`, in `azure-pipelines.yml`; die
  Hinweise in den `MODULE.md` passend dazu. CHANGELOG mit `### Template`.
- **explain-level (über /add-skill):** Die Prüfung nach dem Schreiben spricht von „den drei
  `key`-Zeilen"; `render-global` meldet seit F-074a auch `CODING_KIT_DEFAULT_UPDATES`.
- **Probe:** `status` an einem echten Projekt (nur lesend); ein Abgleich an einem Klon im
  Scratchpad ohne Remote (Vorschlag der Stufe, `renovate.json` bei einem Wechsel, der
  Host-Schritt als übersprungen); `update-conventions global` gegen einen
  Stellvertreter-Ordner.
- CHANGELOG 3.22.0.
- Erfüllt AC-2b, AC-8 bis AC-11; EC-6 bis EC-9.

**Erkennung:** entfällt — keine neuen Frameworks, Dependencies, Sprachen oder Toolchains.
**Neue Config:** der Antwort-Schlüssel `DEPENDENCY_UPDATES`, der Schlüssel
`CODING_KIT_DEFAULT_UPDATES` der Personal-Config. **Dependencies:** keine neuen (`gh`,
`git`, POSIX-Shell, awk). **GitHub-Schnittstellen:** Issue-Suche, Issues, Pull Requests,
`vulnerability-alerts`, `automated-security-fixes`, `dependabot/alerts` und die
Repo-Angaben — mit dem normalen `gh`-Login.

## Verlauf

### F-074a — fertig 2026-12-16

**Umgesetzt:**
- Neue Antwort `DEPENDENCY_UPDATES` mit den Stufen `none`, `alerts`, `security`, `all`.
  Der Render bringt `renovate.json` nur bei `all` (Bedingung `updates:all` in der
  Core-Tabelle) und lehnt Werte ab, die keine Stufe sind oder die der Host nicht bietet.
  Ohne Wert gilt `all`, wo der Host es bietet, sonst `none` — Projekte rendern wie bisher.
- Welche Stufen ein Host bietet, steht in MANIFEST § Hosts (Spalte „Dependency updates“,
  darunter je Host Einrichten und Prüfen) und in `template-sync.sh` als `HOST_UPDATES`.
  Der Validator vergleicht beide, dazu die Stufen in § Answers, die Bedingung der
  Core-Tabelle und den Kommentar in den Kit-Regeln.
- `template-sync.sh default-updates ENV HOST` nennt die Vorauswahl aus
  `CODING_KIT_DEFAULT_UPDATES`, begrenzt auf die Stufen des Hosts. `set-global` schreibt
  den Schlüssel mit dem Kommentar aus den Kit-Regeln, `render-global` meldet ihn als
  `set`, `empty` oder `missing`.
- Der Installer fragt die Stufe nach Host und Commit-Adresse ab (Vorauswahl `all`).

**Entscheidungen:**
- Die Stufen je Host stehen im Skript als eine Liste (`HOST_UPDATES`) statt in
  `case`-Zweigen: F-053 und F-054 ergänzen je einen Eintrag.
- Ein leerer Wert zählt wie ein fehlender. So bleibt ein Projekt, das den Vorschlag des
  Abgleichs ablehnt, beim bisherigen Render (AC-8).
- `render-global` führt den Schlüssel in einer eigenen Liste (`REPORTED_KEYS`): Die Regeln
  lesen ihn nicht, ein Skill soll ihn aber nachfragen können.
- Der Installer fragt die Stufe direkt nach Host und Commit-Adresse, weil der Host sie
  begrenzt.
- Nutzerentscheidung: Die Template-Texte, die Renovate ohne Bedingung nennen, und die
  Zahl der `key`-Zeilen in explain-level kommen nach F-074d (Plan und Entscheidungen
  ergänzt).

**Abweichung vom Plan:**
- Dazugekommen: Der Kopf der Kit-Regeln sagt jetzt, dass Host und Stufe neuer Projekte
  ohne Abgleich gelten — der alte Satz stimmte schon für den Host nicht. Die
  Abschlussmeldung des Installers nennt die Stufe.
- Den Namen des Prüfskripts trägt F-074b im MANIFEST nach.

**Funde:**
- Vorhandener Fehler, behoben: Ein Wert aus zwei Namen wie „azure git“ ging als
  Standard-Host durch (`set-global`, `default-host`, Installer), ebenso ein Erklär-Niveau
  wie „junior fortgeschritten“, das `render-global` still als `junior` renderte. Eine
  gemeinsame Prüfung (`one_of`) lehnt beides ab, mit Tests.
- Unabhängiges Review, drei Befunde, alle am Code bestätigt und behoben: Das MANIFEST
  sagte, bei `all` warne der Host weiter — auf Azure warnt nichts; es fehlte, wie die
  Stufen geprüft werden; der Fehler beim Erklär-Niveau.
- Gegenprobe mit 15 eingebauten Fehlern in Skript, Installer und Vertrag: alle entdeckt.
- Bis F-074d gibt `render-global` eine vierte `key`-Zeile aus, die `update-conventions
  global` (G2) und explain-level noch nicht kennen: vor F-074d nicht pushen.

### F-074b — fertig 2026-12-16

**Umgesetzt:**
- `plugins/coding-kit/scripts/dependency-updates.sh` mit `check` und `apply`; Zeilen,
  Zustände und Exit-Codes stehen im Kopf des Skripts. Auf `github` liest `check` über
  `gh`: das Dashboard (Titelsuche, Autor `renovate[bot]`, wartende Freigaben an den
  Markern `<!-- approve-branch=`), sonst die Update-PRs, den Onboarding-PR, Issues,
  Warnungen samt Zahl der offenen (über alle Seiten) und die Sicherheitsupdates; zuletzt
  `ok` oder `mismatch` mit den Abweichungen. Auf `azure` sucht es per `git ls-remote`
  Branches `refs/heads/renovate/*`, auf `git` meldet es nur die Stufe.
- `apply` setzt auf `github` erst die Warnungen, dann die Sicherheitsupdates auf den
  Stand der Stufe und liest danach zurück, bei einer verspäteten Übernahme bis zu fünfmal.
- `template-sync.sh updates PROJECT` nennt Host und Stufe eines Projekts; das Prüfskript
  liest sie dort. MANIFEST § Hosts nennt das Skript.
- Neue Testgruppe `updates` mit nachgebautem `gh`, lokales Bare-Repo für Azure.

**Entscheidungen:**
- Host und Stufe kommen aus dem neuen Befehl `template-sync.sh updates`, damit die
  Stufen je Host nur in `HOST_UPDATES` stehen.
- Die Admin-Rechte liest das Skript aus den Repo-Angaben: Die beiden Schalter antworten
  ohne Rechte mit 404 wie ausgeschaltet.
- Ein Dashboard gilt als laufendes Renovate, auch wenn es älter als 30 Tage ist (EC-5);
  Update-PRs nur, solange die letzte Änderung höchstens 30 Tage zurückliegt — ältere
  sind Geschichte.
- `apply` bei `all` endet erfolgreich, sobald die Schalter stimmen, auch wenn Renovate
  noch nicht läuft: Die App freizugeben bleibt der Klick des Nutzers.
- Bei `none` prüft `check` keine Schalter, nur Spuren von Renovate (EC-6); auf Azure prüft
  es nur bei `all`.
- Fehlt `HOST` in den Antworten, nimmt `updates` den Host des Remotes wie der Befehl
  `host`, nicht `github` wie der Render: So wird ein Projekt auf einem anderen Server
  nicht auf Renovate geprüft.

**Abweichung vom Plan:**
- Dazugekommen: der Befehl `template-sync.sh updates`; die Zeilen `host` und `level` am
  Anfang, das Datum der Update-PRs, der Hinweis `stale`, die Ergebnisse `unknown`
  (Azure ohne Branches) und `skipped gh-login` (EC-1).
- Zeitlimit und Abbruch bei TF401019 für `git ls-remote` stehen wie in `remote-check`
  auch im Prüfskript, rund 20 gleiche Zeilen; ein gemeinsames Hilfsskript lohnt dafür
  nicht.

**Funde:**
- Unabhängiges Review, vier Befunde: alte Update-PRs zählten für immer als laufendes
  Renovate, und das Muster `renovate/*` traf auch `chore/renovate/…` — beide am Code
  bestätigt, behoben, mit Tests; der Kopf von `updates` behauptete „wie der Render“ und
  der des Skripts Exit 1 bei Git-Fehlern — Text korrigiert, das Verhalten von `updates`
  mit Grund beibehalten (siehe Entscheidungen).
- Gegenprobe mit 15 eingebauten Fehlern: alle entdeckt, nachdem der nachgebaute `gh`
  eine verspätete Übernahme erst nach dem Einschalten zählt (vorher fiel das fehlende
  Warten nicht auf). Die beiden Korrekturen aus dem Review sind ebenso gegengeprüft.
- Ungetestet: ein echtes Azure DevOps (nur ein lokales Bare-Repo). Ob GitHub beim
  Einschalten der Warnungen verzögert antwortete, zeigte der echte Lauf nicht; das Warten
  belegt der Test.
- Das Wegwerf-Repo löscht der Nutzer im Web.

### F-074c — fertig 2026-12-16

**Umgesetzt:**
- new-project, Schritt 2.2: fragt nach dem Host die Stufe der Abhängigkeits-Updates —
  Vorauswahl über `template-sync.sh default-updates`, nur die Stufen des Hosts, je mit
  einem Satz; auf `git` entfällt die Frage. Die folgenden Fragen rücken eine Nummer
  weiter.
- Schritt 3 nennt Stufe und Schalter, die Bestätigung des Plans gibt sie frei; 4b schreibt
  `DEPENDENCY_UPDATES` in die Antworten; 4c setzt die Schalter per
  `dependency-updates.sh apply` (nicht bei `none`; ein Fehler gilt als übersprungen).
- Nach dem Push bei `all` auf `github`: bis zu zehn Prüfungen mit 30 Sekunden Pause
  dazwischen, mit festen Ausgängen — Prüfung gescheitert, `gh` nicht angemeldet,
  Renovate läuft, Renovate läuft noch nicht (Gründe, Weg zu den App-Einstellungen,
  „erneut prüfen" oder „später").
- Der Abschlussbericht nennt Stufe und Ergebnis, auf `azure` bei `all`, woran man
  Renovate im Web erkennt.

**Entscheidungen:**
- Läuft Renovate und hatte GitHub die Sicherheitsupdates eingeschaltet, ruft der Skill
  `apply` noch einmal auf — mit dem Plan freigegeben —, damit Renovate und Dependabot
  nicht dieselbe Aufgabe haben.
- Den Weg zu den App-Einstellungen nennt der Skill als Klickweg aus der GitHub-Doku; die
  Adresse steht daneben.
- Fällt das Projekt in 4a auf `git` zurück (kein `gh`-Login, Azure-Adresse abgelehnt),
  gilt `none`.

**Abweichung vom Plan:**
- Die Fragen in Schritt 2 sind neu nummeriert, die Stufe ist 2.2; dazugekommen ist das
  zweite `apply`, sobald Renovate läuft.
- Der Trockenlauf lief nicht interaktiv (`claude -p` mit Lese-Werkzeugen und `sh`, ohne
  Schreiben, `git` und schreibende `gh`-Aufrufe), auf Wunsch des Nutzers durch Claude;
  ohne Nutzer stellt der Skill die Fragen nicht einzeln, die Frage nach der Stufe kam per
  Folgeaufruf.

**Funde:**
- Unabhängiges Review, drei Befunde, alle am Text bestätigt und behoben: „die Warnungen
  bleiben an" galt auch für Azure; Pausen und Zeitlimit der Schleife reichten nicht für
  zehn Prüfungen; eine gescheiterte Prüfung endete in „Renovate läuft noch nicht".
- Ungetestet: das Warten nach dem Push in einem echten Lauf mit neuem Repo.

### F-074d — fertig 2026-12-16

**Umgesetzt:**
- update-conventions, A2 Schritt 2: neuer Block „Abhängigkeits-Updates" —
  `dependency-updates.sh check`, Vorschlag einer fehlenden Stufe (`renovate.json` →
  `all`, sonst nach den Schaltern, sonst die Vorauswahl, auf `git` `none`), je Abweichung
  angleichen (`apply`), Stufe ändern oder diesmal nicht, Hinweise zu EC-4 bis EC-8, eine
  Berichtszeile; `status` berichtet nur. Neues Argument `Stufe <stufe>` für einen Wechsel
  ohne Anlass; `renovate.json` kommt dann in Schritt 4 als `new` bzw. `removed`, `apply`
  folgt nach Schritt 5.
- A3 bezieht die Stufe in die Antworten ein und läuft die Prüfung mit; A6 fragt nach einer
  Stufe des neuen Hosts (EC-9); G1/G2 fragen einmal nach `CODING_KIT_DEFAULT_UPDATES`.
- explain-level zählt nur noch seine drei Werte.
- `dependency-updates.sh --answers FILE` für den Stand in `<tmp>`.
- Template: Die Standards-Fragmente von python und ts-node und `azure-pipelines.yml`
  versprechen Renovate nur bei `all`; die `MODULE.md` entsprechend.
- README-Abschnitt „Abhängigkeits-Updates" mit den Verweisen, `docs/renovate-preset.md`.

**Entscheidungen:**
- Der Wechsel ohne Anlass läuft über das Argument `Stufe <stufe>`, nicht über freien Text:
  Ein einzelnes Wort ist ein Projektname, und `all` liegt einen Buchstaben neben `alle`.
- Beim Wechsel weg von `all` warnt der Skill vorher vor dem Onboarding-PR, den die App
  ohne `renovate.json` öffnet.
- Die Beschreibung im Frontmatter von update-conventions bleibt, sie ist fast an der
  Grenze von 1536 Zeichen.

**Abweichung vom Plan:**
- Dazugekommen: `--answers` im Prüfskript (fehlte seit F-074b, siehe Funde), das Argument
  `Stufe <stufe>` und die Warnung vor dem Onboarding-PR.
- Die Proben liefen nicht interaktiv (`claude -p --plugin-dir`, nur Lese-Werkzeuge und
  `sh`): `global` gegen einen Stellvertreter-Ordner, `status` an einem echten Projekt,
  der Abgleich an einem Klon ohne Remote. Ohne Probe, nur im Skill-Text: A3 und A6.

**Funde:**
- Vorhandene Lücke aus F-074b, behoben: `dependency-updates.sh` nahm kein `--answers`,
  obwohl die Authoring-Doku es für Skripte verlangt, die Dateien unter `.claude/` lesen;
  ein Abgleich hätte nach einem Stufenwechsel die alten Antworten geprüft. Mit Tests.
- Vorhandene Lücke, mitbehoben: Eine Migration (A3) lief von A2 Schritt 2 nur die
  Erkennung, ohne den Repo-Schutz; jetzt auch ihn und die Abhängigkeits-Updates.
- Unabhängiges Review, fünf Befunde, alle am Text bestätigt und behoben: zwei
  `set-global`-Aufrufe in denselben Ordner in G2 (jetzt einer mit `--rename-legacy`);
  ein Fehler von `check` überging den Vorschlag der Stufe; die Stufe beim Aufruf war kein
  Argument; die Migration ohne Prüfung; ein Satz in `docs/renovate-preset.md`, der Renovate
  ohne Bedingung nannte.
- Ein echter `new-project`-Lauf mit Warten nach dem Push steht weiter aus (F-074c).
