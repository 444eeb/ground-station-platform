# Decisions

Short notes on why I chose one option over another.

## Docker Engine inside WSL2 instead of Docker Desktop
I installed Docker Engine directly in Ubuntu from Docker's official apt
repository. It uses less memory than Docker Desktop (which runs its own VM),
and it is set up the same way as on a real Linux server, so I also practised
managing it as a systemd service.

## Ubuntu 26.04 LTS
I checked the current releases before installing and chose the newest LTS.
I confirmed that Docker and HashiCorp both publish packages for it first.

## Verified downloads
For tools installed as single binaries (kubectl, kind, gitleaks) I verified
each download against the publisher's SHA-256 checksum before installing it.
Tools from apt repositories are verified automatically with the publisher's
GPG signing key.

## Secret scanning in two layers
Locally, a pre-commit hook runs gitleaks on every commit. On GitHub, secret
scanning with push protection is enabled as a second layer.

## uv for Python dependencies
uv replaces pip and venv and writes a lock file (uv.lock) that pins every
package version. Docker and CI install from the lock file, so builds are
repeatable.

## Multi-stage Docker image, non-root user
The first stage installs dependencies; the second copies only the finished
virtual environment into a clean python:3.14-slim image. The final image has
no source tree, tests or build tools, and runs as an unprivileged user (uid
999), which limits the damage if the app were compromised. The container
listens on $PORT (default 8080) because Cloud Run sets that variable.

## Orbit data baked into the image
The ISS TLE is downloaded by a script and included at build time, so the
service works without calling an external API. The trade-off is that the data
ages: the API reports `tle_age_days` and `tle_stale` (true after 14 days), and
the image needs rebuilding to refresh it. Automating that is a possible
later improvement.

## Deterministic tests
Tests use a fixed TLE and a frozen clock instead of live data, so they give
the same result every run and don't depend on the network.
EOF#

cat >> docs/build-log.md <<'EOF'

## Stage 2 — Ground Station API and Docker (28 Nov 2026)

**What I did**
- Added a FastAPI service that predicts ISS passes over a latitude/longitude
  using Skyfield, with `/passes`, `/healthz` and Prometheus `/metrics`.
  The application code was written with AI assistance; I reviewed it, ran
  it and can explain how it works.
- Wrote a script that downloads current ISS orbit data (TLE) from CelesTrak
  and checks it is valid before replacing the old file.
- Managed dependencies with uv and a lock file; 16 pytest tests pass, and
  ruff lint and format checks are clean.
- Built a multi-stage Docker image (331 MB) that runs as a non-root user and
  includes a HEALTHCHECK. I confirmed the container reported "healthy",
  that `id` showed uid 999 rather than root, and that /app contained only
  the virtual environment.

**What went wrong**
- The bundled orbit data was a 2008 placeholder, which gives meaningless
  predictions. I replaced it with current data and the API now reports how
  old the data is.

**What I learned**
- TLE orbit data goes out of date within days, so data freshness has to be
  part of the design.
- The container logs showed health checks from 127.0.0.1 (inside the
  container) and my request from 172.17.0.1 (Docker's bridge gateway).

## uv for Python dependencies
uv replaces pip and venv and writes a lock file (uv.lock) that pins every
package version. Docker and CI install from the lock file, so builds are
repeatable.

## Multi-stage Docker image, non-root user
The first stage installs dependencies; the second copies only the finished
virtual environment into a clean python:3.14-slim image. The final image has
no source tree, tests or build tools, and runs as an unprivileged user (uid
999), which limits the damage if the app were compromised. The container
listens on $PORT (default 8080) because Cloud Run sets that variable.

## Orbit data baked into the image
The ISS TLE is downloaded by a script and included at build time, so the
service works without calling an external API. The trade-off is that the data
ages: the API reports `tle_age_days` and `tle_stale` (true after 14 days), and
the image needs rebuilding to refresh it. Automating that is a possible
later improvement.

## Deterministic tests
Tests use a fixed TLE and a frozen clock instead of live data, so they give
the same result every run and don't depend on the network.

## uv for Python dependencies
uv replaces pip and venv and writes a lock file (uv.lock) that pins every
package version. Docker and CI install from the lock file, so builds are
repeatable.

## Multi-stage Docker image, non-root user
The first stage installs dependencies; the second copies only the finished
virtual environment into a clean python:3.14-slim image. The final image has
no source tree, tests or build tools, and runs as an unprivileged user (uid
999), which limits the damage if the app were compromised. The container
listens on $PORT (default 8080) because Cloud Run sets that variable.

## Orbit data baked into the image
The ISS TLE is downloaded by a script and included at build time, so the
service works without calling an external API. The trade-off is that the data
ages: the API reports `tle_age_days` and `tle_stale` (true after 14 days), and
the image needs rebuilding to refresh it. Automating that is a possible
later improvement.

## Deterministic tests
Tests use a fixed TLE and a frozen clock instead of live data, so they give
the same result every run and don't depend on the network.

## SHA-pinned Actions and checksum-pinned tools
Git tags can be moved. In March 2026 the trivy-action repository was
compromised and its tags were force-pushed to malicious code
(GHSA-69fq-xp46-6x23), so anyone using a tag ran the attacker's code. Every
Action here is pinned to a full commit SHA, with the version in a comment,
and gitleaks and Trivy are downloaded directly and checked against a
SHA-256 before they run. Dependabot proposes updates, and I check its SHAs
against the official tags before merging.

## Least-privilege workflow token
The workflow's GitHub token only has `contents: read`, and checkout uses
`persist-credentials: false`, so the token isn't left on the runner's disk
for later steps.

## No pip in the runtime image
The app runs from its own virtual environment, so pip is only needed while
building. Removing it from the runtime image cleared HIGH vulnerabilities
in packages pip bundles, and leaves less software in the image that could
be exploited.

## Protected main branch
`main` requires a pull request and all three CI checks, and blocks force
pushes and deletion. Required approvals is 0 because I'm the only
contributor, but every change, including mine and Dependabot's, still has
to pass CI.

## Stage 4 – PKI lab
- **Two-tier CA.** Root CA (ECDSA P-384, AES-256-encrypted key, 10 years) only signs the intermediate and CRLs. Intermediate CA (P-384, `pathlen:0`, 5 years) issues every leaf cert, so it can be revoked and replaced without changing what clients trust.
- **The CA decides what goes in a cert.** `copy_extensions = none`; SANs and Extended Key Usage come from the CA config (`server_cert`: serverAuth for localhost, 127.0.0.1, ::1; `client_cert`: clientAuth). A CSR cannot request `CA:TRUE` or extra names.
- **Short-lived leaf certs (90 days, P-256).** Leaf keys are unencrypted so nginx can start unattended; they are protected by `chmod 600`, the `pki/**/private/` ignore rule, and the gitleaks/detect-private-key pre-commit hooks.
- **Committed:** OpenSSL configs, public certs, CRLs. **Not committed:** private keys, CSRs, CA database files (`index.txt`, `serial`, `crlnumber`, `newcerts/`).
- **nginx image:** `nginx:1.30-alpine` (1.30 is the current stable branch). Running version 1.30.8, digest at pull time `nginx@sha256:8eb04fe3b385090e9aa02961f77398ad09b6bf33ab07f6669a5bb7acce22c0d3`. Published on 127.0.0.1 only.
- **mTLS:** `ssl_verify_client on`, `ssl_verify_depth 2` (nginx's default of 1 is too short for leaf → intermediate → root), client CA file = intermediate + root.
- **Revocation by CRL**, with CRLs for both the intermediate and the root (nginx checks every CA in the chain). Operational risk: CRLs expire after 30 days (next update 1 Jan 2027); if not regenerated, every client cert is rejected. OCSP not used; it is unnecessary for a local lab.
