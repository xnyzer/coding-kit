---
id: F-125
title: Silent Mode der Renovate-App als Grund für inaktives Renovate nennen
type: fix
status: BACKLOG
size:
created: 2026-12-17
done:
depends-on:
superseded-by:
---

# F-125 — Silent Mode der Renovate-App als Grund für inaktives Renovate nennen

## Erfassung

**Problem:** Meldet `dependency-updates.sh check` bei Stufe `all` auf GitHub
`renovate=inactive`, nennen new-project und update-conventions zwei Gründe: Die App ist
für das Repo nicht freigegeben, oder ihr erster Lauf steht aus. Ist die App mit „All
repositories“ installiert, steht ein Repo laut Renovate-Doku aber im Silent Mode: Die App
erfasst es und legt weder Dashboard noch PRs an. new-project sagt sogar, „All
repositories“ erfasse jedes neue Repo von selbst. `all` ist die Standardstufe neuer
GitHub-Projekte, so trifft es jedes neue Projekt bei dieser Installation.

**Ziel:**
- **Ist:** Im Abgleich eines Downstream-Projekts riet das Kit, die App freizugeben; sie
  war schon für alle Repos installiert. Erst „Silent mode“ aus in den Einstellungen des
  Repos im Mend-Portal brachte Dashboard und Update-PRs, danach meldete `check`
  `result ok`.
- **Soll:** Wo das Kit `renovate=inactive` meldet, nennt es den Silent Mode als Grund,
  wo er sich je Repo abschalten lässt und warum nicht fürs ganze Konto: Dann bekäme jedes
  Repo ohne `renovate.json` einen Onboarding-PR. Der Satz zu „All repositories“ stimmt.
- **Reproduzieren:** App mit „All repositories“ installiert, ein neues Repo mit
  `renovate.json` pushen, `check` → `renovate inactive`, solange der Silent Mode an ist.

**Lösungsskizze:**
- Text in new-project § 4f (Gründe und Weg zu den Einstellungen); update-conventions
  verweist darauf.
- `docs/renovate-preset.md`, die README (Abhängigkeits-Updates) und das MANIFEST
  (§ Hosts) nachziehen; das MANIFEST ist Template-Inhalt, also mit `### Template` im
  CHANGELOG.
- Nur Wirkung und Ort nennen — Mend-Portal, Einstellungen des Repos, Schalter „Silent
  mode“ — und auf die Renovate-Doku verlinken, ohne Klickpfade im Detail: Die Oberfläche
  eines fremden Dienstes kann sich ändern.
- Das Skript bleibt: `inactive` stimmt, nur der Rat fehlt. Die Mend-Einstellung lässt sich
  mit dem GitHub-Zugang nicht abfragen.

**Abhängigkeiten:** keine; baut auf F-074 (Stufen und `check`).

**Noch zu analysieren:**
- Ob auch „Only select repositories“ ein neues Repo im Silent Mode anlegt.
- Ob nach dem Umschalten „erneut prüfen“ genügt oder ein Lauf im Portal nötig ist; im
  Befund lief Renovate wenige Minuten danach.
