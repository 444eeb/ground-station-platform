11#Build log
## Stage 0 — Guardrails (26 Nov 2026)

**What I did**
Before writing any code or creating any infrastructure, I set up cost and
security controls:
- Created the public GitHub repo with GitHub secret scanning and push
  protection enabled, so a commit containing a key is rejected.
- Started a Google Cloud free trial and created the project. I added a £5
  monthly budget with alerts at 25/50/90% actual and 100% forecast spend,
  and excluded promotional credits so that the budget tracks real usage
  rather than showing £0 while the trial credit absorbs it.
- Created an AWS account on the Free plan (no payment card required), turned
  on MFA for my AWS Builder ID sign-in, and added a zero-spend budget.
- Turned on 2-step verification on GitHub and Google.

**What went wrong**
- AWS's sign-up has moved to a new "Settings / Projects" model, which did not
  match the guide I was following. While exploring it, I closed my first
  project by mistake, which closed its AWS account.
- Google Cloud's budget page had renamed "Credits" to "Savings", so the
  option to exclude trial credit was in a different place.

**How I fixed it**
- I checked the project page, which confirmed the project was in a 90-day
  post-closure period and could be reopened via AWS Support. Because the Free
  plan and credits belonged to my sign-in rather than the closed project, I
  created a new project instead. The closed one incurs no cost.
- For the budget, I found that the trial credit counts as "Promotional
  credits" and unticked only that option.

**What I learned**
- Budgets only send alerts; they don't stop resources. Staying on free plans
  and tearing resources down are the real protection.
- In cloud consoles, read what an action does before confirming it.


## Stage 1 — Windows workstation (27 Nov 2026)

**What I did**
- Installed WSL2 and Ubuntu 26.04 LTS. I checked the current releases first
  and chose the newest LTS after confirming Docker and HashiCorp support it.
- Limited WSL to 8 GB RAM, 6 CPUs and 4 GB swap with a `.wslconfig` file so
  that Windows stays responsive.
- Installed Docker Engine from Docker's official apt repository, ran it as a
  systemd service and added my user to the `docker` group (aware that this
  group is effectively root access).
- Installed gcloud, Terraform, kubectl, kind and AWS CLI v2. For single-binary
  tools I verified SHA-256 checksums before installing.
- Set up an Ed25519 SSH key for GitHub, verified GitHub's host fingerprint
  against its published value, and enabled SSH commit signing. My commits now
  show as "Verified" and use a private noreply email.
- Added a hardened .gitignore (Terraform state, credentials, private keys) and
  a pre-commit hook that runs gitleaks on every commit. I tested it by trying
  to commit a fake GitHub token, and the commit was blocked.

**What went wrong**
- My first plan was Ubuntu 24.04. When I checked, 26.04 LTS was already out,
  so I installed WSL on its own first, then picked 26.04 from the catalogue.
- A typo in a `ps` command (missing `-o`) gave an error; I read the usage
  message and fixed it.
- The terminal seemed to freeze. It had gone into "Select" mode after a
  click; pressing Esc fixed it.

**What I learned**
- apt repositories verify packages using the publisher's GPG key, while
  standalone downloads need a manual checksum check.
- SSH host fingerprints protect against connecting to an impostor server.
  It's the same trust problem that TLS certificates solve.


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
- The pre-commit trailing-whitespace hook blocked my first commit because
  CelesTrak pads the TLE name line with spaces. Instead of just accepting the
  hook's fix, I changed the download script to strip trailing whitespace, so
  future updates pass the check automatically.

**What I learned**
- TLE orbit data goes out of date within days, so data freshness has to be
  part of the design.
- The container logs showed health checks from 127.0.0.1 (inside the
  container) and my request from 172.17.0.1 (Docker's bridge gateway).

## Stage 3 — CI with GitHub Actions (30 Nov 2026)

**What I did**
- Added a GitHub Actions workflow with three jobs: lint and test (ruff,
  pytest), secret scan (gitleaks over the full git history), and build and
  scan (Docker build, a smoke test that waits for "healthy", calls /passes
  and checks the container isn't running as root, then Trivy scans of the
  Dockerfile and the image). The workflow was written with AI assistance;
  I reviewed it, checked the pins myself and ran it.
- Pinned every Action to a full commit SHA, and installed gitleaks and Trivy
  from release tarballs checked against hard-coded SHA-256 checksums. I
  confirmed the SHAs with a small script that asks GitHub which commit each
  tag points to (`git ls-remote`), and the checksums against the official
  checksum files.
- Limited the workflow's token to `contents: read`.
- Added Dependabot for GitHub Actions, uv and Docker.
- Protected `main` with a ruleset: changes must go through a pull request,
  all three checks must pass, and force pushes and deletion are blocked. I
  tested it by pushing an empty commit straight to `main`, and GitHub
  rejected it (GH013).
- Reviewed and merged Dependabot's first PR (actions/checkout v6.1.0 to
  v7.0.1, setup-uv v7.6.0 to v10.4.0) after confirming with my own script
  that its new SHAs matched the official tags.

**What went wrong**
- Before CI had ever run, a local Trivy scan found 6 HIGH vulnerabilities,
  so the pipeline would have failed. None were in my app's dependencies.
  Searching inside the image showed that urllib3 and msgpack were copies
  bundled inside pip, which comes with the python:3.14-slim base image.
  setuptools also disappeared with the same fix, so it came from pip too.
  The sixth was Debian's libzstd1, which already had a fix available. I
  applied OS updates in the runtime stage and removed pip and its bundled
  wheel, because the app runs from its own virtual environment and never
  uses pip. The re-scan showed 0, and the app still started healthy.
- My first rebuild failed because I accidentally pasted a `nano` command
  into the Dockerfile. Trivy then scanned the old image with the same tag,
  which made it look as if the fix hadn't worked.
- The Dockerfile puts the app's virtual environment first on PATH before
  the cleanup step, so `python -m pip` would have run the venv's Python,
  which has no pip. I called the base image's Python by its full path.

**What I learned**
- An image scan reports everything in the image, not just my code. Finding
  where each package actually lives comes before choosing a fix.
- When a build fails, the old image with the same tag is still there, so
  always check the build finished before trusting a scan.
- Dependabot PRs still need reviewing: a pinned SHA is only as trustworthy
  as the check behind it.
