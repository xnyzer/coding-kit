---
id: F-105
title: Post-Quanten-sichere Kryptografie in den Projektregeln
type: change
status: DONE
size: M
created: 2026-12-08
done: 2026-12-11
depends-on:
superseded-by:
---

# F-105 — Post-Quanten-sichere Kryptografie in den Projektregeln

## Erfassung

**Problem:** Die Regeln des Templates sagen zur Kryptografie nur „keine selbstgebaute
Krypto". Ein Projekt, das Daten verschlüsselt, Schlüssel austauscht oder signiert, kann
deshalb Verfahren wählen, die ein künftiger Quantencomputer bricht (RSA, ECC). Beim
Schlüsselaustausch ist das schon heute ein Risiko: Mitgeschnittene Daten lassen sich
später entschlüsseln („store now, decrypt later"). BSI (TR-02102-1) und NIST (IR 8547)
setzen Fristen für den Umstieg und empfehlen hybride Verfahren.

**Ziel:** Projekte, die Kryptografie nutzen, bekommen mit dem Abgleich Regeln, die sie
gegen Angriffe mit Quantencomputern absichern, und bleiben dabei bei geprüften
Bibliotheken. Gleich bleiben die Regel „keine selbstgebaute Krypto", der Fragment-Vertrag
im MANIFEST und die Abschnittsnummern der `CODING-STANDARDS.md` (vgl. F-083).
Werkzeuge auf dem Rechner (SSH, Git-Host) gehören nicht dazu.

**Lösungsskizze:**
- Kernregeln §8: eine kurze Grundregel. Wo Kryptografie gebraucht wird, quantensichere
  Verfahren über geprüfte Bibliotheken; die Einzelheiten stehen im Fragment.
- Neues Katalog-Fragment `cryptography`, eingebunden über die Projekt-Eigenschaft
  „Projekt verschlüsselt, signiert oder verwaltet Schlüssel" (wie `audit-logging`):
  - Schlüsselaustausch und Public-Key-Verschlüsselung hybrid: ein klassisches und ein
    Post-Quanten-Verfahren zusammen (etwa X25519 mit ML-KEM-768 oder stärker); nie ein
    Post-Quanten-Verfahren allein, nie RSA- oder ECC-Verschlüsselung allein;
  - TLS nur 1.3 mit hybridem Schlüsselaustausch, wo das Projekt TLS selbst konfiguriert;
  - symmetrisch mindestens 256 Bit (AES-256-GCM, ChaCha20-Poly1305), Hashes ab SHA-256;
  - Signaturen austauschbar bauen (Krypto-Agilität): Verfahren und Schlüssel nicht fest
    verdrahten, damit ML-DSA nachrüstbar ist; hybride Signaturen, wo Daten lange
    gültig bleiben und die Bibliothek sie anbietet;
  - Classic McEliece nicht für neue Entwicklungen (BSI);
  - keine Versionsstände und keine festen Bibliotheksnamen als Pflicht: Ob die gewählte
    Bibliothek ein Verfahren unterstützt, wird zur Laufzeit geprüft.
- Die Interview-Fragen von `/define-requirements` und `/prep-step` entstehen aus der
  Katalogzeile; kein Skill ändert sich.
- Den Satz zum Verschlüsseln sensibler Felder in `api-design` auf das neue Fragment
  verweisen lassen.
- Das Fragment `nginx` nennt TLS 1.3 mit hybrider Gruppe zuerst.
- Verworfen: eine automatische Prüfung im Code, die RSA- oder ECDH-Aufrufe meldet; zu
  schwer für den Nutzen, später als eigenes Feature möglich.

**Abhängigkeiten:** keine.

**Noch zu analysieren:** Geklärt am 2026-12-11 — siehe Spezifikation (Quellen,
Alternativen, Entscheidungen).

## Spezifikation

**Quellen** (geprüft am 2026-12-11, Primärquellen):

- BSI TR-02102-1, Version 2026-01 (23.01.2026): Post-Quanten-Verfahren zum
  Schlüsseleinigen nur hybrid mit einem klassischen; klassisch allein nur noch bis Ende
  2031 empfohlen, bei sehr hohem Schutzbedarf bis Ende 2030. Empfohlen: ML-KEM-768,
  ML-KEM-1024, FrodoKEM-976/-1344. Hybride Kombination nur über einen geprüften
  Kombinierer (CatKDF, KeyCombine). Symmetrisch AES-128/-192/-256, bei langfristigem
  Schutzbedarf 256 Bit. Hashes SHA-256, SHA-384, SHA-512, SHA-512/256, SHA3-256/-384/-512.
  Post-Quanten-Signaturen (ML-DSA-65, ML-DSA-87) nur hybrid mit einer klassischen;
  hash-basierte (SLH-DSA, LMS, XMSS) auch allein; klassische Signaturen bis Ende 2035.
  Elliptische Kurven mit Gruppenordnung ab 2^250. Krypto-Agilität ausdrücklich empfohlen.
- BSI, Hinweis zu Classic McEliece (29.09.2026): nicht mehr für neue Entwicklungen;
  stattdessen FrodoKEM, ML-KEM oder HQC (sobald standardisiert).
- NIST IR 8547, Endfassung (27.10.2026): RSA, ECDSA, EdDSA, DH und ECDH nach 2030
  veraltet, nach 2035 unzulässig — unabhängig von der Schlüssellänge. ML-KEM-768 ist der
  Standardfall; hybride Verfahren sind zulässig.
- RFC 10024 (August 2026): hybride Gruppen für TLS 1.3 — `X25519MLKEM768` (empfohlen),
  `SecP256r1MLKEM768`, `SecP384r1MLKEM1024`; laut BSI-Seite zu TR-02102-2 TR-konform
  nutzbar.

**Abnahmekriterien:**

- [x] AC-1 — Gegeben das Template, wenn `just check` läuft, dann gibt es das
  Katalog-Fragment `cryptography` (`modules/standards/cryptography.md`) im
  Fragment-Wrapper, mit einer Katalogzeile, deren Auslöser nur die Eigenschaft
  „project encrypts, signs or manages keys itself“ ist; `detect` schlägt es für keine
  Datei vor. — belegt: `just check` (Validator), Test „characteristic triggers are never
  detected: cryptography“ in `tests/template-sync/detect.sh`, per Sabotage bewiesen.
- [x] AC-2 — Gegeben das Fragment, dann verlangt es: Schlüsselaustausch und
  Public-Key-Verschlüsselung hybrid (klassisch plus ML-KEM-768, ML-KEM-1024 oder
  FrodoKEM), nie ein Verfahren allein; die hybride Konstruktion aus Bibliothek oder
  Protokoll, nie selbst kombiniert; den klassischen Teil nur mit Standardkurven der
  Bibliothek (Gruppenordnung ab 2^250, etwa X25519, P-256, P-384), nie eigene Kurven, kein
  RSA für neuen Schlüsselaustausch; TLS 1.3 mit hybrider Gruppe zuerst, wo das Projekt
  TLS selbst konfiguriert; symmetrisch 256-Bit-Schlüssel (AES-256-GCM,
  ChaCha20-Poly1305); Hashes ab SHA-256, SHA-3 eingeschlossen; Signaturen austauschbar
  gebaut, bei langer Gültigkeit hybrid (ML-DSA-65/-87 plus klassisch) oder hash-basiert;
  kein Classic McEliece in neuen Entwicklungen; jede Ausnahme als ADR. Negativfall: Es
  nennt keine Bibliotheksversion, keine Bibliothek als Pflicht und keine Parameter unter
  der BSI-Empfehlung (ML-KEM-512, ML-DSA-44). — belegt: Durchsicht Regel für Regel gegen
  die Quellen und das unabhängige Review; grep ohne `ML-KEM-512`, `ML-DSA-44`,
  `FrodoKEM-640` und Versionsnummern.
- [x] AC-3 — Gegeben ein beliebiges Projekt, wenn es auf die neue Version abgleicht,
  dann nennt §8 der `CODING-STANDARDS.md` beim Punkt „No hand-rolled crypto“ das Fragment
  `cryptography` für Projekte, die selbst verschlüsseln, signieren oder Schlüssel
  verwalten. Negativfall: Die Abschnittsnummern bleiben, und kein Projekt bekommt das
  Fragment ohne Zustimmung. — belegt: Test „python: core §8 names the cryptography
  fragment“ in `tests/template-sync/render.sh`, per Sabotage bewiesen; keine Überschrift im
  Diff geändert; ohne Eintrag in `FRAGMENTS` fehlt das Fragment (Test aus AC-6).
- [x] AC-4 — Gegeben das Fragment `api-design`, dann verweist sein Satz zum
  Verschlüsseln sensibler Felder auf `cryptography`; die Regel zum Passwort-Hashing bleibt.
  — belegt: Diff von `modules/standards/api-design.md`.
- [x] AC-5 — Gegeben das Fragment `nginx`, dann nennt seine TLS-Zeile TLS 1.3 und die
  hybride Gruppe zuerst, mit einer klassischen Gruppe nur als Rückfall, soweit die
  TLS-Bibliothek der Installation sie kennt. Negativfall: keine Versionsangabe zu nginx
  oder OpenSSL. — belegt: Diff von `modules/standards/nginx.md`, grep ohne Versionsnummer,
  die Befehle in der nginx-Doku geprüft (Context7).
- [x] AC-6 — Gegeben Antworten mit `FRAGMENTS=cryptography`, wenn das Template gerendert
  wird, dann steht `fragment:cryptography` im Slot der `CODING-STANDARDS.md`. Negativfall:
  ohne den Eintrag fehlt es. — belegt: Tests „cryptography in FRAGMENTS renders“,
  „cryptography: module, language, then the fragment“ und „cryptography: absent without
  its FRAGMENTS entry“ in `tests/template-sync/render.sh`, per Sabotage bewiesen.
- [x] AC-7 — Gegeben `/coding-kit:define-requirements` oder `/coding-kit:prep-step`, wenn
  sie die Eigenschafts-Trigger lesen, dann fragen sie die neue Eigenschaft ab — ohne
  Änderung an einem Skill. — belegt: Katalogzeile mit `*characteristic:*`; kein Diff unter
  `plugins/coding-kit/skills/`; define-requirements Schritt 5 liest die Zeilen zur
  Laufzeit.
- [x] AC-8 — Gegeben die Änderung, dann steht die Version in `plugin.json` über 3.15.0,
  und der CHANGELOG-Abschnitt hat `### Template` mit dem neuen Fragment und den
  geänderten Stellen; `just version-rule` ist grün. — belegt: `plugin.json` 3.16.0,
  CHANGELOG-Abschnitt 3.16.0 mit `### Template` und vier Punkten,
  `just version-rule --since origin/main` OK, `just check` grün.

**Randfälle:**

- EC-1 — Eine Gegenstelle oder ein Protokoll gibt ein klassisches Verfahren vor (nur RSA,
  nur TLS 1.2) → erlaubt als Ausnahme mit ADR: Verfahren, Grund, Gegenstelle, Termin zur
  erneuten Prüfung.
- EC-2 — Die gewählte Bibliothek bietet kein hybrides Verfahren → eine Bibliothek wählen,
  die es bietet, oder Ausnahme per ADR; nie selbst kombinieren.
- EC-3 — Das Projekt nutzt TLS nur über die Plattform (Hosting, verwalteter Load
  Balancer) → die TLS-Regel gilt nicht; sie gilt nur, wo das Projekt TLS selbst
  konfiguriert.
- EC-4 — Passwörter → bleiben bei der langsamen Schlüsselableitung aus `api-design`; das
  Fragment ändert daran nichts.
- EC-5 — Ein Bestandsprojekt nutzt Kryptografie, hat das Fragment aber nicht → es erfährt
  davon durch den Satz in §8 und den CHANGELOG im Abgleich; aktiv angeboten wird es erst
  mit dem Folge-Feature.

**Nicht-Ziele:**

- Keine automatische Prüfung des Codes auf RSA- oder ECDH-Aufrufe (siehe Erfassung).
- Werkzeuge auf dem Rechner (SSH-Schlüssel, Git-Signaturen, Git-Host) gehören nicht dazu.
- update-conventions bietet Eigenschafts-Fragmente weiter nicht aktiv an → Folge-Feature
  (per `/coding-kit:add-feature`, voraussichtlich F-115).

**Tests:**

- AC-1: `just check` (Validator: Wrapper, Katalogzeile, Auslöser nur Eigenschaft) und ein
  Check in `tests/template-sync/detect.sh`, dass `detect` `cryptography` nie meldet.
- AC-2: manuell — das Fragment Regel für Regel gegen die Quellen oben; per grep, dass
  `ML-KEM-512`, `ML-DSA-44` und Versionsnummern fehlen.
- AC-3: Check in `tests/template-sync/render.sh` auf die neue Zeile in §8; per Diff, dass
  die Überschriften von §1 bis §13 gleich bleiben.
- AC-4, AC-5: manuell, Diff der beiden Fragmente.
- AC-6: Checks in `tests/template-sync/render.sh` mit und ohne `FRAGMENTS=cryptography`.
- AC-7: manuell — die Katalogzeile ist eine `*characteristic:*`-Zeile, und beide Skills
  lesen diese Zeilen zur Laufzeit (Codeprüfung, keine Skill-Änderung im Diff).
- AC-8: `just version-rule`, `just check`.

**Einbettung:**

- Berührt: die Kernregeln §8 (managed, jedes Projekt; nur ein Satz, Nummern bleiben —
  vgl. F-083), den Katalog in `modules/standards/README.md`, die managed Fragmente
  `api-design` und `nginx`, Version und CHANGELOG. Keine Skill-Änderung, das MANIFEST
  bleibt (es zählt die Fragmente nicht einzeln auf).
- Bestandsprojekte bekommen §8, `api-design` und `nginx` mit dem nächsten Abgleich; ein
  Override in ihnen bleibt unberührt (bestehende Mechanik).
- Folge-F-Nummer: Eigenschafts-Fragmente im Abgleich anbieten (betrifft auch
  `audit-logging`).

**Alternativen:**

- Alle Regeln direkt in §8: erreicht jedes Projekt sofort, belastet aber Projekte ohne
  eigene Kryptografie mit Regeln, die nicht gelten — verworfen; der Katalog ist für genau
  diesen Fall da.
- Signale als Auslöser (`pypi:cryptography`, Rust-Crates): Der Validator verbietet, in
  einer Katalogzeile Signale und eine Eigenschaft zu mischen, und Krypto-Bibliotheken
  kommen oft nur indirekt ins Projekt — sie würden zu oft greifen. Verworfen.

**Offene Fragen:** keine.

**Entscheidungen:**

- 2026-12-11 — Symmetrisch immer 256 Bit für neuen Code, strenger als das Minimum von BSI
  und NIST: eine prüfbare Regel, Kosten vernachlässigbar.
- 2026-12-11 — Bestandsprojekte: Satz in §8 jetzt, das aktive Angebot im Abgleich als
  eigenes Feature, weil es allen Eigenschafts-Fragmenten fehlt.
- 2026-12-11 — `nginx` bekommt eine TLS-Zeile; nginx ist das einzige Fragment, das TLS
  selbst konfiguriert.
- 2026-12-11 — Ausnahmen für fremd vorgegebene Verfahren als ADR je Ausnahme, mit Termin
  zur erneuten Prüfung.
- 2026-12-11 — Auslöser nur die Eigenschaft, keine Signale (Validator, Fehlalarme).
- 2026-12-11 — Elliptische Kurven nur im hybriden Verfahren und nur Standardkurven der
  Bibliothek; gegen Quantencomputer sind sie wie RSA gebrochen (NIST: nach 2035 unzulässig,
  unabhängig von der Kurvengröße).
- 2026-12-11 — Classic McEliece nicht in neuen Entwicklungen (BSI-Hinweis vom 29.09.2026).

## Plan

**Größe:** M — rund 8 Dateien und unter 200 Zeilen, nur Regeltext, kein Gate und keine
Migration; der Inhalt ist nach der Quellenprüfung klar, die Reichweite (Kernregel §8 in
jedem Projekt) hebt es über S.

**Ansatz:** Ein neues Katalog-Fragment `cryptography` im Stil von `audit-logging` (Regeln
mit fettem Kern und kurzem Grund, englisch), ausgelöst nur über eine Eigenschaft; dazu je
ein Satz in §8, `api-design` und `nginx`. Die Interview-Frage entsteht aus der
Katalogzeile, kein Skill ändert sich. Verworfen: alle Regeln direkt in §8 und Signale als
Auslöser (siehe Spezifikation, Alternativen).

### F-105a — Fragment `cryptography` und Katalog

- `modules/standards/cryptography.md` neu: die Regeln aus AC-2, je mit Grund; Ausnahmen
  per ADR (EC-1, EC-2), Geltungsbereich der TLS-Regel (EC-3), Passwörter bleiben bei
  `api-design` (EC-4).
- Katalogzeile in `modules/standards/README.md` mit `*characteristic:*`.
- Tests: `tests/template-sync/detect.sh` (die Eigenschaft wird nie erkannt),
  `tests/template-sync/render.sh` (mit `FRAGMENTS=cryptography` im Slot, ohne nicht).
- Version 3.16.0 in `plugin.json`, CHANGELOG-Abschnitt „— unveröffentlicht“ mit
  `### Template`.
- Erfüllt AC-1, AC-2, AC-6, AC-7 und AC-8 für diesen Teil.

### F-105b — Verweise in §8, `api-design` und `nginx`

- `core/CODING-STANDARDS.md` §8, Punkt „No hand-rolled crypto/auth“: der Satz zum
  Fragment; die Überschriften bleiben.
- `api-design`: der Satz zum Verschlüsseln sensibler Felder verweist auf `cryptography`.
- `nginx`: die TLS-Zeile nennt TLS 1.3 und die hybride Gruppe zuerst (`ssl_protocols`,
  `ssl_ecdh_curve`), eine klassische Gruppe nur als Rückfall.
- Test: Check in `render.sh` auf die Zeile in §8; CHANGELOG ergänzen.
- Erfüllt AC-3, AC-4, AC-5 und AC-8.

**Erkennung:** entfällt — das Feature führt keine Frameworks, Dependencies, Sprachen
oder Toolchains ein. **Neue Endpunkte, Config, Dependencies:** keine.

## Verlauf

### F-105a — fertig 2026-12-11

**Umgesetzt:** Das Katalog-Fragment `cryptography`
(`plugins/coding-kit/template/modules/standards/cryptography.md`) mit elf Regeln, jede mit
kurzem Grund: hybrider Schlüsselaustausch (ML-KEM-768/-1024, FrodoKEM-976/-1344 als
Alternative) mit der Konstruktion aus Bibliothek oder Protokoll, Standardkurven für den
klassischen Teil, nur TLS 1.3 mit hybrider Gruppe zuerst, 256-Bit-Schlüssel, Hashes ab
SHA-256, austauschbare und langlebige Signaturen, kein Classic McEliece, Verfahren statt
Bibliotheken, Ausnahmen als ADR. Die Katalogzeile löst es nur über die Eigenschaft
„project encrypts, signs or manages keys itself“ aus. Tests in
`tests/template-sync/detect.sh` und `render.sh`, je per Sabotage bewiesen (umbenannte
Hülle, Signal als Auslöser, Fragment im Modul python deklariert). Version 3.16.0,
CHANGELOG mit `### Template`.

**Entscheidungen:**
- Der klassische Rückfall in TLS ist die einzige Stelle, an der ein klassischer
  Schlüsselaustausch allein stehen darf, ohne ADR — die Gegenstelle entscheidet, was sie
  anbietet; TLS 1.2 bleibt aus und ist eine Ausnahme per ADR.
- Passwörter: Das Fragment nennt nur eine bewusst langsame Passwort-Hash-Funktion und
  verweist nicht auf `api-design`, weil ein Projekt mit `cryptography` dieses Fragment
  nicht haben muss.

**Abweichung vom Plan:** keine.

**Funde:** Das unabhängige Review fand drei Unschärfen im Fragment — FrodoKEM ohne
Parametersatz, der TLS-Rückfall nicht als Ausnahme benannt, die Ausnahme ohne den Weg
über eine andere Bibliothek; alle behoben. Keine neuen Aufgaben; die Lücke im Abgleich
steht als F-115.

### F-105b — fertig 2026-12-11

**Umgesetzt:** Kernregel §8 (`plugins/coding-kit/template/core/CODING-STANDARDS.md`):
Der Punkt „No hand-rolled crypto/auth“ nennt das Fragment `cryptography` für Projekte,
die selbst verschlüsseln, signieren oder Schlüssel verwalten, und dass `/prep-step` es
bei der nächsten passenden Aufgabe vorschlägt. `api-design` verschlüsselt sensible Felder
mit den Verfahren aus `cryptography`. `nginx` hat eine eigene TLS-Regel: nur TLS 1.3
(`ssl_protocols TLSv1.3;`), die hybride Gruppe zuerst
(`ssl_ecdh_curve X25519MLKEM768:X25519;`), `X25519` nur als Rückfall; fehlt der
TLS-Bibliothek die Gruppe, ein Image oder Paket mit ihr, bis dahin ein ADR. Test in
`tests/template-sync/render.sh` auf den Satz in §8, per Sabotage bewiesen. CHANGELOG um
die drei Stellen ergänzt.

**Entscheidungen:**
- Nur TLS 1.3 in `nginx` kann alte Clients aussperren; das ist gewollt, weil es hybride
  Gruppen nur in TLS 1.3 gibt — ein Client mit TLS 1.2 wird ein ADR. Der Abgleich ändert
  nur Regeltext, keine nginx-Konfiguration.
- Die Befehle stammen aus der nginx-Doku (über Context7 geprüft); eine Mindestversion
  von OpenSSL nennt die Regel nicht.

**Abweichung vom Plan:** In `nginx` ist die TLS-Regel ein eigener Punkt; „proxy
timeouts and buffer limits“ steht weiter für sich.

**Funde:**
- Das unabhängige Review fand zwei Befunde, beide behoben: §8 und CHANGELOG schickten
  Bestandsprojekte zu `/choose-stack`, das bei gleichem Modul stoppt — jetzt nennen sie
  `/prep-step`; die nginx-Regel band „nur TLS 1.3“ an die hybride Gruppe und schwieg zum
  Fall ohne Gruppe — jetzt getrennt, mit einem Weg für diesen Fall.
- Vorhandener Fehler mitbehoben: Die Katalog-README sagte, `/choose-stack` rüste
  Eigenschafts-Fragmente nach; es fragt sie nur beim Einbau oder Wechsel eines Moduls.
  Die Erfassung von F-115 nannte denselben Weg und ist entsprechend korrigiert.
