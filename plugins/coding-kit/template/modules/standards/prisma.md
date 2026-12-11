<!-- fragment:prisma -->
### Prisma

- **Use the ORM for all queries** — no raw SQL without a compelling reason; when unavoidable,
  only parameterised `Prisma.sql` tagged templates, never string interpolation.
- **Select deliberately** — fetch only the fields you need; don't over-fetch whole relations.
- **No N+1** — use `include`/`select` or batch queries.
- **Paginate** large result sets; never return an unbounded list.
- **Wrap related writes in a transaction** (`$transaction`) so they commit or roll back together.
- **One shared client instance** — never construct a client per request.
- **Handle constraint violations explicitly** (e.g. unique conflicts) — map them to a clean
  domain error; never leak the raw database error to the client.

**Schema & migrations**
- Every change goes through a generated migration — **no manual database edits**.
- Migrations are **immutable**: once created/applied, never edit one — add a new migration.
- **Enforce integrity in the database:** foreign-key constraints, and unique constraints on
  natural keys (email, slug, …), not only in application code.
- **Index** the columns used in filters, joins, and sorts.
- Destructive changes (drop, column removal) only with an accompanying data migration.

**Tests**
- **The test database gets its schema from the committed migrations** —
  `prisma migrate deploy` up to Prisma ORM 7, `prisma db migrate` from Prisma ORM 8 —
  never from a schema sync such as `prisma db push`: the tests would pass against a
  schema that production never gets.
- **Isolate tests by truncating before each test**, not by a transaction around the
  test: that transaction cannot roll back the transactions the code under test opens
  itself. Read the table list from the database at runtime, leave out Prisma's own
  bookkeeping — the table `_prisma_migrations` up to Prisma ORM 7, the schema `prisma`
  from Prisma ORM 8 — and reset identity counters. A fixed table list misses the next
  new table; truncated bookkeeping leaves the next migration run without a record of
  what it applied. Truncation isolates only tests that do not run at the same time:
  test files that share the database run one after another, or each worker gets its
  own database.
<!-- /fragment:prisma -->
