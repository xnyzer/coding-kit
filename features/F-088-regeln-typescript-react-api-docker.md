---
id: F-088
title: Regeln für TypeScript, React, API, Docker und Dependencies ergänzen
type: change
status: DONE
size: L
created: 2026-11-22
done: 2026-12-11
depends-on:
superseded-by:
---

# F-088 — Regeln für TypeScript, React, API, Docker und Dependencies ergänzen

## Erfassung

**Problem:** Dem Standards-Katalog und den Kernregeln fehlen allgemeine Regeln, die jedes
Projekt sonst selbst findet, oft erst nach einem Umbau. In einem Downstream-Projekt
verglich das Frontend die Fehlertexte der API. Das vertrug sich nicht mit der Übersetzung
und kostete einen eigenen Refactor. Eine `.dockerignore` mit bloßen Namen ließ sieben
Build- und Abhängigkeitsordner der Workspaces ins Image. Ein Wächter im Dockerfile blieb
grün, weil ein vom Host mitkopiertes Build-Ergebnis die Prüfung erfüllte.

**Ziel:** Die Fragmente und die Kernregeln enthalten diese Regeln, sodass jedes Projekt sie
mit dem Abgleich bekommt. Gleich bleiben der Fragment-Vertrag im MANIFEST und die
Abschnittsnummern der `CODING-STANDARDS.md` (vgl. F-083).

**Lösungsskizze:**
- `typescript-lang` (Sprachregeln, nicht das Toolchain-Fragment von ts-node):
  - kein `enum`, stattdessen ein Union-Typ oder ein `as const`-Objekt;
  - `type` für Unions und Kompositionen, `interface` für Objektformen;
  - nie `@ts-ignore`; `@ts-expect-error` nur mit einem Kommentar, der den Grund nennt;
  - keine Default-Exporte, außer wo ein Framework oder Werkzeug einen verlangt (Seiten,
    Layouts, Config-Dateien).
- `react`: Event-Handler heißen `handle…`, Callback-Props `on…`. Jeder asynchrone Handler
  fängt Fehler ab und zeigt sie an (Toast oder Feldfehler), nie still verschluckt.
- `api-design`: Die Fehlerhülle trägt einen stabilen, maschinenlesbaren Code, etwa einen
  Übersetzungsschlüssel. Der Text ist für Menschen und darf sich ändern. Heute schreibt
  das Fragment nur die Hülle `{ error, details? }` vor. Neu: `{ code, error, details? }`.
- `docker`:
  - In der `.dockerignore` steht vor einem Muster, das einen Datei- oder Ordnernamen
    nennt, `**/`. Ein bloßer Name greift nur auf oberster Ebene, `dist` schließt also
    `backend/dist` nicht aus. Ein Muster mit Pfad bleibt, wie es ist.
  - Eine `.dockerignore` wird gemessen, nicht gelesen: Ein Wegwerf-Image kopiert den
    Kontext, dann die Liste ansehen.
  - Der Healthcheck nutzt ein Werkzeug, das das Basis-Image mitbringt (Alpine hat `wget`,
    kein `curl`).
- Kernregeln §8: eine kurze Prüfung vor jeder neuen Dependency — gepflegt, wie tief die
  Kette, Lizenz, bekannte Advisories, und ob ein paar eigene Zeilen reichen.
- Die `biome.json` des Moduls ts-node schaltet `noEnum` und
  `useConsistentTypeDefinitions` ein; `@ts-ignore` meldet das Preset schon,
  `noDefaultExport` bleibt aus. Das Fragment des Moduls nennt das Gate, `typescript-lang`
  den Grund.
- Verworfen:
  - Ein eigenes Fragment `quality-process` (Dependency-Aufnahme, Review, Änderungsklassen,
    Bugfixes, Tests). Es doppelt die Kernregeln §1, §8 und §10 und das Review in
    step-done, das jede Änderung mit denselben fünf Prüffragen und einem unabhängigen
    Reviewer prüft. Ein vereinfachtes Review für „geringe“ Änderungen wäre ein
    Rückschritt. Die tragfähigen Teile gehen nach §8 (hier) und in F-089.
  - Destructuring in der Signatur auf drei Felder begrenzen. §3 begrenzt schon die
    Parameter auf drei.
  - `pnpm deploy --prod` für Produktions-Images. Das ist pnpm-spezifisch und eine Frage
    für F-076.

**Abhängigkeiten:** keine.

**Noch zu analysieren:** geklärt, siehe Spezifikation (Grundlage, Entscheidungen).

## Spezifikation

Grundlage, geprüft am 2026-12-11 am Code, in der Doku von Docker, Node und Biome und mit
Messungen im Scratchpad:
- `.dockerignore`, gemessen mit Docker 29.7.2 (ein Wegwerf-Image kopiert den Kontext):
  `dist` schließt nur `./dist` aus, `backend/dist` und `a/b/dist` bleiben im Image;
  `**/dist` schließt alle drei aus, auch auf oberster Ebene; ein Muster mit Pfad
  (`backend/dist`) trifft nur diesen Pfad. Die Docker-Doku: `**` steht für beliebig viele
  Ordner, auch für null.
- Node: Type-Stripping ist stabil und an, Node 26 hat `--experimental-transform-types`
  entfernt. Eine Datei mit `enum` (ebenso Namespaces mit Code, Parameter-Properties,
  Import-Aliase) bricht mit `ERR_UNSUPPORTED_TYPESCRIPT_SYNTAX` ab. Das Modul ts-node
  verlangt Node ab 26 (`engines`). Build (`tsc`) und Tests (vitest) übersetzen `enum`
  weiterhin; der Grund trifft Dateien, die Node direkt startet.
- Biome 2.6.8 mit der `biome.json` des Moduls (Preset `recommended`):
  - `noTsIgnore` ist an: `@ts-ignore` scheitert schon heute am Gate. Eine Regel, die für
    `@ts-expect-error` einen Grund verlangt, hat Biome nicht.
  - `noConstEnum` ist an und meldet `const enum`.
  - `style/noEnum`, `style/useConsistentTypeDefinitions` und `style/noDefaultExport` gibt
    es, keine ist im Preset. `noEnum` meldet `enum`, nicht `declare enum` (beschreibt
    fremden Code) und nicht die Nutzung eines importierten `enum`.
    `useConsistentTypeDefinitions` (Standard `interface`) meldet nur `type X = { … }`;
    Unions, Schnittmengen (`A & { … }`), Mapped Types und `{}` bleiben erlaubt. Ihre
    Korrektur gilt als unsicher: `biome check --write` (`just format`) wendet sie nicht
    an, erst mit `--unsafe`.
  - Die Domain `next` schaltet nur zusätzliche Regeln ein; eine Ausnahme für
    Default-Exporte kennt sie nicht.
  - Für die React-Regeln gibt es keine stabile Regel; `noFloatingPromises` ist nursery.
- TypeScript 7.0.2 kennt `erasableSyntaxOnly` und meldet `enum` damit als Fehler.
- `alpine` hat `wget` (busybox), kein `curl` (gemessen).
- Die Seed-Dateien des Moduls haben weder `enum` noch `type X = { … }`; die managed
  `vitest.config.ts` hat einen Default-Export, den vitest verlangt.
- `api-design` gilt auch für Python- und Go-Dienste (Signale `pypi:`, `go:`); seine
  Regeln bleiben sprachneutral.
- §8 der Kernregeln besteht aus Spiegelstrichen; ein neuer verschiebt keine Nummer.

**Stories**, nach Priorität:
1. Wer ein Projekt mit Modul ts-node hat, bekommt `enum` und Objektformen als `type` vom
   Gate gemeldet, mit dem Grund im Fragment, statt es erst bei einem Umbau zu bemerken.
2. Wer eine API baut, gibt jedem Fehler einen stabilen Code, und der Client entscheidet
   danach; eine Übersetzung oder ein neuer Text bricht nichts.
3. Wer ein Image baut, schließt Build-, Abhängigkeits- und Secret-Dateien in jeder Tiefe
   aus und weist es am Kontext nach.
4. Wer eine Dependency aufnehmen will, prüft sie vorher mit fünf Fragen.
5. Wer ein React-Frontend baut, erkennt Handler an ihrem Namen und sieht jeden Fehler
   eines asynchronen Handlers.

**Regeln mit Beispielen:**
- R1 — Kein `enum` (`typescript-lang`; Gate `noEnum`). Beispiele: `type Status = "open" |
  "closed"`; ein `as const`-Objekt mit abgeleitetem Typ. Gegenbeispiel: `enum Status {
  Open = "open" }` → Gate rot.
- R2 — `interface` für Objektformen, `type` für Unions und Kompositionen (Gate
  `useConsistentTypeDefinitions`). Beispiele: `interface User { id: string }`, `type Id =
  string | number`, `type Admin = User & { role: "admin" }`. Gegenbeispiel: `type User =
  { id: string }` → Gate rot.
- R3 — Nie `@ts-ignore`; `@ts-expect-error` nur mit dem Grund im selben Kommentar (das
  Gate prüft das Erste, das Zweite steht nur im Text). Beispiel: `// @ts-expect-error:
  the library types lack the v2 option`. Gegenbeispiel: `// @ts-expect-error` allein.
- R4 — Keine Default-Exporte, außer wo ein Framework oder Werkzeug einen verlangt
  (Seiten und Layouts von Next.js, Config-Dateien wie `vitest.config.ts`); nur Text.
  Beispiel: `export function greet()`. Gegenbeispiel: `export default function greet()`
  in einem Modul der Anwendung.
- R5 — React: Event-Handler heißen `handle…`, Callback-Props `on…`; ein asynchroner
  Handler fängt Fehler ab und zeigt sie an (Toast oder Feldfehler). API-Fehler werden über
  ihren Code übersetzt, nie über ihren Text. Beispiel: `<Form onSubmit={handleSubmit}>`
  mit Fehlerpfad. Gegenbeispiel: `onClick={async () => { await save(); }}` ohne
  Fehlerpfad; ein leerer `catch`.
- R6 — Fehlerhülle `{ code: string, error: string, details?: object }`: `code` ist
  Pflicht und stabil (etwa ein Übersetzungsschlüssel), `error` ist Text für Menschen und
  darf sich ändern; Clients entscheiden nur nach `code`. Beispiel: `{ "code":
  "auth.token_expired", "error": "Session expired" }`. Gegenbeispiele: eine Antwort ohne
  `code`; `if (body.error === "Session expired")` im Client.
- R7 — `.dockerignore`: Ein Muster, das nur einen Datei- oder Ordnernamen nennt, beginnt
  mit `**/`; ein Muster mit Pfad bleibt. Beispiele: `**/dist`, `**/node_modules`,
  `**/.env`. Gegenbeispiel: `dist` schließt `backend/dist` nicht aus.
- R8 — Eine `.dockerignore` wird gemessen, nicht gelesen: ein Wegwerf-Image kopiert den
  Kontext (`FROM busybox`, `COPY . /ctx`), dann die Dateien darin auflisten. Ein Wächter
  im Dockerfile, der ein Build-Ergebnis prüft, beweist nur etwas, wenn der Kontext das
  Build-Ergebnis des Hosts ausschließt. Gegenbeispiel: die Datei nur lesen.
- R9 — Der Healthcheck nutzt ein Werkzeug, das das Runtime-Image hat. Beispiel: Alpine
  → `wget`. Gegenbeispiele: `curl` in einem Alpine-Image; ein Image ohne Shell
  (distroless) mit einem Healthcheck über ein Shell-Werkzeug.
- R10 — §8: Vor jeder neuen Dependency fünf Fragen: gepflegt? Wie tief die Kette?
  Lizenz erlaubt? Bekannte Advisories? Reichen ein paar eigene Zeilen? Beispiel: eine
  geprüfte Bibliothek für Datumsrechnung. Gegenbeispiel: ein Paket mit eigener Kette für
  eine Zeile Formatierung.

### Abnahmekriterien

- [x] AC-1 — Gegeben das Fragment `typescript-lang`, dann enthält es R1 bis R4, jede mit
  ihrem Grund; R1 nennt Node, das `enum` nicht direkt ausführt, R4 die Ausnahmen für
  Frameworks und Config-Dateien. Negativfall: Das Sprachfragment nennt kein Werkzeug
  (Biome); das Gate beschreibt das Fragment des Moduls. — belegt: Fragment gelesen; die
  Suche nach „biome“ und „vitest“ darin bleibt ohne Treffer.
- [x] AC-2 — Gegeben ein frisch gerendertes ts-node-Projekt, wenn `just check` läuft,
  dann ist es grün; mit einer Datei, die ein `enum` oder `type X = { … }` deklariert,
  scheitert es mit `noEnum` bzw. `useConsistentTypeDefinitions`. Negativfall: Unions,
  Schnittmengen, Mapped Types, `as const`-Objekte und die `vitest.config.ts` mit
  Default-Export bleiben grün. — belegt: im Scratchpad ein ts-node-Projekt gerendert,
  `pnpm install`, `just check` grün (Exit 0); Probedateien mit `enum` und
  `type X = { … }` scheitern an `noEnum` bzw. `useConsistentTypeDefinitions` (Exit 1),
  Union, Schnittmenge, Mapped Type und `as const` bleiben grün; Render-Tests „ts-node:
  Biome refuses enum“ und „… wants interfaces for object shapes“ in `just check`.
- [x] AC-3 — Gegeben das Fragment des Moduls ts-node, dann nennt es die Gate-Regeln
  (`noExplicitAny`, `noEnum`, `useConsistentTypeDefinitions`, `noTsIgnore` aus dem
  Preset) und verweist für den Grund auf `typescript-lang`; die `MODULE.md` sagt in den
  Wartungshinweisen, warum `noDefaultExport` aus bleibt. Negativfall: Die Fragmente
  `nextjs` und `astro` bleiben unverändert. — belegt: Fragment und `MODULE.md` gelesen;
  `git diff --stat` nennt weder `nextjs.md` noch `astro.md`.
- [x] AC-4 — Gegeben das Fragment `react`, dann enthält es R5. Negativfall: keine
  Lint-Regel und keine Bibliothek für Toasts als Pflicht. — belegt: Fragment gelesen;
  ein ts-node-Projekt mit den Fragmenten `react` und `api-design` gerendert, die neuen
  Zeilen stehen in seiner `CODING-STANDARDS.md`.
- [x] AC-5 — Gegeben das Fragment `api-design`, dann schreibt es die Hülle aus R6 vor,
  mit `code` als Pflicht und stabil und dem Satz, dass Clients nur nach `code`
  entscheiden. Negativfall: `error` bleibt Text, ein Client, der `error` liest, bleibt
  gültig; die Regel bleibt sprachneutral. — belegt: Fragment gelesen; im selben Render
  steht die Hülle `{ code: string, error: string, details?: object }`.
- [x] AC-6 — Gegeben das Fragment `docker`, dann enthält es R7 bis R9 mit dem gemessenen
  Grund und der Probe. Negativfall: `docker.ci.yml` bleibt unverändert; keine Regel zu
  `pnpm deploy`. — belegt: Fragment gelesen; den Befehl aus dem Fragment wörtlich
  ausgeführt: Mit bloßem `dist` und `.env` landen `backend/dist` und `backend/.env` im
  Kontext, mit `**/` nur der Quellcode; mit eigener `<Dockerfile>.dockerignore` misst die
  Probe-Datei denselben Kontext wie das echte Build; `git diff --stat` ohne
  `docker.ci.yml`; keine Regel zu `pnpm deploy`.
- [x] AC-7 — Gegeben die Kernregeln, dann hat §8 einen Spiegelstrich mit den fünf Fragen
  aus R10. Negativfall: Nummern und Überschriften der Abschnitte bleiben; kein Fragment
  `quality-process`. — belegt: §8 gelesen; die 13 Überschriften `## ` vor und nach der
  Änderung gleich; kein Fragment `quality-process` in `modules/standards/`.
- [x] AC-8 — Gegeben ein ts-node-Projekt aus dem gepushten Stand, wenn es abgeglichen
  wird, dann bekommt es die neue `biome.json` und die Fragment-Texte, und der
  CHANGELOG-Eintrag unter `### Template` sagt, dass `enum` und `type X = { … }` danach am
  Gate scheitern und wie man sie behebt (`biome check --write --unsafe` für die
  Typ-Regel, `enum` von Hand) oder die alte `biome.json` als Abweichung behält. Die
  Version liegt über dem gepushten Stand. Negativfall: Eine eigene Änderung an anderen
  Zeilen der `biome.json` bleibt nach dem Abgleich erhalten. — belegt: Abgleich eines
  Projekts aus 3.14.2 mit `react`, `api-design` und `docker` im Scratchpad
  (`base-from-history`, `snapshot`, `merge`, `zones`): unverändert kommen `biome.json`
  und `CODING-STANDARDS.md` als `template-only`, alle fünf geänderten Fragmente als
  `differs`; mit eigener `lineWidth` und eigener Zeile in §8 kommen beide als `merged`,
  eigene Zeilen und neue Regeln stehen drin; CHANGELOG 3.15.0 gelesen; `plugin.json`
  3.15.0, `just version-rule` OK.

### Randfälle

- EC-1 — Bestandsprojekt mit `enum` → nach dem Abgleich rot; der Abgleich zeigt den Diff
  der `biome.json`, der Nutzer passt den Code an oder behält die alte Fassung mit einer
  `keep`-Zeile und Grund.
- EC-2 — Projekt mit eigener `biome.json` → Drei-Wege-Merge: die neuen Regeln kommen
  dazu, eigene Zeilen bleiben; bei einem Konflikt entscheidet der Nutzer.
- EC-3 — Seiten, Layouts und Config-Dateien mit Default-Export → kein Befund, weil
  `noDefaultExport` aus bleibt; die Textregel nennt die Ausnahme.
- EC-4 — Ein `enum` aus einer fremden Bibliothek oder ein `declare enum` → erlaubt; die
  Regel gilt für eigene Deklarationen. `const enum` meldet schon heute `noConstEnum`.
- EC-5 — Eine `.env` in einem Unterordner → mit `**/.env` ausgeschlossen; mit einem
  bloßen `.env` landete sie samt Secrets im Image.
- EC-6 — Ein Image ohne Shell (distroless, scratch) → kein `wget` oder `curl`; der
  Healthcheck läuft über das Programm selbst oder im Orchestrator.
- EC-7 — Ein unerwarteter Serverfehler → ein allgemeiner Code (etwa `internal`), nie die
  interne Meldung (§7 bleibt).

### Nicht-Ziele

- Kein `noDefaultExport` im Gate und keine Ausnahmelisten je Framework; kein
  `erasableSyntaxOnly` in der tsconfig.
- Keine Lint-Regeln für React (nursery) und keine Bibliothek für Toasts.
- Keine automatische Prüfung der `.dockerignore` in der CI und kein Rezept dafür;
  Fragmente bringen keine Rezepte (vgl. F-104).
- `pnpm deploy --prod` und alles zu Workspaces → F-076; Test-Regeln → F-089; ein
  Werkzeug für bekannte Lücken → F-087.
- Keine verschachtelte Hülle und kein Problem Details (RFC 9457).

### Tests

- AC-1, AC-4 bis AC-7: Texte gelesen; Überschriften `## ` der `CODING-STANDARDS.md` vor
  und nach dem Diff gleich; Zeilenbreiten mit python; `just check` (Marker, Validator).
- AC-2: im Scratchpad ein ts-node-Projekt rendern, `pnpm install`, `just check` grün;
  Probedateien mit `enum` und `type X = { … }` rot, mit Union, Schnittmenge, Mapped Type
  und `as const` grün. Dazu ein Render-Test in `tests/template-sync/render.sh`: Die
  gerenderte `biome.json` trägt beide Regeln als `error`.
- AC-3: gelesen; `git diff --stat` ohne `nextjs.md` und `astro.md`.
- AC-8: Abgleich im Scratchpad (`base-from-history` mit dem gepushten Stand, `snapshot`,
  `merge` gegen den neuen Render), einmal mit unveränderter und einmal mit eigener
  `biome.json`; CHANGELOG gelesen; `just version-rule --since origin/main`.
- Alle: `just check-all` unter dash und bash, mit System-awk und mawk.

### Einbettung

Berührt: `template/modules/standards/` (`typescript-lang.md`, `react.md`,
`api-design.md`, `docker.md`, in `README.md` die Spalte Covers von `typescript-lang`),
`template/core/CODING-STANDARDS.md` (§8), im Modul ts-node `files/biome.json` (managed),
`CODING-STANDARDS.part.md` und `MODULE.md`, `tests/template-sync/render.sh`, CHANGELOG
mit `### Template` und `plugin.json`. Das MANIFEST bleibt: keine Datei kommt dazu oder
fällt weg. Die Skills bleiben: prep-step und step-done lesen die `CODING-STANDARDS.md` als
Maßstab, so greift die Prüfung aus §8 beim Planen und im Review. Bestandsprojekte holen
alles über update-conventions (Fragmente einzeln, managed Dateien per Merge). Nach F-088
ändern F-089 (`react`, `api-design`, `docker`, §10), F-110 (`docker`) und F-105 (§8)
dieselben Stellen; F-083 bleibt erfüllt, weil keine Nummer sich verschiebt. Kein ADR,
kein Widerspruch zu Zielen oder Nicht-Zielen. Folge-Nummern: keine.

### Offene Fragen

Keine.

### Entscheidungen

- 2026-12-11 — Größe L (Nutzer, Empfehlung): `biome.json` ist managed, neue Regeln gelten
  nach dem Abgleich im Gate jedes ts-node-Projekts.
- 2026-12-11 — Das Gate prüft `noEnum` und `useConsistentTypeDefinitions` als Fehler
  (Nutzer, Empfehlung). Verworfen: nur Text (niemand prüft die Regeln),
  zusätzlich `noDefaultExport` (Ausnahmelisten je Framework veralten),
  `erasableSyntaxOnly` (verbietet mehr als die Regel, etwa Parameter-Properties).
- 2026-12-11 — Die Fehlerhülle bekommt das Feld `code`, `error` bleibt Text (Nutzer,
  Empfehlung). Verworfen: eine verschachtelte Hülle (bricht Clients, die `error` lesen)
  und Problem Details nach RFC 9457 (Umbau von Server und Client).
- 2026-12-11 — `@ts-ignore` ganz verbieten statt mit Kommentar erlauben: Das Preset
  lehnt es schon ab, die Regel beschreibt das Gate.
- 2026-12-11 — Werkzeugnamen stehen im Fragment des Moduls, nicht in `typescript-lang`
  (Trennung aus F-043): `typescript-lang` nennt das Warum, `ts-node` das Gate.
- 2026-12-11 — Die Prüfung neuer Dependencies steht in §8, nicht als Frage in einem
  Skill: prep-step und step-done lesen die Kernregeln ohnehin.

## Plan

**Größe:** L — rund 11 Dateien und 120 Zeilen; die Unsicherheit ist durch die Messungen
klein, aber `biome.json` ist managed und schaltet nach dem Abgleich in jedem
ts-node-Projekt neue Gate-Regeln scharf.

**Ansatz:** Jede Regel kommt als kurzer Text mit ihrem Grund in das Fragment, das ihr
Thema schon führt; wo ein Spiegelstrich das Thema hat (Fehlerhülle, `.dockerignore`,
Healthcheck), wird er ergänzt, statt einen neuen Abschnitt anzulegen. Ins Gate kommen nur
`noEnum` und `useConsistentTypeDefinitions`, als zwei Zeilen in der `biome.json` des
Moduls. Das Sprachfragment nennt das Warum, das Fragment des Moduls das Gate. Verworfen:
nur Text, zusätzlich `noDefaultExport`, `erasableSyntaxOnly`, eine verschachtelte Hülle
und RFC 9457 (Spezifikation, Entscheidungen). Erkennung: entfällt, F-088 bringt dem Kit
keine neuen Werkzeuge; keine neuen Dependencies, Endpunkte oder Config, das MANIFEST
bleibt. Version 3.15.0 für alle drei Substeps: neue Regeln, keine Fehlerkorrektur.

### F-088a — TypeScript-Regeln und Gate

Erfüllt AC-1, AC-2, AC-3 und von AC-8 den Teil zu `biome.json` und CHANGELOG; Randfälle
EC-1 bis EC-4. Zuerst, weil er die größte Reichweite hat.
- `standards/typescript-lang.md`: R1 bis R4 mit Grund, ohne Werkzeugnamen.
- `ts-node/files/biome.json`: `style.noEnum` und `style.useConsistentTypeDefinitions`
  als `error`.
- `ts-node/CODING-STANDARDS.part.md`: der Satz zu Biome nennt die Gate-Regeln und
  verweist für den Grund auf `typescript-lang`.
- `ts-node/MODULE.md`: Wartungshinweis, warum `noDefaultExport` aus bleibt.
- `standards/README.md`: Spalte Covers von `typescript-lang`.
- `tests/template-sync/render.sh`: Die gerenderte `biome.json` trägt beide Regeln als
  `error`.
- Nachweis im Scratchpad: Render, `pnpm install`, `just check`, Probedateien; Abgleich
  aus dem gepushten Stand mit unveränderter und mit eigener `biome.json`.
- Version 3.15.0 in `plugin.json`, CHANGELOG-Eintrag mit `### Template` und dem Hinweis
  für Bestandsprojekte.

### F-088b — React und API

Erfüllt AC-4 und AC-5; Randfall EC-7.
- `standards/react.md`: R5 — Namen der Handler und Callback-Props, der Fehlerpfad
  asynchroner Handler; im Abschnitt Internationalisation API-Fehler über ihren Code.
- `standards/api-design.md`: die Hülle aus R6 statt `{ error, details? }`, Clients
  entscheiden nach `code`.
- CHANGELOG 3.15.0 ergänzen.

### F-088c — Docker und Kernregeln §8

Erfüllt AC-6, AC-7 und den Rest von AC-8; Randfälle EC-5 und EC-6.
- `standards/docker.md`: R7 und R8 im Abschnitt `.dockerignore`, R9 am Spiegelstrich
  Healthcheck.
- `core/CODING-STANDARDS.md`: in §8 ein Spiegelstrich mit den fünf Fragen aus R10.
- Abgleich im Scratchpad mit allen Texten (Fragmente einzeln, §8 per Merge).
- CHANGELOG 3.15.0 ergänzen.

## Verlauf

### F-088a — fertig 2026-12-11

**Umgesetzt:**
- `typescript-lang`: vier Regeln nach „No `any`“, jede mit ihrem Grund und ohne
  Werkzeugnamen — kein eigenes `enum` (ein `enum` aus einer Bibliothek und
  `declare enum` bleiben erlaubt), `interface` für Objektformen und `type` für Unions
  und Kompositionen, nie `@ts-ignore` und `@ts-expect-error` nur mit Grund, nur benannte
  Exporte außer dort, wo ein Framework oder Werkzeug einen Default-Export verlangt.
- Modul ts-node: `biome.json` schaltet `style.noEnum` und
  `style.useConsistentTypeDefinitions` als `error` ein. Das Fragment des Moduls nennt die
  Regeln des Gates und verweist für den Grund auf `typescript-lang`; die `MODULE.md` sagt
  in den Wartungshinweisen, warum `noDefaultExport` aus bleibt und dass `just format` die
  Typ-Regel nicht korrigiert.
- Katalog `standards/README.md`: Die Spalte Covers von `typescript-lang` nennt die neuen
  Themen.
- Render-Tests: Die gerenderte `biome.json` trägt beide Regeln als `error`.
- Version 3.15.0 mit CHANGELOG-Eintrag samt `### Template` und dem Hinweis für
  Bestandsprojekte, wie sie die neuen Befunde beheben.

**Entscheidungen:**
- Das Beispiel für Config-Dateien heißt im Sprachfragment `*.config.ts`, nicht
  `vitest.config.ts`: Das Fragment nennt kein Werkzeug (AC-1).

**Abweichung vom Plan:** keine.

**Funde:**
- Unabhängiges Review, ein Befund: Die Regel lautete ohne Einschränkung „No `enum`“,
  EC-4 erlaubt aber ein `enum` aus einer Bibliothek und `declare enum`. Am Code
  bestätigt und behoben: Die Regel heißt jetzt „No `enum` of your own“ und nennt die
  Ausnahme; im CHANGELOG mitbehoben („kein eigenes `enum`“). Fragment und `MODULE.md`
  des Moduls nennen nur die Regel und behaupten nichts über ihren Umfang.
- Abgleich eines Projekts aus 3.14.2 nachgestellt (`base-from-history`, `snapshot`,
  `merge`, `zones`): `biome.json` kommt ohne eigene Änderung als `template-only`, mit
  eigener `lineWidth` als `merged` mit beiden neuen Regeln; die Fragmente
  `typescript-lang` und `ts-node` kommen als `differs`. Damit ist der Teil von AC-8 zu
  `biome.json` und CHANGELOG belegt; der Rest folgt mit F-088c.
- Im gerenderten Projekt verweigern die Shims von mise die nicht freigegebene
  `mise.toml`; Node, pnpm, shellcheck und actionlint liefen für den Nachweis deshalb
  direkt aus den Installationsordnern von mise, ohne `mise trust`.

### F-088b — fertig 2026-12-11

**Umgesetzt:**
- `react`: zwei Regeln nach „Controlled inputs“ — Event-Handler heißen `handle…`,
  Callback-Props `on…`; jeder asynchrone Handler fängt seine Fehler ab und zeigt sie als
  Toast oder Feldfehler. Im Abschnitt Internationalisation: API-Fehler erreichen den
  Nutzer über ihren `code` als Übersetzungsschlüssel, nie über den Text des Servers.
- `api-design`: Die Fehlerhülle wird `{ code: string, error: string, details?: object }`;
  `code` ist Pflicht und stabil, Clients entscheiden nur danach, ein unerwarteter Fehler
  bekommt einen allgemeinen Code wie `internal`, nie die interne Meldung (EC-7).
- CHANGELOG 3.15.0: Die Kopfzeile nennt React und APIs, je ein Punkt unter
  `### Template`.

**Entscheidungen:** keine neuen.

**Abweichung vom Plan:** keine.

**Funde:**
- Unabhängiges Review: keine Befunde.
- Abgleich eines Projekts aus 3.14.2 mit `react` und `api-design` nachgestellt: Beide
  Fragmente kommen als `differs` (`react` +7, `api-design` +5 −1).

### F-088c — fertig 2026-12-11

**Umgesetzt:**
- `docker`, Abschnitt `.dockerignore`: Ein Muster, das nur einen Datei- oder Ordnernamen
  nennt, beginnt mit `**/`; ein bloßes `dist` oder `.env` lässt die gleichnamigen Ordner
  und Dateien in Unterordnern ins Image. Den Kontext misst man: Ein Befehl exportiert
  ihn im Ordner des echten Builds in einen Ordner, für ein Dockerfile mit eigener
  `<name>.dockerignore` über eine Probe-Datei mit kopierter Ignore-Datei.
- `docker`, Healthcheck: ein Werkzeug, das das Runtime-Image hat (Alpine: `wget`, kein
  `curl`); ein Image ohne Shell prüft über das Programm selbst oder den Orchestrator.
- `core/CODING-STANDARDS.md` §8: ein Spiegelstrich mit den fünf Fragen vor jeder neuen
  Dependency.
- CHANGELOG 3.15.0: Die Kopfzeile nennt alle Themen, je ein Punkt für `docker` und §8,
  mit dem Hinweis, dass das Template keine `.dockerignore` mitbringt.

**Entscheidungen:**
- Der Spiegelstrich in §8 steht direkt vor dem Punkt zu Versionen und Lizenzen, weil
  seine Frage nach der Lizenz auf diesen Punkt verweist.

**Abweichung vom Plan:** R8 nannte als Probe ein Image aus `busybox`, das den Kontext
nach `/ctx` kopiert. Umgesetzt ist ein Export mit `FROM scratch` und
`-o type=local,dest=<dir>`: Er braucht kein Basis-Image, das nach §8 gepinnt sein müsste,
und hinterlässt kein Image. Die Regel bleibt dieselbe.

**Funde:**
- Unabhängiges Review, ein Befund: Die Probe nahm immer `.` als Kontext und las das
  Dockerfile von stdin; sie maß so nur die `.dockerignore` an der Wurzel des Ordners, in
  dem man sie startet, nicht den Kontext eines Builds mit anderem Kontext oder mit
  eigener `<Dockerfile>.dockerignore`. Am Code bestätigt und gemessen (die eigene
  Ignore-Datei hat Vorrang; die Probe aus stdin sieht sie nicht, eine Probe-Datei mit
  kopierter Ignore-Datei schon) und behoben: Die Regel nennt den Ordner des echten
  Builds und den Weg für die eigene Ignore-Datei; im CHANGELOG mitbehoben.
- Abgleich eines Projekts aus 3.14.2 mit allen Texten nachgestellt (Belege bei AC-8).
