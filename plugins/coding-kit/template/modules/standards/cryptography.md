<!-- fragment:cryptography -->
### Cryptography

These rules apply wherever the project itself encrypts, signs, exchanges or stores keys. A
large quantum computer breaks RSA and elliptic-curve cryptography alike, and traffic
recorded today can be decrypted once one exists ("store now, decrypt later") — so key
exchange has to be quantum-safe now, signatures have to be ready to switch. Core §8 still
holds: vetted libraries only, nothing hand-rolled.

- **Key exchange and public-key encryption are hybrid:** a classical method and a
  post-quantum KEM together — ML-KEM-768 or ML-KEM-1024, FrodoKEM-976 or FrodoKEM-1344
  as an alternative. Never one of them alone (the TLS fallback below is the one
  exception): the classical part falls to a quantum computer, and the post-quantum
  methods are young enough that the classical part guards against a flaw in them.
- **Take the hybrid construction from the library or the protocol** — the TLS 1.3 group
  `X25519MLKEM768`, a hybrid KEM the library offers. Never combine the two shared secrets
  yourself: how they are combined decides whether the hybrid holds when one part breaks.
- **The classical part uses standard curves of the library only** — X25519, P-256 or
  P-384, a group order of at least 2^250 — never self-chosen curves. No RSA for new key
  exchange or encryption.
- **TLS, where the project configures it itself:** TLS 1.3 only, with the hybrid group
  offered first. A classical group as a fallback for peers that lack the hybrid one is
  the one place a classical key exchange may stand alone — the peer decides what it
  offers — and needs no ADR. TLS 1.2 stays off; a peer that needs it is an exception
  (below). TLS the platform provides (hosting, a managed load balancer) is outside this
  rule.
- **Symmetric encryption with 256-bit keys:** AES-256-GCM or ChaCha20-Poly1305 —
  authenticated modes only. Grover's algorithm could at best halve a key's effective
  length; 256 bits keep a wide margin at negligible cost.
- **Hashes from SHA-256 up**, from the SHA-2 or SHA-3 family; never MD5 or SHA-1.
  Passwords are not hashed this way — they need a deliberately slow password-hashing
  function.
- **Signatures stay replaceable (crypto-agility):** algorithm and keys are configuration,
  not hard-wired, and a verifier can accept a new algorithm next to the old one — so a
  post-quantum signature can be added without breaking what is already signed. Classical
  signatures (RSA, ECDSA, EdDSA) are deprecated after 2030 and disallowed after 2035
  (NIST IR 8547).
- **Signatures that must stay valid for long** (a PKI, firmware, update channels) are
  hybrid — ML-DSA-65 or ML-DSA-87 together with a classical signature, both must
  verify — or hash-based (SLH-DSA, LMS, XMSS), which may stand alone. Stateful LMS and
  XMSS must never reuse a state.
- **No Classic McEliece in new developments** — BSI advises against it since 2026.
- **Methods, not libraries:** these rules name no library and no version. Before relying
  on a method, check the current documentation of the library in use that it offers it.
- **An exception is an ADR:** where a peer or protocol dictates a method these rules
  exclude (RSA only, TLS 1.2 only), or the library lacks a hybrid and no vetted library
  for the stack offers one — look for one first —, record an ADR in `docs/adr/`: the
  method, the reason, the peer and a date to review it. A missing hybrid is never
  replaced by combining keys yourself.
<!-- /fragment:cryptography -->
