---
id: F-127
title: Fuzzing- und Release-Absätze im Fragment rust verallgemeinern
type: fix
status: BACKLOG
size:
created: 2026-12-17
done:
depends-on:
superseded-by:
---

# F-127 — Fuzzing- und Release-Absätze im Fragment rust verallgemeinern

## Erfassung

**Problem:** Das Modul-Fragment `rust` (`modules/rust/CODING-STANDARDS.part.md`) bekam mit
F-104 und F-117 je einen Absatz zu Fuzzing und zu Release-Archiven. Beide beschreiben die
Rezepte des Moduls (`just fuzz` mit stabilem Rust, `just dist` und seine Systeme) und
verweisen auf das Fragment `release`. Ein Projekt, das `rust-fuzz` und `release` ablehnt
und eigene Rezepte hat, bekommt damit Regeln, die für es nicht stimmen. Es kann nur das
ganze Update zurückstellen oder das ganze Fragment per Override einfrieren; dann kommt
auch jede künftige Änderung am Rust-Fragment nur noch zur Info.

**Ziel:**
- **Ist:** Ein Downstream-Projekt fuzzt mit Nightly und Speicherprüfung und hat einen
  eigenen Release-Weg. Sein Abgleich bot genau diese zwei Absätze an (+10 Zeilen), und
  mehrere Aussagen darin stimmen dort nicht. Das Projekt hat das Update zurückgestellt.
- **Soll:** Das Fragment `rust` enthält nur, was für jedes Projekt des Moduls gilt. Was
  die Rezepte des Moduls beschreibt, steht dort, wo ein Projekt mit eigenem Weg es
  ablehnen kann.
- **Reproduzieren:** ein Projekt mit Modul rust, den Rules-Zeilen `fragment:rust-fuzz` und
  `fragment:release` und einer Basis vor 3.18.0 → update-conventions bietet
  `fragment:rust` mit beiden Absätzen an.

**Lösungsskizze:**
- Im Fragment `rust` bleibt: Ein Parser für fremde Eingaben bekommt ein Fuzz-Ziel in
  `fuzz/`; `just check` prüft Format und Lints des Fuzz-Crates; Linux-Programme werden
  statisch mit musl gelinkt; die Lizenzhinweise gehören in jedes Archiv.
- `just fuzz` mit stabilem Rust, der Befehl ohne Fuzz-Crate, `just dist` mit seinen
  Systemen und der Verweis auf `release` wandern in die Fragmente `rust-fuzz` und
  `release` — oder werden bedingt formuliert („das Rezept des Moduls …“, „mit dem
  Fragment `release` …“).
- Template-Inhalt: CHANGELOG mit `### Template`.

**Abhängigkeiten:** keine; die Absätze kamen mit F-104 und F-117.

**Noch zu analysieren:**
- Ob das Fragment `rust-fuzz` den Teil zu `just fuzz` schon enthält, sodass er im Fragment
  `rust` nur doppelt steht.
- Ob die Kommentare der justfile des Moduls dasselbe Problem haben, denn ein Projekt mit
  eigenem Weg ersetzt dort die Rezepte `fuzz` und `dist`.
