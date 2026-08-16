# Security Policy

## Reporting a vulnerability

Please do not open a public issue for a suspected vulnerability. Use GitHub's
private vulnerability reporting for this repository, or contact the repository
owner privately.

Include the affected component, reproduction steps, impact, and any suggested
mitigation. Reports will be acknowledged as soon as practical.

## Secret handling

The Flutter client must never contain a Supabase service-role key, database
password, Firebase service-account key, OAuth client secret, APNs private key,
football-provider server secret, or signing key. Only client-safe configuration
belongs in `.env`; local `.env` files are ignored by Git.
