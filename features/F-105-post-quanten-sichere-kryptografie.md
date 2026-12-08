---
id: F-105
title: Post-Quanten-sichere Kryptografie in den Projektregeln
type: change
status: BACKLOG
size:
created: 2026-12-08
done:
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
- Das Fragment in die Interview-Fragen von `/define-requirements` und `/prep-step`
  aufnehmen, über den bestehenden Mechanismus für Eigenschafts-Trigger.
- Den Satz zum Verschlüsseln sensibler Felder in `api-design` auf das neue Fragment
  verweisen lassen.
- Verworfen: eine automatische Prüfung im Code, die RSA- oder ECDH-Aufrufe meldet; zu
  schwer für den Nutzen, später als eigenes Feature möglich.

**Abhängigkeiten:** keine.

**Noch zu analysieren:**
- Ob auch Signale (`pypi:cryptography`, `npm:node-forge`, Rust-Crates wie `aws-lc-rs`)
  das Fragment vorschlagen sollen oder nur die Eigenschaft — Signale könnten zu oft
  greifen, weil viele Pakete Krypto-Bibliotheken nur indirekt nutzen.
- Wie die Regel mit Verfahren umgeht, die von außen festgelegt sind (Protokolle,
  Gegenstellen ohne Post-Quanten-Unterstützung): Ausnahme mit Begründung im ADR?
- Primärquellen vor dem Bauen prüfen: Die Recherche stützt sich teils auf Sekundärquellen,
  etwa zum genauen Umfang von NIST IR 8547.
