---
name: choose-license
description: Lizenz für ein Projekt wählen oder wechseln. Wenige Fragen (Sichtbarkeit, Copyleft-Toleranz, kommerzielle Nutzung, Dependency-Lizenzen), dann Empfehlung mit Begründung — Default Apache-2.0, auch die Doppellizenz „MIT OR Apache-2.0", „TBD" ist gültig. Im Bestandsprojekt zieht er Lizenzdateien, Texte und Paketangaben nach und überschreibt oder löscht keine Lizenzdatei ohne Rückfrage. Einzeln nutzbar und von /new-project aufrufbar.
disable-model-invocation: false
user-invocable: true
---

# Lizenz wählen

Ziel: eine bewusste Lizenzentscheidung mit minimalem Frageaufwand. **Eine Frage pro
Antwort, immer mit empfohlenem Default.** Bekannte Antworten (z. B. Sichtbarkeit aus dem
/new-project-Kontext oder der Projekt-CLAUDE.md) nicht erneut abfragen.

## 1. Fragen (nur die noch offenen)

1. **Sichtbarkeit:** public oder privat? _(Default: privat)_ — bei privat ist „TBD"
   meist die pragmatische Wahl; bei public ist eine Lizenzdatei Pflicht.
2. **Dürfen Dritte kommerziell nutzen/einbetten?** _(Default: ja — permissiv)_
3. **Copyleft gewollt?** Sollen Ableitungen quelloffen bleiben müssen?
   _(Default: nein)_
4. **Dependency-Lage:** Gibt es Dependencies mit Copyleft-Lizenzen (GPL/AGPL/LGPL)?
   Bei bestehendem Projekt zur Laufzeit prüfen (Lockfiles/Manifeste bzw. `just`-Rezepte
   des Stacks), nicht raten. _(Haus-Default: Dependencies nur permissiv)_

## 2. Empfehlung

| Situation | Empfehlung |
|-----------|------------|
| Standard (permissiv, professionell) | **Apache-2.0** — expliziter Patent-Grant, klare Contribution-Regeln (Haus-Default) |
| Bibliothek, die andere einbinden, vor allem ein Rust-Crate für crates.io | **MIT OR Apache-2.0** — Nutzer wählen eine der beiden; in Rust üblich, und MIT passt auch zu GPLv2, Apache-2.0 allein nicht. Wer MIT wählt, bekommt den Patent-Grant von Apache-2.0 nicht |
| Maximal schlank, kleine Utilities | MIT |
| Datei-Copyleft als Mittelweg | MPL-2.0 |
| Starkes Copyleft gewünscht | GPL-3.0 / AGPL-3.0 — **nur als bewusste, begründete Entscheidung** (weicht vom Haus-Default ab) |
| Entscheidung vertagen (nur privat) | **TBD** — gültiges Ergebnis; vor einem Public-Schalten nachholen |

Empfehlung mit 1–2 Sätzen Begründung vorlegen; **eine** Frage: „Passt Apache-2.0?"
bzw. die empfohlene Lizenz (Default: ja). Ob eine Rust-Bibliothek zum Veröffentlichen
entsteht, zeigen die Short-Info oder im Bestand eine `Cargo.toml` mit `src/lib.rs`; dann
`MIT OR Apache-2.0` empfehlen. Warnung aussprechen, wenn Copyleft-Dependencies gefunden
wurden und eine permissive Lizenz gewählt werden soll.

**Doppellizenz:** Das Kit kennt genau ein Lizenzpaar und schreibt es immer
`MIT OR Apache-2.0`; der Renderer erkennt auch `Apache-2.0 OR MIT` (MANIFEST § Answers).
Ein anderes Paar oder eine Kombination (etwa `MIT OR ISC`, `MIT AND Apache-2.0`) und mehr
als zwei Lizenzen unterstützt das Kit nicht: das sagen und eine einzelne Lizenz,
`MIT OR Apache-2.0` oder „TBD" anbieten.

## 3. Umsetzen (nur bei Bestandsprojekt)

Im /new-project-Flow legt der Renderer Lizenzdateien, Texte und Paketangaben an; dieser
Skill gibt nur die Lizenz zurück. Standalone in einem bestehenden Projekt nach
Bestätigung, in dieser Reihenfolge. Werkzeug ist
`${CLAUDE_PLUGIN_ROOT}/scripts/template-sync.sh` (in Shell-Befehlen der aufgelöste Pfad,
Aufruf über `sh`; `<template>` wie `/coding-kit:choose-stack` § 0); Ergebnisse gehören
in ein Temp-Verzeichnis `<tmp>`, ins Projekt kommt nur Bestätigtes.

1. **Andere Beitragende:** Hat das Projekt schon Commits und ändert sich die Lizenz, die
   Autoren-Adressen der Historie zählen (`git log --format='%ae' | sort -u`) und die
   eigenen abziehen (`git config user.email` und die Adresse aus
   `/coding-kit:step-done` § 5a). Gibt es weitere, nur ihre Anzahl nennen — nie Namen
   oder Adressen — und Adressen mit `[bot]` (etwa Renovate) gesondert zählen. Dazu
   sagen: Wer beigetragen hat, muss einem Lizenzwechsel womöglich zustimmen, bei
   Angestellten auch der Arbeitgeber; ob das hier nötig ist, entscheidet der Skill
   nicht. Fragen, ob es weitergehen soll.
2. **Rendern:** `.claude/template-answers` nach `<tmp>/answers` kopieren, dort
   `LICENSE_SPDX` setzen und `sh <skript> render --seeds <template> <tmp>/answers
   <tmp>/seeds`. Ohne Antworten-Datei (Projekt vor dem Snapshot-Vertrag) gibt es keinen
   Render: die vorgesehenen Lizenzdateien nach MANIFEST § Policies, die Texte aus
   `${CLAUDE_PLUGIN_ROOT}/template/core/` (`LICENSE`, `LICENSE-MIT`) und den
   README-Abschnitt nach dem Block der Lizenzart in
   `${CLAUDE_PLUGIN_ROOT}/template/core/README.md`. Darin `{{PROJECT_NAME}}` durch den
   Projektnamen und `{{LICENSE_SPDX}}` durch die Lizenz ersetzen; danach darf kein
   `{{` mehr darin stehen.
3. **Lizenzdateien** — vorgesehen sind die Lizenzdateien in `<tmp>/seeds`:
   `LICENSE` bei einer Lizenz, `LICENSE-MIT` und `LICENSE-APACHE` bei der Doppellizenz,
   keine bei „TBD" (MANIFEST § Policies).
   - **Text einer einzelnen Lizenz:** Die gerenderte `LICENSE` trägt den Apache-Text.
     Bei `MIT` stattdessen `${CLAUDE_PLUGIN_ROOT}/template/core/LICENSE-MIT` nehmen und
     in der Urheberzeile `{{PROJECT_NAME}}` durch den Projektnamen ersetzen, bei jeder
     anderen den aktuellen kanonischen Text von der offiziellen Quelle — nie aus dem
     Gedächtnis. Hat dieser Text selbst eine Urheberzeile mit Platzhaltern (etwa bei BSD
     oder ISC), dort dieselbe Angabe wie bei MIT einsetzen: `The <Projektname>
     contributors`, ohne Jahr und ohne Personennamen, auch nicht aus der Git-Config.
   - **Fehlt** eine vorgesehene Lizenzdatei im Projekt → anlegen.
   - **Gibt es** sie schon mit anderem Text (etwa einer eigenen Urheberzeile) → den
     Unterschied zeigen und nur nach Zustimmung überschreiben; sonst bleibt sie.
   - **Übrige** Lizenzdateien (`LICENSE`, `LICENSE-MIT`, `LICENSE-APACHE`, die nicht
     vorgesehen sind, etwa nach einem Wechsel oder bei „TBD") → je Datei fragen, ob sie
     gelöscht wird. Bleibt `LICENSE` neben den beiden Dateien der Doppellizenz, sagen,
     dass drei Lizenzdateien Nutzer verwirren und auch ins Python-Paket kommen
     (`license-files = ["LICENSE*"]`).
4. **Texte:**
   - **README:** den Abschnitt `## License` aus `<tmp>/seeds/README.md` übernehmen (Diff
     zeigen, bestätigen) — er liegt in keiner Zone, `/update-conventions` zieht ihn nie
     nach.
   - **Projekt-CLAUDE.md:** Die Lizenz steht dort in der Zone `claude-license`. Ohne
     Antworten-Datei gibt es keinen Render (Schritt 2): dann nur auf die Lizenzzeile
     hinweisen. Sonst zeigt `sh <skript> zones <projekt> <tmp>/seeds <tmp>/zones` die
     Zone. Bei `differs` den Diff zeigen
     (`<tmp>/zones/.zones/section/claude-license.project` → `.template`) und nach
     Bestätigung `sh <skript> zones <projekt> <tmp>/seeds <tmp>/zones-ok claude-license`
     laufen lassen und `<tmp>/zones-ok/CLAUDE.md` übernehmen — nie von Hand einsetzen.
     Andere Zonen gehören zu `/update-conventions`. Ist `claude-license` `new` oder
     `unconfirmed`, weil `claude-conventions` im Projekt noch ungeteilt ist, auf die
     Lizenzzeile dort hinweisen und für die Teilung auf `/coding-kit:update-conventions`
     verweisen. Schützt eine Override-Zeile die Zone, oder ist sie abgewählt oder
     zurückgestellt, nur auf die Lizenzzeile hinweisen.
5. **Paketangaben**, wenn es eine `pyproject.toml`, `package.json` oder `Cargo.toml` gibt
   (in den TOML-Dateien unter `[project]` bzw. `[package]`):
   - `license` bekommt den SPDX-Ausdruck, genau wie in den Antworten; fehlt das Feld,
     etwa nach „TBD", wird es ergänzt.
   - `pyproject.toml` bekommt unter `license` die Zeile `license-files = ["LICENSE*"]`,
     sobald es eine Lizenzdatei gibt — ohne sie legen Wheel und sdist keine
     Lizenzdatei bei.
   - Bei „TBD" `license` entfernen statt einen ungültigen Wert zu schreiben, in der
     `pyproject.toml` auch `license-files`: Ohne passende Datei bricht `uv build` damit
     ab.
   - **Dateilisten:** Hat die `Cargo.toml` eine `include`- oder die `package.json` eine
     `files`-Liste, prüfen, ob sie die vorgesehenen Lizenzdateien aus Schritt 3 enthält;
     sonst die Einträge aus der `MODULE.md` des Moduls vorschlagen (rust: `/LICENSE*`,
     ts-node: die genauen Dateinamen).
6. **Antworten und managed Dateien** — hat das Projekt eine `.claude/template-answers`:
   Die Lizenz steckt auch in managed Dateien (z. B. `CONTRIBUTING.md`).
   1. mit den bisherigen Antworten rendern: `sh <skript> render <template>
      <projekt>/.claude/template-answers <tmp>/alt`;
   2. mit `<tmp>/answers` aus Schritt 2 genauso nach `<tmp>/neu` rendern — die Ziele,
      die sich zwischen `<tmp>/alt` und `<tmp>/neu` unterscheiden, hängen an der Lizenz.
      Beide Renders ohne `--seeds`: `merge` vergleicht nur managed Ziele;
   3. `sh <skript> merge <projekt> <tmp>/neu <tmp>/out`, für genau diese Ziele den Diff
      Projekt → Ergebnis zeigen und nach Bestätigung das Ergebnis übernehmen,
      `<tmp>/answers` nach `.claude/template-answers` kopieren und
      `sh <skript> snapshot <projekt> <tmp>/neu <diese Ziele>` setzen. Andere
      Template-Unterschiede gehören zu `/coding-kit:update-conventions`, nicht hierher.

   Ohne Antworten-Datei nur melden, dass `/coding-kit:update-conventions` die managed
   Dateien nachzieht.

## Rückgabe an den Aufrufer

Die SPDX-Id (z. B. `Apache-2.0`), `MIT OR Apache-2.0` oder `TBD` — für `/new-project`
als `{{LICENSE_SPDX}}`.
