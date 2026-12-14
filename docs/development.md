# Development guide

Everyday commands and workflows. Run all commands from the **project root**, the folder containing `docker-compose.yml`, unless a section says otherwise.

## Running the project

| Task | Command |
|---|---|
| Start everything (and show logs) | `docker compose up` |
| Start in the background | `docker compose up -d` |
| Start after packages changed | `docker compose up --build` |
| Stop everything | `docker compose down` |
| See what's running | `docker compose ps -a` |
| Follow all logs | `docker compose logs -f` |
| Follow one service's logs | `docker compose logs -f backend` (or `frontend`, `db`, `migrate`) |
| Open a shell in the backend container | `docker compose exec backend bash` |
| Open a shell in the frontend container | `docker compose exec frontend sh` |

> **Warning:** `docker compose down -v` also deletes your local database. Only use it if you really want to start with an empty database.

### Do my changes show up automatically?

- **Frontend:** yes. Vite reloads the page in the browser as soon as you save a file.
- **Backend code:** <!-- TODO(maintainer): confirm whether the backend container runs with auto-reload. --> If a change doesn't seem to take effect, restart the backend: `docker compose restart backend`.
- **`.env` changes:** a restart is *not* enough. Recreate the backend container: `docker compose up -d --force-recreate --no-deps backend`.
- **New or updated packages:** rebuild with `docker compose up --build`.

## Running tests

Backend tests, with the project running:

```bash
docker compose exec backend python -m unittest discover -s tests -v
```

Run a single test file:

```bash
docker compose exec backend python -m unittest discover -s tests -p 'test_auth_redirects.py' -v
```

Some backend tests need a throwaway MySQL database. They're skipped unless `MIGRATION_TEST_ADMIN_URL` is set to a local MySQL admin URL. Never point it at staging or production.

Frontend checks, from the `frontend/` folder:

```bash
pnpm run build             # type-checks and builds; must pass before you open a PR
pnpm run test:divisions    # tests for the division logic
pnpm run lint              # code style checks
```

<!-- TODO(maintainer): confirm the frontend script names in package.json, and whether to run them inside the frontend container instead. -->

## Adding or updating packages

Both parts of the project pin exact versions in a lock file. **Always commit the lock file together with the change that needs it.**

### Frontend (pnpm)

The frontend uses **pnpm**, not npm. Using `npm install` creates a `package-lock.json` that conflicts with `pnpm-lock.yaml`. If one ever appears, delete it.

```bash
cd frontend
pnpm add some-package           # a package the app uses
pnpm add -D some-dev-tool       # a tool only needed for development or building
pnpm update some-package        # update within the allowed version range
```

Commit `package.json` **and** `pnpm-lock.yaml`. If you change `package.json` without updating the lock file, the deploy fails with a `frozen-lockfile` error.

### Backend (pip)

1. Add the package name to `backend/requirements.txt`.
2. Regenerate the lock file using Python 3.12 (the version the servers use) inside Docker:
   ```bash
   docker run --rm -v "$PWD/backend":/app -w /app python:3.12-slim sh -c \
     "pip install -q --root-user-action=ignore -r requirements.txt && \
      pip freeze --exclude pip --exclude setuptools --exclude wheel" \
     > backend/requirements.lock.txt
   ```
3. Rebuild your local containers: `docker compose up --build`.
4. Commit both `requirements.txt` and `requirements.lock.txt`.

Don't edit `requirements.lock.txt` by hand. The deploy installs exactly what's in it on the server.

## Checking for security problems in packages

```bash
# Frontend
cd frontend && pnpm audit --prod

# Backend (uses a throwaway virtual environment)
python3 -m venv /tmp/pip-audit-env
/tmp/pip-audit-env/bin/pip install -q pip-audit
/tmp/pip-audit-env/bin/pip-audit -r backend/requirements.lock.txt --no-deps --disable-pip
rm -rf /tmp/pip-audit-env
```

Fixing what these report is covered under "Adding or updating packages" above. Check the result on staging before it goes to production.

## Frontend settings at build time

The frontend reads these values when it's **built**, not while it's running:

| Variable | Meaning |
|---|---|
| `VITE_API_BASE_URL` | Where the API lives. Defaults to `http://localhost:4000` in development. |
| `VITE_APP_ENV` | Set to `staging` on the staging site. That shows the yellow "Staging environment" banner. |

To try one locally, for example to preview the staging banner:

```bash
echo "VITE_APP_ENV=staging" > frontend/.env.local
docker compose restart frontend
# when you're done:
rm frontend/.env.local && docker compose restart frontend
```

`.env.local` is ignored by Git, and it never affects deploys.

## Before you open a pull request

- [ ] The site runs locally, and your change works there
- [ ] Backend tests pass
- [ ] `pnpm run build` passes in `frontend/`
- [ ] If you changed a model, you added a migration and tested it (see [Database and migrations](database-and-migrations.md))
- [ ] If you changed packages, you committed the lock file
- [ ] `git status` shows no `.env`, build output or dependency folders
