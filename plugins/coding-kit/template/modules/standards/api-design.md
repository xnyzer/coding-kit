<!-- fragment:api-design -->
### API design

**Architecture — thin routes, fat services**
- A route does three things: validate/parse input, delegate to a service, return the response.
- Services hold everything else — validation, data access, side effects, logging. Keep route
  handlers free of business logic.

**URLs & methods**
- `/<resource>` — plural, lowercase, kebab-case (`/users`, `/system-settings`).
- Use HTTP methods correctly: GET reads, POST creates, PUT replaces, PATCH partial-updates,
  DELETE removes. PUT and DELETE are idempotent.

**Status codes**
- Success: `200` OK, `201` Created, `204` No Content.
- Client: `400` Bad Request, `401` Unauthorized, `403` Forbidden, `404` Not Found,
  `409` Conflict, `422` Validation Error, `429` Too Many Requests (send `Retry-After`).
- Server: `500` Internal Server Error — never leak stack traces or internals to the client.

**Request / response**
- **Validate every external input server-side** with a schema — body, query, params, headers —
  as an allowlist (core §8).
- Define an explicit **response shape** so internal fields cannot leak by accident.
- No sensitive data in URLs / query parameters.
- Consistent error envelope: `{ code: string, error: string, details?: object }`.
  `code` is required and stable — a machine-readable key such as `auth.token_expired`,
  which a client can also use as its translation key; `error` is text for people and may
  change. Clients branch on `code` only, never on `error`. An unexpected failure gets a
  generic code (e.g. `internal`), never the internal message.
- Paginate large collections (prefer cursor-based); never return an unbounded list.

**Security boundary**
- **Authorize every route explicitly** by permission (core §8) — never by comparing role
  strings; only auth and health endpoints are open.
- **Rate-limit** sensitive endpoints (login, password reset, registration, MFA).
- **Negative tests at the auth boundary** for every protected route (core §10): without a
  token, with an expired one, with one this service did not issue, with a valid token on
  another user's resource, and without the permission. Each is rejected — `401` without
  a valid token, `403` (or `404`, to hide that the resource exists) without the right. A
  test of the success case alone proves nothing about the boundary.
- Beyond core §8 (injection), forbidden by default on web paths — use the safe alternative:
  - rendering raw HTML from input → sanitise first;
  - tokens/sessions in browser web storage → httpOnly, Secure cookies;
  - unstructured `console` logging on a server path → the structured logger.

**Credentials & data protection**
- Hash passwords with a modern, deliberately-slow KDF (never MD5/SHA); encrypt sensitive fields
  at rest with the methods of the `cryptography` fragment (core §8). Secrets come from
  validated env only (core §8) — never in logs, code, or git.
- Data minimisation: select only the fields you need, especially for personal data.
- No personal data in URLs, error responses, or client-visible logs; truncate or hash IP
  addresses in logs.
- Host assets locally — no third-party CDNs, fonts, or trackers on user-facing pages.
- Honour real deletion where the law requires it — a soft-delete flag is a transitional state,
  not erasure.

**Security headers** (set at the app or the terminating proxy — see the `nginx` fragment):
`Content-Security-Policy` (avoid `unsafe-inline`), `X-Content-Type-Options: nosniff`,
`X-Frame-Options: DENY`, `Referrer-Policy: strict-origin-when-cross-origin`,
`Strict-Transport-Security` (≥ 1 year), and `Cache-Control: no-store` for sensitive responses.
<!-- /fragment:api-design -->
