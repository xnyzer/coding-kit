<!-- fragment:nginx -->
### Nginx

- **`server_tokens off`** — do not advertise the version.
- **Re-declare security headers in every `location` block that sets its own.** Nginx *replaces*
  all inherited `add_header` directives once a block defines any of its own, so repeat them:
  `Content-Security-Policy`, `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`,
  `Referrer-Policy: strict-origin-when-cross-origin`, `Permissions-Policy`.
- **`proxy_http_version 1.1`** for keep-alive to the backend; forward `Upgrade` and `Connection`
  for WebSocket support.
- **Compression** (gzip or brotli) for text MIME types (HTML, CSS, JS, JSON, SVG).
- **SPA cache strategy:** serve `index.html` with `Cache-Control: no-cache` so new deploys show
  immediately; serve content-hashed assets `public, immutable` with a long `expires`.
- **Set `client_max_body_size` explicitly** — do not rely on the small default.
- **HSTS belongs on the TLS-terminating proxy**, not an internal upstream nginx.
- **Terminate TLS with TLS 1.3 only** (`ssl_protocols TLSv1.3;`) **and the hybrid
  post-quantum group first** (`ssl_ecdh_curve X25519MLKEM768:X25519;`); `X25519` stays
  only as the fallback for clients without the hybrid group. If the installation's TLS
  library lacks the hybrid group, move to an image or package that has it; until then,
  as for a client that needs TLS 1.2, the gap is an exception recorded as an ADR.
- Set sensible proxy timeouts and buffer limits.
<!-- /fragment:nginx -->
