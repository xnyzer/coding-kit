---
id: F-093
title: Privacy-Lint und Kit-Validator prüfen Git-Adressen gleich streng
type: fix
status: BACKLOG
size:
created: 2026-11-23
done:
depends-on: F-069
superseded-by:
---

# F-093 — Privacy-Lint und Kit-Validator prüfen Git-Adressen gleich streng

## Erfassung

**Problem:** Zieht ein Projekt eine Abhängigkeit direkt aus einem Git-Repo, steht in
der Lock-Datei eine SSH-Adresse wie `git+ssh://git@<host>/org/repo`. Der Privacy-Lint
des Templates meldet `git@<host>` als E-Mail-Adresse und blockiert den Commit, obwohl
darin keine Personendaten stehen. Der Validator des Kits erlaubt solche Adressen, ist
aber zu großzügig und übersieht Namen und Zugangsdaten.

**Ziel:**
- **Ist:**
  - Der Lint meldet den SSH-Benutzer öffentlicher Git-Hosts in jeder Datei. Eine Zeile
    in der Allowlist (F-069c) hilft, gibt aber auch SSH-Aliase wie `git@<host>-<name>`
    frei, weil nur der erkannte Teil der Adresse zählt.
  - Der Validator lässt solche Aliase durch, ebenso jeden Benutzer vor `@` bei Azure
    DevOps, auch Personennamen und Zugangstoken, und E-Mail-Adressen, deren Domain nur
    auf eine erlaubte endet.
- **Soll:**
  - Beide erlauben die festen SSH-Benutzer der öffentlichen Git-Hosts, in jeder Datei
    und ohne Rücksicht auf Groß- und Kleinschreibung.
  - Ausnahmen und Freigaben in der Allowlist gelten nur für die ganze Adresse: Nach dem
    Host geht sie nicht weiter, und in einer URL steht nichts zwischen `://` und dem
    Benutzer.
  - Azure-Adressen mit der Organisation vor dem `@` bleiben ein Fund, bis das Projekt
    sie freigibt. Dasselbe gilt für selbst betriebene Hosts.
  - Der Validator nutzt für erlaubte Domains dieselben Regeln wie der Lint.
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
- Verworfen:
  - Den Benutzer jeder URL erlauben: Interne Git-Hosts fielen nicht mehr auf.
  - Nur auf die Allowlist verweisen: Jedes betroffene Projekt bräuchte dieselbe Zeile.
  - Die Listen des Validators übernehmen: Auch der Lint übersähe Namen und Token.
  - Azure erlauben, wenn der Benutzer der Organisation im Pfad gleicht: Sie kann wie
    eine Person oder ein Kunde heißen; ein passendes Passwort ginge mit durch.

**Grenze:** Ein Name im Pfad einer erlaubten SSH-Adresse (`git@<host>:<kunde>/repo`)
fällt nur noch über die Blocklist auf, wie bei HTTPS-Adressen schon heute.

**Abhängigkeiten:** F-069 (neuer Lint, Allowlist als Rückfall). Die Host-Liste berührt
F-053 und F-054, die weitere Git-Hosts bringen.

**Noch zu analysieren:**
- Wie der Lint eine Adresse meldet, die weitergeht, damit niemand nur ihren erlaubten
  Teil freigibt, und wie Projekte alte Freigaben wie `git@<host>` loswerden.
- Wie die gemeinsamen Testfälle für das Shell-Skript und das Python-Skript laufen.
