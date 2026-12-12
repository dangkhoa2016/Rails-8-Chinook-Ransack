# Docker and deployment

> 🌐 Language / Ngôn ngữ: **English** | [Tiếng Việt](DEPLOYMENT.vi.md)

[Documentation index](README.md)

The [Dockerfile](../Dockerfile) builds a production Rails runtime with precompiled assets and a non-root application user. Refer to the [Docker commands](../README.md#docker-and-production) for isolated local evaluation.

## Persistent configuration

- Store `SECRET_KEY_BASE` in a secret manager; keep it stable across container replacements.
- Mount a persistent volume at `/rails/storage` for SQLite. Back up the database separately from the source repository.
- Use a trusted HTTPS ingress and preserve Rails SSL, authentication and CSRF checks.
- Configure mail host, sender and delivery service if email recovery is needed.

Production starts with an empty sample catalog and no default users. Enable demo seed/reset options only for disposable sample databases; never expose the documented demo credentials publicly.

## Scope

The single-process SQLite and async Action Cable design is suitable for a self-contained demonstration. Multi-host operation, real business data, mail delivery and authenticated production HTTPS require environment-specific validation. Review current dependency and base-image advisories before deployment.
