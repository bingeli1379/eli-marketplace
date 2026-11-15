---
name: database-schema-design
description: >
  Use when designing or reviewing a relational schema on PostgreSQL, MySQL, or SQL Server —
  new databases, schema reviews, migrations — or when a schema shows missing PKs/FKs, wrong data
  types, premature denormalization, or EAV tables. For MongoDB documents use mongodb-schema-design;
  for query tuning use sql-query-optimization (PostgreSQL/MySQL) or sql-optimization (SQL Server).
  Keywords: schema design, normalization, 1nf 2nf 3nf, primary key, foreign key, one to many,
  many to many, constraints, check constraint, audit columns, soft delete, denormalization,
  composite key, uuid vs bigserial, timestamptz, datetimeoffset, uniqueidentifier, varchar max,
  entity relationship, ER diagram, erDiagram.
user-invocable: false
license: MIT
---

# database-schema-design

Schema design and review rules for PostgreSQL, MySQL, and SQL Server. Design to 3NF; denormalize only against a measured query, and record the measurement with the decision.

## Rules

| Every table | Why |
|---|---|
| A primary key | Row identity; nothing references a table without one |
| Foreign keys declared, with `ON DELETE` / `ON UPDATE` stated | Referential integrity is the database's job; an implicit default cascade rule is a decision nobody made |
| Every foreign key indexed | PostgreSQL and SQL Server do not index the referencing side (MySQL InnoDB creates one); unindexed FKs are the usual slow JOIN and slow cascade |
| `NOT NULL` on required columns | Optional-by-accident columns leak NULL into every consumer |
| `created_at` / `updated_at` (`TIMESTAMPTZ` on PostgreSQL, `datetimeoffset` on SQL Server) | Debugging and compliance need them after the fact, when they cannot be backfilled |
| Bounded types: `VARCHAR(n)` sized to the domain, `DATE`/`TIMESTAMPTZ` for dates, `DECIMAL` for money | An unbounded or wrong-typed column validates nothing and sorts wrong |
| `CHECK` for closed value sets, ranges | Enforced at the one place every writer passes through |

| Reject in review | Why |
|---|---|
| Dates or money as strings | No arithmetic, no validation, broken ordering |
| Missing FK constraints | Orphans, and no way to tell which rows are wrong |
| EAV (entity-attribute-value) tables | No types, no constraints, every query a pivot — model the common attributes as columns and put the genuinely dynamic tail in `JSONB` / `JSON` with a GIN index |
| Polymorphic associations (one FK column, a type discriminator) | The database cannot enforce the reference |
| Circular FK dependencies | Cannot be populated in order; breaks CASCADE |
| Denormalization with no measurement behind it | Update anomalies bought for a speed-up nobody observed |

**MySQL differences that change the DDL:** no `TIMESTAMPTZ` (use `TIMESTAMP`, stored as UTC), no `gen_random_uuid()` (`UUID()` / `CHAR(36)` or `BINARY(16)`), `JSON` instead of `JSONB`.

**SQL Server differences that change the DDL:** `datetimeoffset` (or `datetime2` stored as UTC), never the legacy `datetime`; `nvarchar(n)` for user-facing text; `decimal(p,s)` for money, not the `money` type; a `uniqueidentifier` key defaults to `NEWSEQUENTIALID()`, since a random `NEWID()` clustered key fragments the table on every insert — or keep a `bigint IDENTITY` clustered key and the GUID as a unique column; no `JSONB` and no GIN — JSON lives in `nvarchar(max)` with an `ISJSON()` CHECK and is indexed through a computed column, unless the version in use has a native `json` type (check the docs for that version). Follow the repo's schema workflow — EF Core migrations, an SSDT `.sqlproj`, or hand-written scripts — rather than introducing another.

## Ship the Schema as Reviewable Artifacts

A schema handed over as prose gets misread. Alongside the DDL, produce whichever of these the change warrants — they are what a reviewer actually checks against.

### ERD

A Mermaid `erDiagram` emitted from the schema just designed, never from memory; a many-to-many names its junction table, since an implicit M:N hides the join row's own columns. When the schema already exists in an ORM, generate the diagram rather than hand-write it — a hand-drawn one drifts from the DDL.

### Row-Level Security policies

When the design is multi-tenant or role-scoped, the tenant boundary belongs in the database, not only in application code — an ORM query that forgets a `WHERE org_id = …` leaks across tenants, RLS does not.

PostgreSQL uses `ENABLE ROW LEVEL SECURITY` plus a policy; SQL Server uses a security policy over an inline table-valued predicate function. Rules for both: enable it on **every** tenant-scoped table (one table missed is the leak); the policy predicate must be index-backed or every query pays a scan; on PostgreSQL the app must connect as a non-owner role — a table owner and `BYPASSRLS` roles ignore policies entirely, which is how RLS silently does nothing in staging.

### Seed data

Ship a seed script that exercises the constraints, not just the happy path: one row per enum value, a soft-deleted row, a row at each FK boundary, and a case that *should* violate a CHECK (kept commented, as the documented negative test). Seeds must be idempotent — `ON CONFLICT DO NOTHING` / `MERGE` — so re-running them on a shared dev DB is safe.

Official references: [PostgreSQL data types](https://www.postgresql.org/docs/current/datatype.html), [PostgreSQL constraints](https://www.postgresql.org/docs/current/ddl-constraints.html), [MySQL data types](https://dev.mysql.com/doc/refman/8.0/en/data-types.html), [SQL Server data types](https://learn.microsoft.com/sql/t-sql/data-types/data-types-transact-sql), [SQL Server row-level security](https://learn.microsoft.com/sql/relational-databases/security/row-level-security).
