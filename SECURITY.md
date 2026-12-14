# Security

## Reporting a vulnerability

If you find a security problem in the website or this repository, please **don't open a public issue**. Report it privately:

- use GitHub's **[Report a vulnerability](https://github.com/AUBG-Olympics/NewWebsite/security/advisories/new)** form (Security tab → Advisories), or
- email <!-- TODO(maintainer): contact address -->.

Please describe what you found and how to reproduce it. We'll reply as soon as we can, and we'll let you know when it's fixed.

## For team members

### Never commit secrets

Passwords, API keys, OAuth client secrets, tokens and `.env` files must never be committed, not even to a branch, and not even "temporarily". This repository is public: anything pushed can be copied within minutes, and stays in the Git history even after it's deleted.

### If a secret was exposed

1. **Tell a maintainer immediately.** There's no blame, and speed matters most.
2. The maintainer **replaces** the secret: a new password or key, and the old one is revoked. Deleting the commit or file doesn't make the old secret safe again.
3. Afterwards, the maintainer decides whether the Git history needs cleaning.

### Good habits

- Turn on **two-factor authentication** for your GitHub and Google accounts. Admin access to the site depends on your Google account.
- Only use the development credentials you were given locally. Never use production credentials locally.
- Report anything suspicious, like unexpected admin accounts or strange data, to a maintainer.
