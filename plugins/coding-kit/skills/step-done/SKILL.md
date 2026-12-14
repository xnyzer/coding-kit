---
name: step-done
description: Nach Abschluss einer Aufgabe ausführen. Review gegen CODING-STANDARDS (ohne sie gegen drei Abschnitte der Vorlage) nach fünf Prüffragen — verständlich, einfach, sicher, lesbar, kein Workaround — samt Behebung vorhandener Fehler im berührten Code, Checks über just, unabhängiges Review durch einen nur lesenden Reviewer-Agenten mit frischem Kontext (Befunde am Code nachgeprüft, behoben oder mit Grund verworfen), Erkennungs-Backstop (neu eingeführte Frameworks ohne Fragment, Sprachen ohne Stack-Modul), Backstop für geänderte managed Dateien ohne Registry-Eintrag, Secrets-Scan, Privacy-Scan der lebenden Doku, Verbuchung in der Feature-Datei (Verlauf-Eintrag, Abnahmekriterien mit Beleg, Status IN-PROGRESS bzw. DONE, erzeugte Index-Tabelle, Vorschlag zur Reihenfolge) und Commit nach einer gemeinsamen Freigabe (Vorschau vor dem Schreiben), beim Abschluss des Features ein kurzer Graphiti-Wegweiser.
disable-model-invocation: false
user-invocable: true
---

# Abschluss-Checkliste

Eine Aufgabe oder ein Substep ist fertig — ein Feature (F-001) oder einer seiner Substeps
(F-001a); Alt-Formate (Schritt „1.2") in Texten tolerant lesen. Arbeite die Checkliste systematisch ab und
erledige jeden Punkt selbst — **außer wo ausdrücklich eine Nutzerfrage verlangt ist**.
Fasse am Ende zusammen, was du getan hast.

## 0. Projektkontext ermitteln

Lies die **Projekt-CLAUDE.md**: Sprachen (Languages-Block; Alt-Projekte: einzeilige
Doku-Sprach-Angabe), Graphiti-group_id (ohne Graphiti-Block → Graphiti überspringen;
mit Block, aber ohne MCP → Lesen still überspringen, Schreiben meldet § 6),
Sicherheits-Postur (öffentliches Repo oder Security-/Auth-Charakter, z. B.
`THREAT-MODEL.md` vorhanden → strengster Maßstab bei Secrets/Privacy). Nichts davon
hardcoden.

**Altes Format:** Hat das Projekt eine `PROGRESS.md` mit `FEATURE-INDEX`-Block, aber keine
`features/INDEX.md`, arbeitet es noch mit dem Dokumentmodell vor coding-kit 2.0.0. Dann
nichts verbuchen und nicht raten: auf die Migration per `/coding-kit:update-conventions`
verweisen. Review, Checks und Scans (Schritte 1–3) laufen trotzdem; committen nur, wenn
der Nutzer es ohne Verbuchung will.

## Kontext-Recovery

Nach Kompaktierung oder Session-Neustart: (1) Projekt-CLAUDE.md, `features/INDEX.md` und
die Feature-Datei neu lesen,
(2) `git status` + `git diff` für den tatsächlichen Arbeitsstand, (3) beim aktuellen
Punkt der Checkliste weitermachen — erledigte Arbeit nicht wiederholen.

## 1. Code-Review & Checks

- **Maßstab laden:** die `CODING-STANDARDS.md` des Projekts lesen (falls noch nicht im
  Kontext); sie gilt, auch wo sie von der Vorlage abweicht. Fehlt sie, gelten als Ersatz
  die Abschnitte Mindset, Control flow und Secure coding der Vorlage
  `${CLAUDE_PLUGIN_ROOT}/template/core/CODING-STANDARDS.md` — einmal sagen, dass dieser
  Ersatz gilt. Mit Projektdatei wird die Vorlage nicht zusätzlich herangezogen.
- **Alle in diesem Schritt geänderten/neuen Dateien** gegen den Maßstab prüfen,
  ausdrücklich nach fünf Prüffragen:
  - **verständlich:** Versteht jemand, der neu im Code ist, die Änderung ohne Erklärung?
  - **einfach:** Ist es die einfachste tragfähige Lösung, ohne Abstraktion auf Vorrat?
  - **sicher:** Eingaben an Vertrauensgrenzen geprüft, keine Injection, Zugriffe
    berechtigt, keine Secrets?
  - **lesbar:** menschenlesbarer Quelltext, nie minifiziert oder auf eine Zeile gepresst
    (auch JSON, CSS, Konfiguration)? Minifiziertes aus einem Build-Werkzeug ist kein
    Fund, von Hand bearbeitetes schon — im Zweifel melden statt umformatieren.
  - **kein Workaround:** keine Umgehung, kein `HACK`, kein „später richtig"?

  Fragen ohne Bezug entfallen (etwa „sicher" bei einem Tippfehler), „lesbar" gilt immer.
  In der Zusammenfassung das Review in einer Zeile nennen, mit dem Maßstab darin:
  „Review gegen die `CODING-STANDARDS.md`: …" bzw. „Review gegen den Ersatz aus der
  Vorlage (Mindset, Control flow, Secure coding): …".
- **Kommentar-/Docstring-Sprache** gegen den Languages-Block prüfen (ohne Block:
  englisch).
- **Verstöße direkt beheben** — nicht als Frage an den Nutzer zurückspielen.
- **Vorhandene Fehler:** Stößt das Review im berührten Code auf einen Fehler, der schon
  vorher da war (falsches Verhalten, Sicherheitslücke, roter Check, Warnung), gleich
  beheben, mit einem Test belegen und im Verlauf-Eintrag unter Funde nennen. Vorher
  fragen, wenn die Korrektur groß ist, Verhalten ändert, auf das sich anderes verlässt,
  oder in einem anderen Teil des Projekts liegt; auf Wunsch wird daraus eine F-Nummer
  vom Typ `fix`. Fehler in vendortem oder erzeugtem Code (Fremdbibliothek,
  Build-Ausgabe) nur melden — die Korrektur gehört an die Quelle.
- Checks stack-agnostisch über die just-Standardrezepte ausführen: **`just check`** ist
  das Vollgate; bei Bedarf gezielt `just test` / `just lint`. Gibt es kein justfile:
  projektübliche Checks aus CLAUDE.md/README ermitteln — nie einen Stack raten. Bei
  reinen Doku-Änderungen: interne Links und Formatierung prüfen.
- Rote Ergebnisse sofort fixen. **Nie mit roten Checks committen.** Vorbestehende rote
  Tests trotzdem fixen oder explizit melden.
- **Write-then-Verify:** Nach jedem Edit die Datei re-lesen; nichts als erledigt melden,
  was nicht per Tool-Ausgabe belegt ist.

### Unabhängiges Review

Nach dem eigenen Review und grünen Checks prüft ein zweiter Blick mit frischem Kontext:
der Agent `coding-kit:reviewer` (`${CLAUDE_PLUGIN_ROOT}/agents/reviewer.md`). Er liest nur
und kennt das Gespräch nicht — deshalb sieht er, was dem Autor selbstverständlich scheint.
Bei jeder Größe genau ein Lauf.

1. **Auftrag zusammenstellen** — nur diese Angaben, keine Zusammenfassung vom Bauen und
   keine Begründungen:
   - F-Nummer und Substep (ohne Substeps die F-Nummer allein);
   - den Diff des Schritts (`git diff HEAD`); ist er sehr groß (Richtwert: über 1500
     Zeilen), stattdessen die geänderten Dateien mit Zeilenzahlen
     (`git diff HEAD --stat`);
   - die neuen, noch nicht versionierten Dateien
     (`git ls-files --others --exclude-standard`);
   - den Maßstab: den Pfad der `CODING-STANDARDS.md` des Projekts — fehlt sie, den
     aufgelösten Pfad von `${CLAUDE_PLUGIN_ROOT}/template/core/CODING-STANDARDS.md` mit
     dem Hinweis, dass nur die Abschnitte Mindset, Control flow und Secure coding gelten.
2. **Starten:** den Agenten `coding-kit:reviewer` mit diesem Auftrag aufrufen — **ohne**
   Angabe zu Modell oder Effort: Sein Kopfblock legt beides fest, und eine Angabe beim
   Aufruf ginge vor — und seine Antwort abwarten.
3. **Befunde nachprüfen und bewerten:** Ein Befund ist ein Hinweis, kein Urteil — der
   Reviewer kennt das Gespräch nicht und kann danebenliegen. Jeden Befund zuerst selbst
   am Code nachprüfen:
   - **Trifft er zu?** Die genannte Stelle lesen, nicht nur die Beschreibung.
   - **Gleichartige Stellen:** Gilt er dort genauso, werden alle behoben, nicht nur
     die genannte. Ist eine Stelle anders, den Unterschied benennen; trifft er nur an
     einem Teil der Stellen zu, ist er teils behoben.
   - **Grundlage:** Trägt das angeführte Kriterium, die Regel des Maßstabs oder die
     Entscheidung den Befund wirklich? Widerspricht er einer Entscheidung, die im
     Gespräch fiel, aber nicht in der Feature-Datei steht, wird er mit Verweis darauf
     verworfen; die Entscheidung kommt im Verlauf-Eintrag unter Entscheidungen in die
     Datei.

   Was der Prüfung standhält, beheben — vorhandene Fehler nach der Regel oben; was nicht,
   mit Grund verwerfen. Wird ein Befund zu einem Abnahmekriterium nicht behoben, wird
   das Kriterium in Schritt 4 nicht abgehakt. Nach Korrekturen die Checks erneut;
   **kein zweiter Reviewer-Lauf** — die Korrekturen prüft das eigene Review.
4. **Liste festhalten** für die Vorschau in Schritt 5: je Befund Stelle, Art,
   Entscheidung (behoben, teils behoben oder verworfen) und worauf sie beruht — auch bei
   behobenen, etwa „am Code bestätigt; gleiche Lage in X mitbehoben" — oder „keine
   Befunde".

**Reviewer nicht verfügbar** (Agent-Werkzeug fehlt, Agent nicht geladen, Lauf bricht ab):
das ausdrücklich sagen, mit dem eigenen Review weitermachen und im Verlauf-Eintrag unter
Funde „ohne unabhängiges Review" mit Grund vermerken. Der Abschluss wird dadurch nicht
blockiert.

## 1a. Standards- und Modul-Abdeckung (Backstop)

Nur in Kit-Projekten (`.claude/template-answers` oder ein Fragment-Slot
`<!-- module:coding-standards -->` in der `CODING-STANDARDS.md`), die ein Git-Repo sind —
sonst still überspringen. Ein Schritt, der eine neue Sprache, ein Framework oder eine
Signal-Datei (z. B. `Dockerfile`) einführt, soll das nicht ohne passende Vorlage tun.

- `sh <skript> detect --changed <template> <projekt>` ausführen — `<skript>` und
  `<template>` sind `${CLAUDE_PLUGIN_ROOT}/scripts/template-sync.sh` und
  `${CLAUDE_PLUGIN_ROOT}/template` (wie `/coding-kit:choose-stack` § 0), in
  Shell-Befehlen die aufgelösten Pfade. Es meldet nur Signale, die der Arbeitsbaum
  gegenüber HEAD neu hat — vor dem Commit also die dieses Schritts — und je Treffer
  `covered`, `declined` oder `missing`, für Tools ohne Vorlage `unknown` oder `declined`,
  für einen Workspace `uncovered` (`MANIFEST.md` § Detection). Keine Zeile oder nur
  `covered`/`declined` → still weiter.
  Ohne `.claude/template-answers` prüft das Skript keine Module; dann auf die Migration
  per `/coding-kit:update-conventions` hinweisen.
- **Fragment `missing`** → **Lücke melden** und das Anhängen vorschlagen (Mechanik wie
  `/coding-kit:choose-stack`, idempotent; ohne Fragment-Slot nur melden) — inklusive
  einer **Begleithandlung**, die das Fragment verlangt, dem Eintrag in `FRAGMENTS` der
  `.claude/template-answers` und den `keep`-Zeilen für managed Dateien, die die
  Begleithandlung ändert (alles `/coding-kit:choose-stack` § Begleithandlungen); das
  gehört in denselben Schritt.
- **Modul `missing`** → melden und anbieten: das Modul nach diesem Abschluss per
  `/coding-kit:choose-stack` nachrüsten **oder** die Sprache als Werkzeugsprache
  dauerhaft ablehnen — eine Zeile `module:NAME` in der Rules-Tabelle der
  `.claude/convention-overrides.md` (was das Projekt stattdessen tut, mit Grund) und
  `keep`-Zeilen für die managed Dateien, die die Toolchain von Hand ändert; beides gehört
  in diesen Commit (sonst meldet 1b die Dateien).
- **Tool `unknown`** (eine `tool`-Zeile: das Template hat für ein neues Tool weder Modul
  noch Fragment) → melden und anbieten: **dem Template vorschlagen** — den
  Hintergrund-Skill `propose-to-template` mit dem Fund starten (Art Tool, Name,
  mise-Datei) — **oder** dauerhaft ablehnen, weil das Tool keine Konvention braucht
  (Rules-Zeile `tool:NAME` mit Grund, in diesen Commit).
- **Workspace `uncovered`** (eine `workspace`-Zeile: der Schritt macht aus dem Projekt
  einen Workspace, also mehrere Pakete in einem Repo) → nur melden, ohne Frage, Rules-Zeile
  oder Vorschlag ans Template: Die Rezepte des Moduls aus der Zeile sind für das Paket im
  Root gemacht, nur sein Lizenz-Gate prüft alle Pakete — und auch das nur, wenn das Projekt
  dieses Modul hat und der Fundort die Bedingung in der Zeile `Not covered:` von
  `<template>/modules/<modul>/MODULE.md` erfüllt; sonst sagen, dass es diese Pakete nicht
  prüft.
- **Dauerhaft ablehnen** geht auch für ein Fragment (Rules-Zeile `fragment:NAME`); danach
  meldet kein Skill den Vorschlag mehr. `*characteristic:*`-Trigger erkennt kein Skript —
  sie sind Planungsmaterie von prep-step 2a.
- Der Abschluss wird dadurch **nicht blockiert**; lehnt der Nutzer nur für diesmal ab,
  die offene Lücke im Verlauf-Eintrag (Schritt 4) vermerken, damit sie sichtbar bleibt.
- Enthält der Diff einen **neu angelegten projektlokalen Fragment-Block**
  (`fragment:NAME` ohne Katalog-Pendant) → anbieten, ihn dem Template vorzuschlagen
  (`propose-to-template` mit dem Fund starten); rein informativ, abschicken tut der
  Nutzer.

## 1b. Managed Dateien (Backstop)

Nur wenn das Projekt einen Basis-Snapshot hat (`.claude/template-base/`) — sonst still
überspringen. Ein Schritt, der eine Datei aus dem Template ändert, soll das bewusst tun
und mit Grund festhalten, nicht erst beim nächsten Template-Update auffallen.

- `sh <skript> changed <projekt>` ausführen — `<skript>` ist
  `${CLAUDE_PLUGIN_ROOT}/scripts/template-sync.sh`, in Shell-Befehlen der aufgelöste Pfad.
  Es listet die managed Dateien, die der Arbeitsbaum gegenüber HEAD berührt, mit Zustand
  und Registry-Art (Files-Tabelle der `.claude/convention-overrides.md`).
- Je Zeile `deviates` mit Registry `none` (Zeilen geändert oder gelöscht): die
  Abweichung zeigen (`git diff --no-index .claude/template-base/<Datei>.base <Datei>`)
  und anbieten: **(a)** eine Zeile mit Grund in die Files-Tabelle (Art leer, `keep` oder
  `adapt`), **(b)** die Änderung zurücknehmen, **(c)** sie dem Template vorschlagen
  (`propose-to-template` mit dem Fund starten: Datei, Diff), wenn sie allen Projekten
  nützt. Zeilen mit einer Art sind registriert — nichts melden.
- Je Zeile `extends` mit Registry `none` (nur Zeilen ergänzt): die Datei mit Zählung
  nennen und die Ergänzung zeigen (Diff wie oben). Eine Zeile ist hier freiwillig —
  anbieten, aber nicht als unregistrierte Abweichung führen; (c) gilt wie oben.
- Je Zeile `missing` mit Registry `none` (eine managed Datei gelöscht): nennen und
  anbieten: **(a)** eine Zeile mit Art `skip` und Grund — die Datei soll fehlen, der
  Abgleich legt sie dann nicht wieder an —, **(b)** die Löschung zurücknehmen
  (`git checkout -- <Datei>`).
- Steht im fünften Feld eine Zahl, hat ein Abgleich dort Hunks des Templates
  zurückgestellt: ihre Einträge aus `.claude/template-base/<Datei>.deferred` neben der
  Abweichung zeigen. Entspricht die Abweichung einem davon — der Schritt hat die
  zurückgestellte Änderung von Hand übernommen —, das sagen und dafür keine Zeile
  anbieten: Der nächste Abgleich sieht auf beiden Seiten dieselbe Änderung und räumt den
  Eintrag weg.
- Wer eine Zeile anbietet, sagt dazu, was sie bewirkt: Eine Zeile mit leerer Art oder
  `adapt` ändert keine Datei und nicht den Merge, sie dokumentiert nur den Grund; `keep`
  lässt das Projekt bei Konflikten des nächsten Abgleichs gewinnen, `skip` nimmt die
  Datei aus dem Abgleich.
- `snapshot-edited`: Den Snapshot setzen nur `/coding-kit:update-conventions`,
  `/coding-kit:new-project`, `/coding-kit:choose-stack` und `/coding-kit:choose-license`.
  War dieser Schritt ein solcher Lauf, ist die Änderung erwartet; sonst wurde der
  Snapshot von Hand geändert — als Fehler melden und das Zurücknehmen anbieten
  (`git checkout -- <Pfad>`).
- **Nicht blockierend:** Lehnt der Nutzer alles ab, geht der Abschluss weiter; eine
  unregistrierte Abweichung (`deviates`) oder gelöschte Datei (`missing`) im
  Verlauf-Eintrag (Schritt 4) vermerken.

## 2. Secrets-Scan (KRITISCH)

Vor jedem Commit-Vorschlag die Working-Tree-Änderungen **und** den Commit-Message-Entwurf
scannen — bei Security-Postur mit maximaler Schärfe:

- Echte Tokens/Bearer/Passwörter/API-Keys/private Schlüssel (PEM/JWK), private
  E-Mail-Adressen.
- Deployment-Interna: konkrete IPs, SSH-Key-Namen, Hostnames, Domains.
- Inhalte, die nach `private/` (gitignored) gehören, aber im öffentlichen Baum liegen.

**Funde sofort entfernen/maskieren** und erneut prüfen. **Kein Commit-Vorschlag, solange
etwas offen ist.**

## 3. Privacy-Scan der lebenden Doku

Zusätzlich zum Secrets-Scan: die in diesem Schritt geänderte **lebende Doku**
(Feature-Datei, `features/INDEX.md`, CLAUDE.md, README …) auf Privatinfos prüfen —
jedes Projekt muss jederzeit publishbar bleiben:

- Klarnamen, Kunden-/Arbeitgebernamen, private E-Mail-Adressen.
- Absolute lokale Pfade (`/Users/…`, `/home/…`), Rechner-/Gerätenamen, WLAN-/Share-Namen.
- Private IPs/Hostnames aus der eigenen Infrastruktur.
- Verweise auf Inhalte, die nur in `private/` existieren.

Erlaubt sind dokumentierte Platzhalter (example.com, RFC-5737-IPs wie 192.0.2.x,
GitHub-noreply-Adressen). Befunde **vor** dem Commit-Vorschlag beheben: Inhalt nach
`private/` verschieben **oder** neutral umformulieren (generische Platzhalter) — im
Zweifel den Nutzer fragen, welche Variante er will.

## 4. Verbuchung vorbereiten (Vorschau)

**Freigabe-Gate:** Jede neue oder geänderte Feature-Datei (`features/F-NNN-*.md`), jede
Änderung an `features/INDEX.md` und an den Ziel-Abschnitten im Überblick der
`CLAUDE.md` wird zuerst als Vorschau gezeigt und erst nach ausdrücklichem OK des Nutzers
geschrieben (ausgenommen: genau der zuvor freigegebene Text; die Tabelle erzeugt danach
das Skript). Lange Entwürfe (etwa ab 40 Zeilen) gehen als Datei nach `private/` und
werden nach dem Übernehmen gelöscht. In diesem Schritt also **nur vorbereiten, noch
nicht schreiben** — die Vorschau geht in Schritt 5 zusammen mit der Commit-Message an
den Nutzer.

Vorzubereiten in der Feature-Datei, in der Sprache der lebenden Doku (siehe Schritt 0);
Feldnamen, Status-Token und Kürzel bleiben englisch:

- **Verlauf-Eintrag** — je Substep einer, unter der Überschrift „F-NNNa — fertig
  JJJJ-MM-TT" (ein Feature ohne Substeps: „F-NNN — fertig JJJJ-MM-TT") im Abschnitt
  Verlauf (fehlt er, aus der Vorlage `features/F-000-template.md` anlegen), ältester
  oben:
  - **Umgesetzt:** was entstanden ist und wie es funktioniert, mit den wichtigen Dateien
    und Stellen — keine vollständige Dateiliste, die hat der Commit.
  - **Entscheidungen:** was entschieden wurde und warum, auch Nutzerentscheidungen;
    Planungsentscheidungen stehen schon unter Spezifikation und werden nicht wiederholt.
  - **Abweichung vom Plan:** was und warum (aus build-step gesammelt), oder „keine".
  - **Funde:** neue Aufgaben (→ `/coding-kit:add-feature`, eigene Freigabe), offene
    Lücken aus 1a/1b.
  Das Problem steht nur oben in der Datei — der Verlauf wiederholt es nicht.
- **Abnahmekriterien:** die des Substeps abhaken, mit Beleg in derselben Zeile
  („— belegt: Test …", „— belegt: `just check`"). Ein Kriterium ohne Beleg bleibt offen
  und wird gemeldet.
- **Status** im Kopfblock: nach dem ersten verbuchten Substep `IN-PROGRESS`; nach dem
  letzten — alle Substeps im Verlauf, **alle** Abnahmekriterien belegt — `DONE` mit
  `done:` auf heute. Ein Feature ohne Substeps (S) geht von `PLANNED` direkt nach
  `DONE`. `DONE` ist endgültig; Folgearbeit bekommt eine neue Nummer.
- **Empfohlene Reihenfolge** in `features/INDEX.md`: ist das Feature fertig, fällt es
  dort heraus; verschiebt sich sonst etwas (neue Abhängigkeit, ein Fund), eine Änderung
  vorschlagen, Stand-Datum auf heute.
- **Tabelle:** wird nach dem Schreiben per Skript erzeugt (Schritt 5) — nie von Hand.
- **Fremde Feature-Dateien:** `git status --porcelain -- features/` — liegen neue oder
  geänderte Feature-Dateien einer anderen Nummer ungesichert im Arbeitsbaum (etwa eine
  Erfassung, die keinen eigenen Commit bekam), kommen sie in die Vorschau (Schritt 5).

**Done-Prüfung** vor der Vorschau: Schritte 1–3 grün, die Abnahmekriterien des Substeps
belegt, der Verlauf-Eintrag vorbereitet, die Index-Änderungen vorbereitet. Fehlt etwas,
melden statt verbuchen.

## 5. Freigabe, Verbuchung und Commit

- **Eine Frage für beides:** die Vorschau aus Schritt 4 (Verlauf-Eintrag, abgehakte
  Abnahmekriterien, Status, Änderung der Reihenfolge), die Befundliste des unabhängigen
  Reviews (Schritt 1) und eine aussagekräftige
  Conventional-Commits-Message zeigen — Prosa in der Commit-Sprache des Projekts
  (Languages-Block; ohne Block englisch), Format-Tokens immer englisch.
  Antwortmöglichkeiten: verbuchen und committen / nur verbuchen / Änderungen am Text.
- **Fremde Feature-Dateien** aus Schritt 4 nennt dieselbe Frage, mit der Wahl für den
  Fall, dass committet wird: **eigener Doku-Commit davor** — Ablauf wie
  `/coding-kit:add-feature` § 5, mit diesen Dateien und den Änderungen an
  `features/INDEX.md`, die bis dahin vorliegen — **oder mitnehmen** in den Commit dieses
  Schritts. Liegen lassen geht hier nicht: Die Tabelle, die dieser Schritt neu erzeugt,
  führt die Dateien schon, und ohne sie wäre der Commit in sich falsch.
- **Nach OK:** Ist ein Doku-Commit davor gewählt, ihn zuerst anlegen. Dann
  Feature-Datei und `features/INDEX.md` schreiben, die Tabelle erzeugen
  (`just features-index`, ohne das Rezept `sh scripts/features-index.sh write`), alles
  re-lesen, `just check` erneut, dann (falls freigegeben) committen. **Nie automatisch
  committen** und nie ohne OK verbuchen. Einen Entwurf aus `private/` danach löschen.
- **Nie pushen, nie ältere Historie ändern** (kein Amend, kein Rebase) — gepusht wird
  nur auf ausdrückliche Bitte des Nutzers.
- Im Body Designentscheidungen kurz begründen (`Decision: X over Y because …`); hat der
  Nutzer abgewogen: „User chose X over Y because …".

### 5a. Commit-E-Mail prüfen (KRITISCH)

Vor jedem `git commit` gilt die Adresse des **Projekt-Hosts** — nie die eines anderen
Hosts, nie eine private. Welche das ist, sagt
`sh <skript> commit-email <config>/coding-kit.env <projekt>`: `<skript>` ist
`${CLAUDE_PLUGIN_ROOT}/scripts/template-sync.sh` (in Shell-Befehlen der aufgelöste Pfad),
`<config>` ist `$CLAUDE_CONFIG_DIR`, sonst `~/.claude`. Die Zeile `email` nennt Zustand,
Schlüssel und Adresse:

- `config` → diese Adresse. `legacy` → ebenso; der alte Schlüssel
  `CODING_KIT_GIT_NOREPLY_EMAIL` gilt für GitHub, bis `/coding-kit:update-conventions
  global` ihn umbenennt.
- `missing` auf GitHub (Zeile `host github`) → zur Laufzeit auflösen, nie hardcoden:
  `"$(gh api user --jq '.id')+$(gh api user --jq '.login')@users.noreply.github.com"`.
  Scheitert `gh` (nicht angemeldet), fragen.
- `missing` bei einem anderen Host oder `invalid` → nach der Adresse fragen. Auf `azure`
  gibt es keine Noreply-Adresse; gemeint ist die Adresse, mit der der Nutzer dort arbeitet
  (meist die Firmenadresse) — nie die eines anderen Hosts.

Eine erfragte Adresse muss dieselbe Form haben, die das Skript prüft — Buchstaben,
Ziffern und `. _ % + -` um ein `@`, eine Domain mit Punkt —, sonst erneut fragen. In
Befehlen steht die Adresse immer in einfachen Anführungszeichen. Dann
`git config --get user.email` vergleichen; weicht sie ab, nur im Projekt setzen:
`git config --local user.email '<adresse>'`. Eine aufgelöste oder erfragte Adresse kommt
nicht ungefragt in die Personal-Config: anbieten, sie unter dem Schlüssel des Hosts zu
speichern (`CODING_KIT_EMAIL_<HOST>`, der Host aus der Zeile `host` in Großbuchstaben) —
`sh <skript> set-global ${CLAUDE_PLUGIN_ROOT}/global/coding-kit.md
<config>/coding-kit.env <tmp>/neu 'CODING_KIT_EMAIL_<HOST>=<adresse>'` (`<tmp>` ein
frisches `mktemp -d`), nach Freigabe `cp <tmp>/neu/coding-kit.env <config>/coding-kit.env`.

Erst dann committen. Nie `--author="…"` mit einer echten E-Mail verwenden. **Warum:** in
einem öffentlichen Repo darf keine private E-Mail in Commits landen — das wäre ein
permanentes Datenleck; Aufräumen hieße `git filter-repo` + Force-Push.

### 5b. Co-Authored-By

Der Commit-Body endet mit:

```
Co-Authored-By: Claude <noreply@anthropic.com>
```

## 6. Graphiti-Wissensgraph

Nur wenn diese Verbuchung das Feature auf `DONE` setzt, und erst nach Schritt 5 — der
Graph soll nur festhalten, was der Nutzer freigegeben hat. Bleibt das Feature
`IN-PROGRESS`, schreibt step-done nichts in den Graph. (`DROPPED` und `SUPERSEDED` setzen
add-feature, prep-step und refine-requirements; den Wegweiser dafür schreiben sie. Die
Migration in update-conventions schreibt keinen.)

- `add_memory` mit der group_id aus der Projekt-CLAUDE.md, nach der Graphiti-Regel der
  globalen Kit-Regeln (Abschnitt Graphiti Memory). Ohne Graphiti-Block nichts schreiben
  — dann ist `features/INDEX.md` der Wegweiser.
- **Graph nicht erreichbar** (Block da, aber kein MCP, oder `add_memory` scheitert):
  nicht still überspringen und nicht nach `docs/notes.md` umleiten — in der
  Zusammenfassung in einem Satz melden, dass der Wegweiser nicht geschrieben wurde, mit
  seinem Text zum Nachtragen.
- Inhalt ist ein **Wegweiser**: F-Nummer, Titel, Pfad der Feature-Datei und das Ergebnis
  in wenigen Sätzen. Die Details stehen in der Feature-Datei.
- Ein Fund von allgemeinem Wert (etwa eine Stolperfalle) darf als eigene kurze Episode
  dazukommen.
