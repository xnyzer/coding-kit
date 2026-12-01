---
id: F-100
title: Doppellizenzen für Projekte unterstützen
type: feature
status: BACKLOG
size:
created: 2026-12-01
done:
depends-on:
superseded-by:
---

# F-100 — Doppellizenzen für Projekte unterstützen

## Erfassung

**Problem:** Das Kit geht überall von einer Lizenz in einer Datei `LICENSE` aus. Ein
Projekt mit zwei Lizenzen zur Wahl, etwa `MIT OR Apache-2.0`, lässt sich zwar rendern,
aber seine Texte und Dateien passen nicht zusammen. Auch die Skills kennen nur eine
Lizenz.

**Ziel:** Als Nutzer möchte ich ein Projekt unter zwei Open-Source-Lizenzen zur Wahl
anbieten, damit andere die passende nehmen können und Lizenzdateien, Texte, Paketangaben
und Skills dazu stimmen.

**Stand heute** (mit `MIT OR Apache-2.0`):
- **Im Render geprüft:**
  - README und CONTRIBUTING nennen beide Lizenzen, verweisen aber auf eine `LICENSE`, in
    der nur der Apache-Text steht.
  - Das Python-Modul übernimmt den Ausdruck richtig in die `pyproject.toml`.
  - Gibt es statt `LICENSE` zwei Dateien, bietet die Zonen-Prüfung des Abgleichs keine
    neue `LICENSE` an.
- **Laut Skill-Text, nicht ausgeführt:**
  - `choose-license` bietet keine Doppellizenz an, und `go-public` verlangt eine
    `LICENSE`.
  - Muss `update-conventions` fehlende Antworten rekonstruieren, setzt es ohne `LICENSE`
    „TBD“. CONTRIBUTING würde dann sagen, dass noch keine Lizenz gewählt ist (dieser
    Text ist im Render geprüft).

**Lösungsskizze:**
- Zwei Lizenzen zur Wahl (`A OR B`), für alle Module und nicht nur für MIT und Apache.
- Eine Datei je Lizenz und keine `LICENSE`. Bei MIT und Apache heißen sie `LICENSE-MIT`
  und `LICENSE-APACHE`, wie bei serde, rust, anyhow und regex.
- README und CONTRIBUTING verweisen auf beide Dateien. Sie sagen, dass Nutzer eine der
  beiden Lizenzen wählen können und Beiträge unter beiden stehen.
- Die Skills kennen beide Varianten:
  - `choose-license` bietet die Doppellizenz an, und `new-project` legt beide Texte an.
  - `go-public` akzeptiert eine `LICENSE` oder beide Dateien.
  - `update-conventions` erkennt beide Dateien und setzt dann nicht „TBD“.
- Ein Projekt kann auch später zwischen einer und zwei Lizenzen wechseln. Überflüssige
  Lizenzdateien werden erst nach Rückfrage gelöscht.
- Standard bleibt Apache-2.0. Für Rust-Bibliotheken, die veröffentlicht werden sollen,
  empfiehlt `choose-license` `MIT OR Apache-2.0`.
- Verworfen:
  - Bei einer Lizenz bleiben: Für ein eigenständiges Programm reicht das meist, für
    Bibliotheken fehlt die Wahl. Apache-2.0 allein ist zum Beispiel nicht mit GPLv2
    vereinbar.
  - Von Hand je Projekt: Die Lücken in den Skills bleiben.
  - Beide Texte in einer `LICENSE`: weniger Umbau, weicht aber vom üblichen Aufbau ab.
  - In F-099 aufnehmen: Es betrifft alle Module.

**Grenzen:**
- Wer MIT wählt, bekommt nicht die ausdrückliche Patentlizenz von Apache-2.0.
- GitHub zeigt in seinem Lizenzfeld womöglich nur eine Lizenz an. So war es am
  2026-12-01 bei allen fünf geprüften Projekten (serde, rust, anyhow, regex, ripgrep).

**Nicht-Ziele:**
- Open Source plus kostenpflichtige Lizenz.
- Mehr als zwei Lizenzen und Kombinationen mit `AND`.
- Die Lizenzen der Abhängigkeiten: Sie prüft `license-policy.txt`, den Parser dafür
  ändert F-099.

**Abhängigkeiten:** keine. Beide ändern `choose-license`, deshalb kommt F-099 zuerst.
F-063 übernimmt bei Forks die Lizenz des Originals und kann die Erkennung nutzen.

**Noch zu analysieren (Websuche):**
- Wie das Template die zweite Datei erzeugt. Heute bringt der Core nur eine `LICENSE`
  mit dem Apache-Text mit.
- Welche Lizenzpaare erlaubt sind und wie die Dateien bei anderen Paaren heißen. ripgrep
  nutzt zum Beispiel `UNLICENSE` und `LICENSE-MIT`.
- Wie bestehende Projekte die Änderung bekommen. Der Abgleich ändert den Lizenzabschnitt
  der README nicht, weil er in keiner Zone steht.
- Ob Pakete beide Lizenzdateien enthalten (Cargo, npm, uv) und ob dafür Angaben in der
  Paketdatei nötig sind.
- Worauf `choose-license` bei einem Lizenzwechsel hinweist, wenn schon andere Personen
  zum Projekt beigetragen haben.
