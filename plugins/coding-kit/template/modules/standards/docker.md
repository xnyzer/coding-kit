<!-- fragment:docker -->
### Docker & containers

**Dockerfile**
- **Multi-stage builds** — separate the build stage (compilers, dev deps) from the runtime stage
  (only artefacts + prod deps). No dev dependencies in the runtime image.
- **Official minimal base images** (current LTS); pin them deliberately and let the updater bump.
- **Run as a non-root user** in every runtime stage — set an explicit UID/GID, `USER` before
  `EXPOSE`/`CMD`. Prefer an official unprivileged image over hand-rolled user hacks.
- **Reproducible installs** — always use the package manager's frozen-lockfile flag.
- **Order layers for caching:** copy manifests → install → copy source → build, so the install
  layer is invalidated only when dependencies change.
- **Healthcheck** in every image; the start-period must cover real startup (migrations, warmup).
  It uses a tool the runtime image contains: Alpine ships `wget`, not `curl`; an image
  without a shell (distroless, scratch) checks through the program itself or leaves the
  check to the orchestrator.
- **Signal handling:** the entrypoint runs the main process as PID 1 (`exec "$@"`) so it receives
  SIGTERM; `#!/bin/sh` with `set -e`.
- **No secrets in images** — not as `ARG`, not as `ENV`; secrets arrive at runtime via the
  orchestrator.

**.dockerignore**
- Exclude everything not needed for the build (docs, logs, coverage, CI config, VCS metadata).
- **Prefix a bare file or folder name with `**/`** (`**/dist`, `**/node_modules`,
  `**/.env`): a bare `dist` only matches at the top of the context and lets `backend/dist`
  in — and a bare `.env` lets `backend/.env` with its secrets into the image. A pattern
  with a path (`backend/.cache`) stays as it is.
- **Measure the context, don't read the file:** in the folder the real build uses as its
  context (the path after `docker build`, `context:` in Compose), export it with
  `printf 'FROM scratch\nCOPY . /\n' | docker build -f - -o type=local,dest=<dir> .` and
  list `<dir>`. This applies the `.dockerignore` at the root of that folder. A Dockerfile
  with its own `<name>.dockerignore` takes precedence over it: save the two lines as
  `<tmp>/probe.Dockerfile`, copy the ignore file to `<tmp>/probe.Dockerfile.dockerignore`
  and build with `-f <tmp>/probe.Dockerfile` instead. A guard in the Dockerfile that
  checks for a build output proves nothing while the host's build output can slip into
  the context.
- Do not exclude files another service needs from the build context.

**Compose / orchestration**
- Every service has a healthcheck; dependents wait on `condition: service_healthy`.
- Restart policy `unless-stopped`; required variables via `${VAR:?message}` so it fails fast.
- Named volumes for persistent data — never anonymous volumes for anything important.
- A complete, commented `.env.example` — every variable documented, no real secrets.
- Ports configurable via env — no hardcoded port numbers.
- **Test services in their own Compose file** (`compose.test.yml`), never as a profile in
  the app's `compose.yml`: Compose resolves the `${VAR:?…}` of every service in a file,
  also outside the active profile, so the app's required variables would stop the test
  run. The file sets its own project name at the top (`name: <app>-test`): without it,
  Compose takes the folder's name, the test services join the app's project, and a
  test service named like an app service (`db`) replaces the app's container.
  `docker compose -f compose.test.yml up --wait` returns once the services are healthy.

**Entrypoint & startup**
- Run migrations before the server starts — a deploy migration, never an auto-destructive one.
- Make seeding opt-in via an env flag; do not reseed on every restart.
- `set -e` up front so a failed step (e.g. a migration) aborts immediately.
- Graceful shutdown: handle SIGTERM, finish in-flight work, close connections cleanly.
<!-- /fragment:docker -->
