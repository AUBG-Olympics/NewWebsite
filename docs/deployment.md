# Deployment

*Mainly for maintainers. Everyone else just needs to know that merging into `staging` deploys staging automatically.*

## Environments

| | Local | Staging | Production |
|---|---|---|---|
| Website | http://localhost:5173 | https://staging.aubgolympics.com | https://aubgolympics.com |
| API | http://localhost:4000 | https://staging-api.aubgolympics.com | https://api.aubgolympics.com |
| Git branch | your branch | `staging` | `main` |
| Deployed | – | automatically on every push to `staging` | manually, by a maintainer |
| Database | Docker container | own database and user | own database and user |
| Sheets / Cloudinary | development credentials | disabled | enabled |

Staging and production run on the same cPanel/CloudLinux hosting account. Each one has its own Python virtualenv (managed by the CloudLinux Python Selector), its own `.env` and its own database. The staging site shows a yellow banner, and search engines are told not to index it.

## How a deploy works

Deploys are run by GitHub Actions (`.github/workflows/deploy.yml`):

1. **Build** on GitHub's runner: the frontend is compiled with `VITE_API_BASE_URL` and `VITE_APP_ENV` for the target environment, and the backend files are collected (`scripts/deployment/build.sh`).
2. **Upload** the release to the server, together with the deployment scripts.
3. **Preflight** on the server (`scripts/deployment/deploy.sh`):
   - checks the environment's `.env`: required settings, secret lengths, OAuth callback, staging/production database separation
   - previews which files will change
   - compares the server's Python packages with the release's `requirements.lock.txt`, and if they differ, downloads the exact versions first
   - checks that no migration on the server is missing from the release

   If anything fails here, **nothing** on the live site has been touched.
4. **Backup:** frontend files, backend files, `.env`, the installed package list and a full **database dump** (`backup.sh`).
5. **Update Python packages** to match the lock file, if needed.
6. **Sync backend code**, then run `alembic upgrade head`.
7. **Restart** the app through the CloudLinux selector, then **health checks** (`/api/health`, `/api/events/`).
8. **Publish the frontend**: assets first, `index.html` last, so visitors never get a page pointing to files that don't exist yet.
9. Old backups (newest 10 kept) and old releases (newest 5 kept) are cleaned up.

A **dry run** (`--dry-run`) does steps 1 to 3 only and changes nothing.

## Deploying

### Staging

Merge into `staging`, and that's it. Follow the run in the **Actions** tab. To deploy a feature branch to staging without merging it (for example, to try something):

```bash
gh workflow run deploy.yml --ref feature/my-branch -f environment=staging -f mode=--dry-run   # preview
gh workflow run deploy.yml --ref feature/my-branch -f environment=staging -f mode=--apply     # deploy
```

### Production

Production deploys only run from `main`, and they need approval from a required reviewer of the `production` environment.

1. Merge `staging` into `main` through a pull request, using **"Create a merge commit"**.
2. Run a dry run, and read the file and package changes in the log:
   ```bash
   gh workflow run deploy.yml --ref main -f environment=production -f mode=--dry-run
   gh run watch
   ```
3. Deploy:
   ```bash
   gh workflow run deploy.yml --ref main -f environment=production -f mode=--apply
   ```
4. Check the live site. Features that can't be tested on staging, like **Google Sheets export and image uploads**, need extra attention.

You can also use **Actions → Deploy → Run workflow** on GitHub.

## Rolling back

The Rollback workflow restores **files and Python packages** from a backup taken before a deploy.

```bash
# list the available backups (newest first), without changing anything
gh workflow run rollback.yml --ref main -f environment=production -f mode=--dry-run

# preview, then restore a specific backup
gh workflow run rollback.yml --ref main -f environment=production -f backup_id=20261214-122438-ATgGXI -f mode=--dry-run
gh workflow run rollback.yml --ref main -f environment=production -f backup_id=20261214-122438-ATgGXI -f mode=--apply
```

The rollback refuses, and **manual recovery** is needed, when:

- **the release included a migration.** The database has already been changed, and the rollback doesn't restore databases. Restore the dump from `<backup>/database.sql.gz` by hand: first on staging as practice, then on production.
- the backup is from before the current backup format (it has no `requirements.lock.txt`, or an old `alembic.ini`).

## Server layout

```text
~/deployments/scripts/            deployment scripts (shared; uploaded on every run)
~/deployments/                    production: backups/, incoming/, current-release, deploy.lock
~/deployments-staging/            staging:    backups/, incoming/, current-release, deploy.lock
~/api.aubgolympics.com/           production backend  (+ .env, passenger.log)
~/staging-api.aubgolympics.com/   staging backend     (+ .env, passenger.log)
~/www/root/                       production frontend
~/staging.aubgolympics.com/       staging frontend
~/virtualenv/<app>/3.12/          Python virtualenvs (CloudLinux Python Selector)
```

- **App logs:** `passenger.log` in each backend folder.
- **Deployed release:** the `current-release` file in each deployment folder.
- **`.htaccess` files** are never touched by deploys. Edit them on the server.

The scripts folder is shared, so every run (including a staging run from a feature branch) replaces the scripts production uses. Keep changes to `scripts/deployment/` compatible with both environments, and merge them to `main` promptly.

## GitHub setup

| Item | Where | Purpose |
|---|---|---|
| `SSH_PRIVATE_KEY` | Settings → Secrets → Actions | Deploy key (no passphrase), authorized on the server |
| `SSH_KNOWN_HOSTS` | Settings → Secrets → Actions | The server's pinned host key (`ssh-keyscan -p 1022 <host>`) |
| `staging` / `production` environments | Settings → Environments | Deployment history. Production requires a reviewer and only allows `main`. |
| Rulesets for `main` and `staging` | Settings → Rules | No direct pushes or force pushes. PRs into `main` must come from `staging`. |

## Deploying from your own computer

The workflows are the normal way to deploy. For emergencies, the same steps can be run locally with SSH access to the server:

```bash
RELEASE_ID="$(git rev-parse --short HEAD)-local-$(date -u +%Y%m%d-%H%M%S)"
bash scripts/deployment/build.sh staging "$RELEASE_ID"
bash scripts/deployment/sync-to-server.sh staging "$RELEASE_ID" <ssh-alias>
bash scripts/deployment/deploy-to-server.sh staging "$RELEASE_ID" --dry-run <ssh-alias>
```
