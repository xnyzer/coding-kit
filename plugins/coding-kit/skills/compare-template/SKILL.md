---
name: compare-template
description: Projekt vollständig mit dem aktuellen Template vergleichen — unabhängig von Snapshot, Basis und früheren Läufen — und den Bericht private/template-migration/comparison.md schreiben, den jeder Vergleich ersetzt. Jede Abweichung steht dort mit Ort, Art, Umfang, Grund samt Herkunft und Kategorie (Projekt-Besonderheit, Lücke im Template, zurückgestellt, Fehler im Kit, offen), getrennt davon die Konkretisierungen und was seit dem vorigen Vergleich behoben ist. Rechnet per template-sync.sh compare, lässt die Funde vom nur lesenden Agenten deviation-analyst beschreiben, übernimmt unveränderte Einträge aus dem vorigen Bericht und gibt neu beschriebene Lücken im Template und Fehler im Kit an propose-to-template. Schreibt nur den Bericht und neue Einträge in proposals.md, ändert sonst nichts am Projekt und empfiehlt nichts. Claude startet ihn nach einem ausdrücklichen Ja am Ende eines Laufs von /coding-kit:update-conventions oder wenn der Nutzer ausdrücklich einen vollständigen Vergleich mit dem Template verlangt — nie von sich aus.
disable-model-invocation: false
user-invocable: false
---

# Projekt mit dem Template vergleichen

Der Abgleich (`/coding-kit:update-conventions`) fragt, was der nächste Lauf ändert. Dieser
Skill fragt, wie weit das Projekt vom aktuellen Template entfernt ist — samt dem, was
frühere Läufe behalten haben, was aus alten Template-Versionen stammt und was nie über
das Template kam. Er liest nur: Er schreibt `private/template-migration/comparison.md`,
die jeder Vergleich ersetzt, und über propose-to-template neue Einträge in die
`proposals.md` daneben; alles andere im Projekt bleibt, wie es ist — seinen
Arbeitsordner dort löscht er am Ende. Er empfiehlt nichts — das Angleichen ist nicht Teil
dieses Skills.

## 0. Start und Kontext

- **Start:** nur nach einem ausdrücklichen Ja auf die Frage am Ende eines Laufs von
  `/coding-kit:update-conventions` oder wenn der Nutzer ausdrücklich einen vollständigen
  Vergleich mit dem Template verlangt. Nie von sich aus und nie nebenbei in einer anderen
  Aufgabe — der erste Vergleich eines Projekts ist teuer.
- **Übergabe:** Kommt der Start aus update-conventions, nennt der Lauf das Projekt, den
  Pfad seines Protokolls (`<log>`, wie `log-start` ihn ausgab) und — solange sie nicht
  freigegeben sind — die vorbereiteten Antworten und die Registry in seinem `<tmp>`.
  Sonst ist das Projekt das aktuelle, ohne `<log>`.
- **Projektkontext:** die Projekt-CLAUDE.md; der Bericht ist in der Antwortsprache des
  Gesprächs.
- **Skript und Template:** `${CLAUDE_PLUGIN_ROOT}/scripts/template-sync.sh` und
  `${CLAUDE_PLUGIN_ROOT}/template` — Auflösung wie `/coding-kit:choose-stack` § 0; in
  Shell-Befehlen die aufgelösten Pfade.
- **Vorbedingung:** `git -C <projekt> check-ignore -q private/template-migration/comparison.md`.
  Scheitert das, ist das Projekt kein Git-Arbeitsbaum oder Git ignoriert den Pfad nicht
  (die `.gitignore` der Vorlage enthält `private/*`): in einem Satz sagen, dass deshalb
  kein Vergleich läuft, und enden — nichts geschrieben, kein Agent.
- **Außerhalb des Arbeitsordners:** Liegt das Projekt nicht im Arbeitsordner der Sitzung
  (etwa bei `alle`), fragt Claude Code im Standardmodus bei jeder Datei nach, die der
  Agent liest. Dann einmal anbieten, den Ordner mit `/add-dir <ordner>` freizugeben.

## Kontext-Recovery

Nach einer Verdichtung des Kontexts: Der Vergleich ist deterministisch.

- Steht der Bericht dieses Laufs noch nicht da: einen Arbeitsordner
  `private/template-migration/.compare.*` von vorher löschen und ab Schritt 1 neu.
- Steht er schon da (Datum von heute, im Kopfblock `run-log` dieses Laufs bzw. `-`): nur
  Schritt 5 nachholen — propose-to-template trägt nichts doppelt ein. Die Belege kommen
  aus dem Arbeitsordner; ist er schon gelöscht, sind die Vorschläge schon eingetragen
  (Schritt 5 löscht ihn erst danach): nur noch die Zusammenfassung. Fehlen die Zeilen
  `proposal` der Antwort, sie aus dem Bericht gewinnen: Ein Vorschlag ist jeder Eintrag
  der Kategorie Lücke im Template oder Fehler im Kit, dessen Fund in
  `<work>/out/findings.tsv` den Stand `new` oder `changed` hat. Ein offener Eintrag, den
  der Agent nach einem neuen Protokoll umgeschrieben hat, bleibt dabei ohne Vorschlag; er
  steht im Bericht. Die Zeilen `note` stehen nur in der Antwort des Agenten: Fehlen sie,
  sagt die Zusammenfassung, dass seine Hinweise nicht mehr vorliegen. Die Titel der
  Kit-Vorschläge dieses Laufs stehen in `proposals.md` (Datum von heute, Quelle
  `compare-template`).

## 1. Arbeitsordner, Antworten, Registry

1. **Arbeitsordner** im Projekt, in dem Ordner, den Git ignoriert:
   `mkdir -p <projekt>/private/template-migration`, dann
   `mktemp -d <projekt>/private/template-migration/.compare.XXXXXX` — das ist `<work>`.
   Dort liegt alles dieses Vergleichs (Ausgabe, Antworten, Registry, Text des Agenten),
   damit der Agent nur im Projekt liest: Außerhalb des Arbeitsordners fragt Claude Code
   im Standardmodus bei jedem Lesen nach. `<work>` wird am Ende (Schritt 5) und bei
   jedem Abbruch gelöscht.
2. **Antworten** (MANIFEST § Answers): Hat das Projekt `.claude/template-answers`, gilt
   sie. Sonst die vorbereiteten aus dem `<tmp>` des Laufs davor, nach
   `<work>/answers` kopiert. Sonst ableiten, wie
   `${CLAUDE_PLUGIN_ROOT}/skills/update-conventions/SKILL.md` A3 Schritt 1 beschreibt —
   wo dort „erfragen" oder „im Zweifel fragen" steht, **eine** Frage mit empfohlenem
   Default — und nach `<work>/answers` schreiben, nie nach `.claude/template-answers`.
   Der Kopfblock des Berichts sagt dann `answers: derived`.
3. **Registry:** Übergibt der Lauf davor eine vorbereitete Registry, sie nach
   `<work>/registry.md` kopieren und im Folgenden nehmen.

## 2. Rechnen

`sh <skript> compare [--answers <work>/answers] [--registry <work>/registry.md]
[--run-log <log>] [--previous <projekt>/private/template-migration/comparison.md]
<template> <projekt> <work>/out` — `--answers` nur mit kopierten oder abgeleiteten
Antworten, `--registry` nur mit Stellvertreter, `--run-log` nur aus einem Lauf mit
Protokoll — `<log>` relativ zum Projekt, wie `log-start` ihn ausgab —, `--previous` nur,
wenn es den Bericht schon gibt.

- Verweigert das Skript (Meldung auf stderr): die Meldung zeigen, `<work>` löschen,
  enden.
- Die Zeile `report … not-ignored` → enden wie bei der Vorbedingung (§ 0).
- Die Zeilen `previous` und `since` für die Zusammenfassung behalten.

Was das Skript ausgibt und schreibt, steht in seinem Kopfkommentar (`compare`); der
Skill rechnet nichts davon selbst nach.

## 3. Beschreiben lassen

Den Agenten `coding-kit:deviation-analyst` starten — **ohne** Angabe zu Modell oder
Effort: Sein Kopfblock legt beides fest, und eine Angabe beim Aufruf ginge vor. Der
Auftrag enthält nur diese Angaben, als aufgelöste Pfade:

- Ausgabeordner: `<work>/out`
- Projekt: `<projekt>`
- Registry: `<work>/registry.md`, sonst `<projekt>/.claude/convention-overrides.md`,
  ohne beide „keine"
- Rückstellungen: `<projekt>/.claude/template-base/`, ohne den Ordner „keiner"
- Protokoll-Ordner: `<projekt>/private/template-migration/`
- voriger Vergleich: `<projekt>/private/template-migration/comparison.md`, ohne ihn
  „keiner"
- Antwortsprache

Die Antwort des Agenten: der Text des Berichts, dann die Zeile `<!-- end of report -->`,
dann je Kit-Vorschlag eine Zeile `proposal` — nur für Einträge, die er in diesem Lauf
neu beschrieben hat — und je fehlender Angabe des Auftrags eine Zeile `note`. Fehlt
`<!-- end of report -->`, ist die Antwort unvollständig: nichts schreiben, den Agenten
einmal neu starten; scheitert er wieder, das sagen, `<work>` löschen, enden.

## 4. Bericht schreiben

1. Den Teil der Antwort vor `<!-- end of report -->` unverändert nach `<work>/body.md`
   schreiben.
2. Zusammenfügen, ohne den Kopfblock abzuschreiben — er kommt aus dem Skript:
   `{ cat <work>/out/header.md; printf '\n'; cat <work>/body.md; } > <work>/comparison.md`,
   dann `mv <work>/comparison.md <projekt>/private/template-migration/comparison.md`.
   Ein vorhandener Bericht wird ersetzt; ältere werden nicht aufbewahrt.
3. Den Bericht re-lesen: Der Kopfblock gleicht `header.md`, und jeder Eintrag hat seine
   Kommentarzeile `<!-- finding … -->`. Weicht der Kopfblock ab, den Bericht neu
   zusammensetzen (Schritt 2). Fehlt einem Eintrag die Kommentarzeile, zählt er im
   nächsten Vergleich nicht und wird dort neu beschrieben — diese Einträge in der
   Zusammenfassung nennen.

## 5. Vorschläge, Aufräumen, Zusammenfassung

1. **Kit-Vorschläge:** je Zeile `proposal` propose-to-template starten, im Dateimodus mit
   `<projekt>/private/template-migration/proposals.md`, als Quelle `compare-template`
   und der Ort im Bericht. `kit-bug` ist ein Fehler im Kit, mit dem Eintrag des Berichts
   als Beleg. `gap` ist nach seinem Gegenstand ein Tool, ein Fragment oder eine managed
   Datei — auch eine Zone und eine projekteigene Datei, die das Template noch nicht hat —,
   mit dem Abstand zum aktuellen Template als Beleg: die Hunks aus
   `<work>/out/hunks/<Ziel>.hunks`, die Blöcke aus `<work>/out/zones/`, bei einer
   projekteigenen Datei ihr Aufbau. Ein Fund, der dort schon steht, kommt nicht noch
   einmal (propose-to-template § 4a).
2. `<work>` löschen.
3. **Zusammenfassung** im Chat, in der Antwortsprache: die Zahl der Einträge je
   Abschnitt des Berichts (die Art der Funde) und je Kategorie — beides selbst aus dem
   Bericht gezählt —, wie viele davon neu, geändert und unverändert sind (die
   `since`-Zeilen `new`, `changed`, `same`), was seit dem vorigen Vergleich behoben ist
   (der letzte Abschnitt des Berichts) und von wann der vorige ist (`previous`) — beim
   ersten Vergleich das sagen —, die Kit-Vorschläge mit Titel (eingetragen oder schon da),
   die Hinweise des Agenten (Zeilen `note`), Einträge ohne Kommentarzeile (Schritt 4) und
   der Pfad des Berichts. Keine Empfehlungen.
