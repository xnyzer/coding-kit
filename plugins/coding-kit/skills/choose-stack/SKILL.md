---
name: choose-stack
description: Stack-Modul wählen oder nachrüsten. Modus Neuanlage empfiehlt ein Modul des mitgelieferten Templates aus der Short-Info (aktuelle Framework-Lage per Websuche verifiziert); Modus Bestandsprojekt empfiehlt ein Modul aus den Signalen des Projekts und rüstet EIN Modul nach bzw. wechselt es — mit Diff und Bestätigung je Datei. Laufende Modul-Updates macht /update-conventions, nicht dieser Skill.
disable-model-invocation: false
user-invocable: true
---

# Stack-Modul wählen / nachrüsten

**Grenze (verbindlich):** Dieser Skill macht den **Erst-Einbau oder Wechsel EINES
Moduls**. Laufende Updates bereits eingebauter Module laufen über `/update-conventions`
(via MANIFEST) — nicht hier.

## 0. Template auflösen

Das Template liegt im Plugin: **`${CLAUDE_PLUGIN_ROOT}/template`**. Es kommt mit jedem
Plugin-Update und gehört immer zur Version dieser Skills (`version` in
`${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json`) — kein Klon, kein lokaler Checkout,
kein Override. Der Pfad steht hier bereits aufgelöst; in Shell-Befehlen genau ihn
verwenden, als Umgebungsvariable gibt es `CLAUDE_PLUGIN_ROOT` nicht. Pfad und Version im
Lauf nennen. Wer am Template selbst arbeitet, startet die Session mit
`claude --plugin-dir <coding-kit-Checkout>/plugins/coding-kit` — dann kommen Skills und
Template aus dem Arbeitsstand.

Dort lesen: `MANIFEST.md` (§ Module contract und § Standards fragments — der Vertrag,
wie Teile und Fragmente angewendet werden), `modules/README.md` (verfügbare Module +
Status), `modules/standards/README.md` (Fragment-Katalog) und das `MODULE.md` des
Kandidaten.

## Modus A — Neuanlage (aus /new-project oder ohne bestehendes Projekt)

1. Aus der Short-Info den Bedarf ableiten (CLI? Web? Library? Automatisierung? iOS?).
2. **Aktuelle Lage per Websuche verifizieren** — nicht aus dem Gedächtnis: Ist die
   naheliegende Modul-Toolchain noch der sinnvolle Default für diesen Anwendungsfall?
   Gibt es einen klaren Nachfolger? (Kurz halten: 1–2 gezielte Suchen.)
3. Empfehlung: **ein** Modul mit 2–3 Sätzen Begründung + nächstbeste Alternative.
   Stubs (laut `modules/README.md`) klar als „dokumentiert, nicht ausgebaut" ausweisen —
   wer sie wählt, bekommt heute nur docs-only-Niveau plus Vorarbeit.
   „Offen/weiß noch nicht" → **docs-only** (Default).
4. **Eine** Frage: „Welches Modul?" — Default = Empfehlung.

## Modus B — Bestandsprojekt (Modul nachrüsten oder wechseln)

1. **Projektkontext:** Projekt-CLAUDE.md lesen; die Files-Tabelle der
   `.claude/convention-overrides.md` (Arten laut MANIFEST § Deviation registry — `skip`
   gilt) und geschützte Fragmente erfassen (Override-Zeile im Block; `zones` in Schritt 2
   meldet sie als `override`). Prüfen, ob schon ein Modul eingebaut ist (`MODULE` in
   `.claude/template-answers`, justfile-Kopf): Gleiches Modul aktualisieren wollen → an
   `/update-conventions` verweisen und stoppen. **Fehlen
   `.claude/template-answers` oder `.claude/template-base/`** (Projekt vor dem
   Snapshot-Vertrag): zuerst die Migration über `/update-conventions` empfehlen und
   stoppen — der Modulwechsel braucht die Basis.
   **Signale:** `sh <skript> detect <template> <projekt>` (Skript wie in Schritt 2,
   `MANIFEST.md` § Detection) zeigt, welche Module und Fragmente die Dateien des Projekts
   nahelegen. Steht das Modul nicht schon fest, auf dieser Grundlage **ein** Modul
   empfehlen (wie Modus A Schritt 3, Stubs haben keine Signale); `declined`-Zeilen sind
   frühere Entscheidungen des Projekts — nennen, nicht übergehen. Eine `tool`-Zeile
   `unknown` ist eine Sprache oder ein Werkzeug ohne Vorlage: kein Modul dafür raten —
   das bestehende Modul behalten bzw. `docs-only` empfehlen (die Sprache bleibt
   Werkzeugsprache) und anbieten, sie dem Template vorzuschlagen (Hintergrund-Skill
   `propose-to-template` mit dem Fund starten). Eine `workspace`-Zeile `uncovered` (das
   Projekt ist ein Workspace, also mehrere Pakete in einem Repo) ist nur ein Hinweis, den
   der Nutzer vor der Wahl des Moduls kennen soll: Die Rezepte des Moduls aus der Zeile
   sind für das Paket im Root gemacht, nur sein Lizenz-Gate prüft alle Pakete — und auch
   das nur, wenn der Fundort die Bedingung in der Zeile `Not covered:` seines `MODULE.md`
   erfüllt. Keine Frage, keine Rules-Zeile, kein Vorschlag ans Template. Beginnt die
   Ausgabe mit einer `slot`-Zeile, fehlt in der `CODING-STANDARDS.md` der Platz für die
   Fragmente: Auch das Modul-Fragment käme nicht an. Die Reparatur anbieten wie
   `/update-conventions` A2 Schritt 6 und in Schritt 3 ausführen, nach dem Kopieren der
   Merge-Ergebnisse und vor den Fragmenten; ohne sie sagen, dass das Modul ohne seine
   Regeln kommt.
2. **Plan zeigen:** Das Skript `${CLAUDE_PLUGIN_ROOT}/scripts/template-sync.sh` (in
   Shell-Befehlen der aufgelöste Pfad, Aufruf über `sh`) wendet den Modul-Kontrakt an
   (MANIFEST § Module contract) — nie Teile selbst einsetzen. Eine Kopie der Antworten
   mit `MODULE=<neu>` in ein Temp-Verzeichnis `<tmp>` legen, dann
   `sh <skript> render <template> <tmp>/answers <tmp>/render` und
   `sh <skript> merge <projekt> <tmp>/render <tmp>/out`. Die Klassen zeigen den Plan:
   justfile, `mise.toml`, `.gitignore`, CI und CodeQL ändern sich (`template-only`,
   `merged`, bei Projektzusätzen auch `conflict`), managed Dateien des neuen Moduls kommen
   dazu (`new`), die des Alt-Moduls entfallen (`removed`). Die seed-Dateien des Moduls
   (`files/**` mit Policy seed, z. B. Paket-Manifest und Beispielcode) liefert
   `sh <skript> render --seeds <template> <tmp>/answers <tmp>/seeds` — nur anlegen, was
   es im Projekt noch nicht gibt, nie überschreiben. Die Lizenzangaben der Paket-Dateien
   folgen dabei `LICENSE_SPDX` (bei „TBD" fehlen sie). Zum Plan gehören auch die
   Voraussetzungen des neuen Moduls (§ Voraussetzungen der Toolchain).
   - **Standards-Fragmente** (der Slot ist im Merge ausgeblendet, er läuft hier) werden im
     Slot `<!-- module:coding-standards -->` **angehängt**, nie ersetzt — immer über
     `sh <skript> zones`, nie von Hand. Der Render in `<tmp>/seeds` enthält das
     Modul-Fragment (`CODING-STANDARDS.part.md`), die Katalog-Fragmente laut
     `Standards fragments:`-Zeile des `MODULE.md` (das Sprachfragment zuerst) und
     `FRAGMENTS`. Für den Plan zeigt `sh <skript> zones <projekt> <tmp>/seeds
     <tmp>/zones`, welche davon im Slot fehlen (`new`) und welche nur das Projekt hat
     (`local`, z. B. das Modul-Fragment des Alt-Moduls). **Eingesetzt wird in Schritt 3**,
     nach dem Kopieren der Merge-Ergebnisse, mit einem frischen Lauf und den Namen der
     bestätigten Fragmente: `sh <skript> zones <projekt> <tmp>/seeds <tmp>/zones-ok
     <Name…>`. Das Skript setzt jedes an seine Stelle aus dem Render — hinter den nächsten
     Vorgänger, der im Slot steht, ohne Vorgänger an den Slot-Anfang — und ersetzt beim
     Erst-Einbau den Platzhaltertext. **Idempotent:** Ein Fragment, das schon im Slot
     steht, ist nie `new` — nie doppelt einbauen, nie erneuern (`differs` erneuert
     `/update-conventions`); die **Begleithandlung** des Fragments wird davon unabhängig
     geprüft (§ Begleithandlungen). **Eigenschafts-Fragmente**
     (`*characteristic:*`-Zeilen des Katalogs) sind in keinem `MODULE.md`
     deklariert: je Trigger fragen, ob die Eigenschaft auf das Projekt zutrifft
     _(Default: nein)_ — bei Ja kommt das Fragment vor dem Render in `FRAGMENTS` der
     Antworten-Kopie, dann gleiche Mechanik. **Ein Fragment anhängen** heißt überall so
     (auch für prep-step, step-done und update-conventions): Name in `FRAGMENTS` der
     Antworten bzw. ihrer Kopie in `<tmp>`, `render --seeds`, `zones` mit dem Namen,
     Ergebnis kopieren. **CI-Teil und Workflow-Teil:** Liegt neben dem Fragment eine
     `<name>.ci.yml`, bringt der Render ihre Jobs in `.github/workflows/ci.yml`; aus einer
     `<name>.workflow.yml` macht er die eigene Datei `.github/workflows/<name>.yml` (beides
     nur bei Host `github`). Sie kommen über den Merge dieser Dateien, also hier und in
     update-conventions, die vor dem Render `FRAGMENTS` setzen und den Snapshot nachziehen.
     Hängen prep-step oder step-done ein Fragment allein an, sagen sie dazu, dass sein
     CI-Job bzw. sein Workflow mit dem nächsten `/coding-kit:update-conventions` kommt —
     ein Merge ohne Snapshot ließe die Datei als unregistrierte Abweichung zurück.
3. **Je Datei Diff zeigen und einzeln bestätigen lassen** — dieselben Entscheidungen wie
   `/update-conventions` A2 Schritt 5 (übernehmen heißt, das Ergebnis aus `<tmp>/out`
   kopieren). Beim **Wechsel** auch das Entfernen der `removed`-Dateien des Alt-Moduls
   bestätigen lassen. Danach die Fragmente einsetzen (Schritt 2, zweiter `zones`-Lauf):
   Das neue Modul-Fragment kommt als `new` an den Slot-Anfang; den Block des Alt-Moduls
   (`local`) nach Bestätigung samt Markern entfernen — so ist es getauscht. Vorhandene
   Katalog-Fragmente bleiben stehen und werden nur aufgelistet („noch aktuell?") — auch
   das Sprachfragment des Alt-Moduls, das weiter gilt, wenn die Sprache als
   Werkzeugsprache bleibt. Entfernen ist eine Projektentscheidung, kein Automatismus.
4. **Nachziehen:** `MODULE` in `.claude/template-answers` setzen und `FRAGMENTS` laut
   § Begleithandlungen nachführen, in beide Richtungen: Was das neue Modul selbst
   deklariert, kommt heraus (z. B. sein Sprachfragment, das dort als Werkzeugsprache
   stand); ein stehen gebliebenes Katalog-Fragment, das nur das Alt-Modul deklarierte,
   kommt hinein. Dann `sh <skript> snapshot --deferred <tmp>/out <projekt> <tmp>/render
   <Ziele>` für jedes übernommene oder entfernte Ziel — sonst meldet der nächste Abgleich
   den Modulwechsel als Abweichung; Ziele mit zurückgestellten Hunks (Schritt 3,
   `/update-conventions` A2 Schritt 5) bekommen dabei die vorbereitete Basis. Lehnt die
   Rules-Tabelle der `.claude/convention-overrides.md` das neue Modul ab (`module:NAME`,
   z. B. als Werkzeugsprache), die Zeile zum Austragen anbieten — ebenso `keep`-Zeilen
   der handgebauten Toolchain, die das Modul jetzt liefert.
5. **Verifikation:** `mise install && mise lock && just setup && just check` muss grün
   sein, danach die Prüfung aus § Lock-Datei erzeugen und prüfen — der Modulwechsel
   ändert die Tools, `mise lock` nimmt neue auf und entfernt gestrichene
   (Write-then-Verify). `sh <skript> status <projekt>` zeigt danach keine neue
   Abweichung ohne Registry-Zeile. Kein Commit ohne Nachfrage;
   `.claude/template-version` wird hier **nicht** gestempelt (das macht /new-project bzw.
   /update-conventions).

## Begleithandlungen beim Fragment-Einbau

Gilt überall, wo ein Standards-Fragment in ein Projekt gelangt — Modus B, `/new-project`,
`/update-conventions` und die Vorschläge aus `/prep-step` und `/step-done`.

Manche Fragmente verlangen beim Einbau **eine Handlung am Projekt**, nicht nur den Text im
Slot — typisch dort, wo das Framework selbst in Projektdateien schreibt und die Reihenfolge
über das Ergebnis entscheidet. Deshalb vor dem Anhängen das Fragment lesen (und seine
Katalog-Zeile): Formuliert es eine Anforderung, die **beim Einbau** erfüllt sein muss und
nicht erst beim späteren Coden, im selben Schritt ausführen. Was dabei entsteht oder sich
ändert, gehört wie jede andere Dateiänderung in den Plan und wird einzeln bestätigt.
**Nichts hardcoden:** was zu tun ist, steht im Fragment, nicht hier.

Zwei Eigenheiten, die diese Prüfung von der Fragment-Mechanik trennen:

- **Unabhängig von der Idempotenz-Regel.** Liegt `fragment:NAME` schon im Slot, wird der
  Text übersprungen — die Begleithandlung wird trotzdem geprüft und bei Bedarf nachgeholt.
  Sonst bleiben Projekte ungedeckt, die das Fragment bekommen haben, bevor es die
  Anforderung enthielt.
- **Reihenfolge kann bindend sein.** Eine Begleithandlung darf vorschreiben, dass etwas
  *vor* dem ersten Lauf des Frameworks passiert, und einen Zustand benennen, den ein
  späteres Nachholen allein nicht mehr heilt (dann gehört das Aufräumen in denselben
  Schritt). Fragmente mit solcher Fallhöhe sagen das selbst — die Anweisung im Fragment
  ist maßgeblich, nicht die Zusammenfassung hier.

Ist alles erfüllt → still überspringen, nichts melden.

**Antworten und Registry** — gehören in denselben Schritt wie das Fragment selbst:

- **`FRAGMENTS`:** Ein angehängtes Fragment, das das Modul nicht selbst deklariert
  (Eigenschafts-Fragment, Katalog-Fragment für ein später eingeführtes Framework oder das
  Sprachfragment einer Werkzeugsprache),
  kommt in `FRAGMENTS` der `.claude/template-answers` — die Antworten beschreiben den Slot
  vollständig, und `/update-conventions` gleicht beides ab.
- **`keep`-Zeilen:** Ändert eine Begleithandlung **managed** Dateien (z. B. `nextjs` und
  `astro`: `tsconfig.json`, `biome.json`, justfile), je Datei eine Zeile mit Art `keep` und
  dem Fragment als Grund in die Files-Tabelle der `.claude/convention-overrides.md`.
  Template-Updates kommen dann weiter an, bei Konflikten gewinnt das Projekt — und
  `/step-done` meldet die Änderung nicht als unregistriert.

Aktuell einziger Fall im Katalog: **`nextjs`** — verlangt eine `AGENTS.md` im Projektroot,
bevor `next dev` das erste Mal läuft, weil Nexts Agent-Rules-Generator seinen Managed-Block
sonst in die `CLAUDE.md` schreibt und ihn dort bei jedem Lauf erneuert. Bedingungen und
Nachbesserung stehen im Fragment.

## Voraussetzungen der Toolchain

Gilt, wenn ein Projekt ein Modul bekommt — Modus B und `/new-project`. Manche
Toolchains brauchen etwas, das mise nicht installiert, z. B. einen Linker (MANIFEST
§ Module contract, „Prerequisites").

- Hat das `MODULE.md` des gewählten Moduls einen Abschnitt `## Prerequisites`, gehört er
  in den Plan, **vor** dessen Bestätigung und damit vor `mise install`: zuerst der Punkt
  für das Betriebssystem dieses Rechners, danach die übrigen.
- Der Nutzer installiert die Werkzeuge selbst, der Skill nie.
- Ohne diesen Abschnitt nichts zeigen.

## Lock-Datei erzeugen und prüfen

Gilt überall, wo ein Skill die Toolchain eines Projekts installiert — Modus B,
`/new-project` und `/update-conventions`. Die CI (`jdx/mise-action` auf GitHub, die
`azure-pipelines.yml` auf Azure) installiert mit `--locked`, sobald eine `mise.lock`
existiert, und braucht dafür je Tool eine Download-URL für die Plattform des Runners.
`mise install` schreibt diese Einträge nicht.

- **Erzeugen:** nach `mise install` schlicht `mise lock` — **ohne `--platform`**. Welche
  Plattformen hineingehören, steht allein in `lockfile_platforms` (`[settings]` der
  `mise.toml`, aus der Vorlage); ein Flag daneben würde die Liste doppelt führen.
  Fehlt die Einstellung (Projekt vor dem Template-Stand mit `lockfile_platforms`), kein
  Flag als Ersatz setzen, sondern auf `/update-conventions` verweisen — die
  `mise.toml` ist managed und bringt die Einstellung mit.
  Ausnahme `/new-project` (§ 4d): Es legt die Lock-Datei mit `mise lock --bump` an, vor
  `mise install` — sonst übernähme sie lokal installierte, ältere Versionen. In
  bestehenden Projekten kein `--bump`: Ein Modulwechsel hebt nicht nebenbei alle Tools.
  Das Anheben übernimmt Renovate wöchentlich, wo es läuft und `mise` ausführen darf;
  sonst hebt `mise lock --bump` von Hand an.
- **Vertrauen:** Bricht mise ab, weil die Konfiguration des Projekts nicht vertraut ist,
  den Nutzer fragen, ob er `mise trust` ausführen will — nie ungefragt vertrauen: Danach
  führt mise Teile der Projektkonfiguration aus (Umgebung, Hooks). Einzige Ausnahme:
  `/new-project` vertraut der `mise.toml`, die es gerade aus der Vorlage gerendert hat.
- **Prüfen:** `sh <skript> lock-check <projekt>` (`<skript>` =
  `${CLAUDE_PLUGIN_ROOT}/scripts/template-sync.sh`, in Shell-Befehlen der aufgelöste
  Pfad) gleicht jeden Eintrag der `mise.lock` mit `lockfile_platforms` und der Plattform
  des CI-Runners ab (`runs-on` der Workflows mit `jdx/mise-action`, der Pool der
  `azure-pipelines.yml`) — nie selbst nachzählen. Je Zeile:
  - `mise none` → das Projekt hat keine `mise.toml`: Es gibt nichts zu prüfen und nichts zu
    erzeugen, also auch kein `mise install` oder `mise lock` anbieten. Die Datei bietet der
    Merge an. Hat das Projekt eine `.mise.toml`, sagen, dass der Vertrag die `mise.toml`
    meint und diese Prüfung die andere nicht liest; sonst, dass seine Werkzeuge nicht
    festgeschrieben sind.
  - `ci-gap` (**Lücke auf der Plattform des CI-Runners**) → blockiert den Commit; die CI
    wäre rot. Ursache klären (Netz, Tool-Version ohne Release für die Plattform), nicht
    übergehen.
  - `gaps` (**übrige Lücken**) → melden und gegen die „Known limitation"-Einträge im
    `${CLAUDE_PLUGIN_ROOT}/CHANGELOG.md` abgleichen; dort dokumentierte Upstream-Lücken
    sind bekannt und blockieren nicht.
  - `ci unknown` (ein Ausdruck, dessen Werte nicht im Workflow stehen, ein self-hosted
    Runner oder auf Azure ein Pool eigener Agenten wie `pool:Default`) → nach der
    Plattform des Runners bzw. Agenten fragen und die `gaps` darauf prüfen; `ci none` →
    keine CI mit mise, Lücken blockieren nicht.
  - `lockfile missing`, `unlocked` oder `stale` → die Lock-Datei passt nicht zur
    `mise.toml`: `mise lock` (nach `mise install`), dann erneut prüfen;
    `platforms missing` → wie unter **Erzeugen**.
  - `no-url` → nichts zu tun: Backends wie `npm` oder `cargo` zeichnen keine
    Download-URL auf, `--locked` braucht keine. `complete` → in Ordnung.
- Die `mise.lock` wird mitcommittet — sie ist Projektdatei, nie Template-Inhalt.

## Rückgabe an den Aufrufer

Der Modulname (z. B. `python`, `ts-node`, `docs-only`) — für `/new-project` inklusive
`{{CODEQL_LANGUAGES}}`-Wert aus dem `MODULE.md`. In Modus B zusätzlich: Liste der
tatsächlich geschriebenen Dateien.
