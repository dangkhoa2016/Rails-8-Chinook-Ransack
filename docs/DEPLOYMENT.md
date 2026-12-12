# Docker and deployment

> 🌐 Language / Ngôn ngữ: **English** | [Tiếng Việt](DEPLOYMENT.vi.md)

[Documentation index](README.md)

The [Dockerfile](../Dockerfile) builds a production Rails runtime with precompiled assets and a non-root application user. Refer to the [Docker commands](../README.md#docker-and-production) for isolated local evaluation.

## Persistent configuration

- Store `SECRET_KEY_BASE` in a secret manager; keep it stable across container replacements.
- Mount a persistent volume at `/rails/storage` for SQLite. Back up the database separately from the source repository.
- Use a trusted HTTPS ingress and preserve Rails SSL, authentication and CSRF checks.
- Configure mail host, sender and delivery service if email recovery is needed.

Production starts with an empty sample catalog and no default users. Only enable `CHINOOK_DEMO_SEED=1` for a disposable sample database, with private `ADMIN_EMAIL` and `ADMIN_PASSWORD` (minimum 16 characters, not a published demo password). `USER_EMAIL` and `USER_PASSWORD` are an optional pair. Local defaults are restricted to development/test. Seed credentials do not rotate existing accounts. Keep seed/reset disabled during ordinary public operation. Rails accepts `SECRET_KEY_BASE` directly from ENV; use encrypted credentials and a private master key only if needed. Never set `SECRET_KEY_BASE_DUMMY` at runtime.

## Scope

The single-process SQLite and async Action Cable design is suitable for a self-contained demonstration. Multi-host operation, real business data, mail delivery and authenticated production HTTPS require environment-specific validation. Review current dependency and base-image advisories before deployment.
