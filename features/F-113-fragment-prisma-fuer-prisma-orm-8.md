---
id: F-113
title: Fragment prisma für Prisma ORM 8 prüfen und anpassen
type: change
status: BACKLOG
size:
created: 2026-12-11
done:
depends-on: F-089
superseded-by:
---

# F-113 — Fragment prisma für Prisma ORM 8 prüfen und anpassen

## Erfassung

**Problem:** Das Fragment `prisma` beschreibt Prisma ORM 7. Prisma ORM 8 steht auf npm
schon als Release-Kandidat unter `latest`, `@prisma/client` stabil noch auf 7, und führt
Migrationen anders: Sie liegen unter `migrations/`, entstehen per `migration plan`,
`db migrate` wendet sie an, und Prismas eigene Tabellen liegen im Datenbank-Schema
`prisma`. Projekte, die umsteigen, bekommen im Abschnitt „Schema & migrations“ Regeln,
die nicht mehr passen; ob `$transaction` und `Prisma.sql` noch gelten, ist ungeprüft.

**Ziel:** Das Fragment `prisma` gibt Projekten auf Prisma ORM 7 und auf Prisma ORM 8
Regeln, die zu ihrer Version passen. Gleich bleiben die Absichten der Regeln —
Änderungen nur über committete Migrationen, Integrität in der Datenbank, kein SQL aus
verketteten Strings — und der Fragment-Vertrag im MANIFEST.

**Lösungsskizze:**
- Jede Regel des Fragments gegen die Doku von Prisma ORM 8 prüfen; unterscheidet sich
  nur der Befehl, nennt die Regel beide Versionen, wie R10 aus F-089.
- Ändert sich mehr als der Befehl (Contract statt Schema-Datei, Migrations-Graph,
  `db sign` für bestehende Datenbanken), ein kurzer Abschnitt für den Umstieg.
- Option: ein eigenes Fragment für Prisma ORM 8 — verdoppelt die Pflege, nur wenn die
  Unterschiede für ein Fragment zu groß werden.
- Prüfen, ob die Signale `npm:prisma` und `npm:@prisma/client` für Prisma ORM 8 noch
  greifen.

**Abhängigkeiten:** F-089 (R10 im Abschnitt Tests nennt schon beide Versionen).

**Noch zu analysieren:**
- Wann Prisma ORM 8 stabil erscheint; erst dann lohnt die Prüfung.
- Wie lange Prisma ORM 7 gepflegt wird und das Fragment beide Versionen nennt.
- Ob Bestandsprojekte beim Umstieg mehr brauchen als Regeln, etwa einen Hinweis zu
  `db sign`.
