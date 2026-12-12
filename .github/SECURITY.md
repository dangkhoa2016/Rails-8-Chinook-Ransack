# Security policy

> 🌐 Language / Ngôn ngữ: **English** | [Tiếng Việt](SECURITY.vi.md)

Report suspected vulnerabilities privately to [the maintainer](mailto:i.am@dangkhoa.dev). Include the commit SHA, affected component, reproducible steps and impact; redact secrets and personal data. Do not post exploit details or credentials in public issues.

The repository is provided as a learning and portfolio application with sample data, not a security certification or hosted service. Preserve SSL, CSRF, authentication and authorization. Do not expose demo credentials. Review current advisories and validate the deployment environment before using real data.

See [deployment boundaries](../docs/DEPLOYMENT.md).

## Public deployment checklist

Use a fresh anonymized sample database, private strong passwords, stable secret, exact allowed hosts and TLS. Keep seed/reset and signup disabled unless deliberately enabled. Verify rate limits, CSP, roles, email recovery, retention and backup/restore. Review current upstream advisories; hardening is not a vulnerability-free claim.
