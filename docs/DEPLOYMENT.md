# Self-hosted deployment

> 🌐 Language / Ngôn ngữ: **English** | [Tiếng Việt](DEPLOYMENT.vi.md)

[Documentation index](README.md)

Deploy a single-host, isolated sample-data instance. No maintainer credentials, private tokens or paid services are required.

## 1. Image

Pull the public image or build from the published source:

```bash
docker pull ghcr.io/dangkhoa2016/rails-8-chinook-ransack:v1.0.0

git clone https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack.git
cd Rails-8-Chinook-Ransack
git checkout v1.0.0
docker build -t rails-8-chinook-ransack .
```

Use one image in subsequent commands. For reproducibility, pin its immutable digest from the release.

## 2. Private runtime environment

Use a private runtime env file outside the checkout (mode 0600) or your hosting secret manager. [env.sample](../env.sample) is a reference, not a source of secrets. Generate SECRET_KEY_BASE with `openssl rand -hex 64` and preserve it across restarts.

| Variable | Production contract |
|---|---|
| RAILS_ENV | production |
| SECRET_KEY_BASE | Stable private random value |
| CHINOOK_ALLOWED_HOSTS | Comma-separated exact DNS hostnames without scheme/port; loopback allowed |
| CHINOOK_ALLOW_REGISTRATION | Defaults to 0; opt in with 1 only after public-access review |
| CHINOOK_DEMO_SEED / CHINOOK_DEMO_RESET | 0 in normal operation |
| ADMIN_EMAIL / ADMIN_PASSWORD | Private seed-only pair; minimum 16 characters |
| USER_EMAIL / USER_PASSWORD | Optional private seed-only Viewer pair |
| PORT / RAILS_MAX_THREADS / RAILS_MIN_THREADS / WEB_CONCURRENCY | 3000 / 5 / 2 / 0 |
| CHINOOK_MAILER_HOST / CHINOOK_MAILER_SENDER | Optional; configure mail delivery separately |
| RAILS_LOG_LEVEL | info |

Do not set SECRET_KEY_BASE_DUMMY at runtime. Ordinary production account creation and password changes require 12 characters; existing passwords are not automatically rotated. No Rails master key is required when supplying SECRET_KEY_BASE via ENV.

## 3. Run

Example: create `$HOME/.config/chinook/runtime.env` with the runtime variables above, omitting seed credentials, and restrict file permissions.

```bash
docker volume create chinook-data
docker run -d --name rails-8-chinook-ransack --restart unless-stopped \
  --env-file "$HOME/.config/chinook/runtime.env" \
  -p 127.0.0.1:3000:3000 \
  --mount type=volume,source=chinook-data,target=/rails/storage \
  ghcr.io/dangkhoa2016/rails-8-chinook-ransack:v1.0.0
docker logs --tail 50 rails-8-chinook-ransack
curl -fsS -H 'X-Forwarded-Proto: https' http://127.0.0.1:3000/up
```

Substitute rails-8-chinook-ransack if you built locally. The entrypoint prepares SQLite. Use a volume writable by the image's non-root rails user. SQLite and async Action Cable are designed for one app process.

## 4. Provision sample data

Use a fresh isolated volume. Inject ADMIN_EMAIL and ADMIN_PASSWORD from your own secret manager, without putting passwords in command history. Then:

```bash
docker exec --env CHINOOK_DEMO_SEED=1 \
  --env ADMIN_EMAIL --env ADMIN_PASSWORD \
  rails-8-chinook-ransack ./bin/rails db:seed
unset ADMIN_EMAIL ADMIN_PASSWORD USER_EMAIL USER_PASSWORD
```

Optionally pass both Viewer variables with additional --env flags. Production import anonymizes incoming sample email, street/billing address, postal code, phone/fax and company fields, preserving relationships and geographic aggregates. Existing rows are not silently rewritten. Production reset, when explicitly enabled, replaces the sample with the same anonymized form and destroys edits. Never seed/reset a real business database. Leave both switches off in ordinary operation.

## 5. HTTPS and public access

Expose only 80/443 and keep the app port private. Configure CHINOOK_ALLOWED_HOSTS with your real DNS hostname. Example Caddy configuration (Caddy installed on host):

```caddyfile
chinook.example.com {
    reverse_proxy 127.0.0.1:3000
}
```

Point DNS to the server, verify TLS and trusted forwarded headers, including X-Forwarded-Proto, and WebSocket upgrades. Do not trust arbitrary client forwarding headers. Verify /up, sign-in, locale, Turbo navigation and charts in a browser.

Production signup defaults off. An administrator can provision private Viewers. Before enabling public signup, review contact-data exposure, privacy notice, account deletion, audit retention, mail delivery/recovery and abuse prevention. Email confirmation is not implemented. Viewer read/CSV export includes catalog/store data; reports are optional grants. Never grant public mutation/admin permissions.

Single-process rate limits return HTTP 429 for authentication POSTs (20/IP/5 minutes), workspace requests (300/account/minute) and exports (10/account/minute). Counters reset on restart; edge rate/size/connection limits and correct client IP handling are still needed. CSP uses same-origin scripts and session-scoped nonces; inline styles remain allowed for compatibility. Permissions Policy denies camera, microphone, geolocation, USB and payment. Preserve SSL, CSRF and authorization.

Optional iframe embedding is disabled by default. Set `CHINOOK_IFRAME_ENABLED=1` and `CHINOOK_FRAME_ANCESTORS` to comma-separated exact HTTPS parent origins only when required by trusted hosting. No wildcards, paths or HTTP origins. This replaces the default frame denial and uses Secure, HttpOnly, SameSite=None, Partitioned session cookies. Keep HTTPS, CSRF and Host Authorization enabled. Verify login, logout and navigation in the actual browser; browsers may differ in partitioned-cookie support. Sessions are scoped to the top-level site.

## 6. Backup, restore and upgrade

Keep runtime secret separately. Stop the application before copying the entire storage directory including SQLite sidecars; do not copy a live database file.

```bash
umask 077
mkdir -p "$HOME/chinook-backups"
backup="$HOME/chinook-backups/storage-$(date -u +%Y%m%dT%H%M%SZ)"
mkdir "$backup"
docker stop rails-8-chinook-ransack
docker cp rails-8-chinook-ransack:/rails/storage/. "$backup/"
docker start rails-8-chinook-ransack
```

If copying fails, keep the original volume and restart the container. Store backups securely offsite. Restore to a separate writable volume with an operator-controlled helper container, boot the matching image, and verify integrity, accounts, counts and FTS. Never overwrite the only working volume.

Before upgrade, retain the previous image digest and volume backup, test the new image with a restored volume, then recreate with the same secret/hostnames/storage. Irreversible migrations require the matching pre-upgrade database snapshot for rollback. Never prune volumes during a routine upgrade.

## 7. Troubleshooting and security scope

| Symptom | Check |
|---|---|
| 403 host blocked | CHINOOK_ALLOWED_HOSTS and proxy Host |
| Redirect loop | HTTPS ingress and X-Forwarded-Proto |
| Empty catalog/no login | One-time private seed |
| 429 | Rate window and proxy/client IP |
| Lost session | Stable secret and persistent SQLite |
| SQLite readonly | Volume ownership and permissions |
| Recovery email fails | Mail configuration and delivery backend |

Review current Ruby, JS, Debian and bundled SQLite advisories before public exposure. FTS5 CVE-2026-152923 remains unresolved until a fixed runtime library is verified. Application hardening is not a fix for an upstream memory-safety vulnerability. This project is a learning/demo application, not a security certification for real business data.
