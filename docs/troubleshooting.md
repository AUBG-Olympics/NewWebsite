# Troubleshooting

Start here when something doesn't work. If your problem isn't listed, ask in the team chat and include the exact error message (copy the text rather than taking a screenshot of it). Once it's solved, add it to this page.

## Docker

### `Cannot connect to the Docker daemon` / `docker: command not found`

Docker isn't running. Start Docker Desktop (Windows/macOS), or run `sudo systemctl start docker` (Linux). Check with `docker info`.

### `permission denied while trying to connect to the Docker daemon socket` (Linux)

Your user isn't in the `docker` group: `sudo usermod -aG docker $USER`, then log out and back in.

### `port is already allocated` / `address already in use`

Another program is using one of the project's ports: `5173` (frontend), `4000` (backend) or `3307` (MySQL). Stop that program, or an old copy of this project (`docker compose down`). Find out what's using a port:

```bash
sudo lsof -i :4000        # Linux/macOS
```

### Changes to `.env` have no effect

Restarting isn't enough. The container has to be recreated:

```bash
docker compose up -d --force-recreate --no-deps backend
```

### A package is missing after someone else added it

Rebuild the containers: `docker compose up --build`.

## Windows

### `/usr/bin/env: 'bash\r': No such file or directory` or `$'\r': command not found`

The scripts got Windows line endings. This happens when the project was cloned with Git for Windows into `C:\`. Clone it again **inside WSL** (in the Ubuntu terminal, under `~/`), and run this once in WSL:

```bash
git config --global core.autocrlf input
```

### Everything is very slow

The project is probably on the Windows drive (`/mnt/c/...`). Move it to your WSL home folder (`~/`).

## Backend

### Backend container keeps restarting or exits

```bash
docker compose logs backend
```

Common causes:
- `backend/.env` is missing, or a required setting is empty. Compare it with `.env.sample`.
- `SECRET_KEY` or `SESSION_SECRET` is shorter than 32 characters.
- The `migrate` service failed (see below). The backend only starts after migrations succeed.

### Migration failed

```bash
docker compose logs migrate
docker compose logs db
```

Read [Database and migrations](database-and-migrations.md) before changing anything in the database. If your local database is just in a bad state and you don't need its data, `docker compose down -v` followed by `docker compose up` starts fresh. **This deletes all local data.**

### `Access denied for user ... (using password: YES)`

The database password in `DATABASE_URL` is wrong, or contains characters like `@`, `#` or `%` that need URL-encoding. See [Configuration](configuration.md#passwords-in-database_url).

## Sign-in

### Google says `invalid_client`

`GOOGLE_AUTH_CLIENT_ID` and `GOOGLE_AUTH_CLIENT_SECRET` don't belong to the same OAuth client, or one of them is wrong. Fix `.env` and recreate the backend container.

### Google says `redirect_uri_mismatch`

The callback address must match the one registered with Google **exactly**. Locally it's `http://localhost:4000/api/auth/callback`. Watch out for `127.0.0.1` vs `localhost`, `http` vs `https`, and a trailing `/`.

### Signed in, but "access denied" in the admin panel

Your Google email isn't on the admin list. See [Who is an admin](configuration.md#who-is-an-admin).

## Frontend

### The page loads, but no data appears / CORS errors in the browser console

- Is the backend running? Open http://localhost:4000/api/health.
- `FRONTEND_URL` in `backend/.env` must match the address in your browser exactly, for example `http://localhost:5173`.
- If you set `VITE_API_BASE_URL` yourself, check that it points to the right API, and restart the frontend.

### `ERR_PNPM_OUTDATED_LOCKFILE` / `frozen-lockfile` error in a deploy

`package.json` was changed without updating `pnpm-lock.yaml`. Run `pnpm install` in `frontend/` and commit the updated lock file.

### A `package-lock.json` appeared

Someone ran `npm install`. Delete `package-lock.json`, then use `pnpm` (see the [Development guide](development.md#adding-or-updating-packages)).

## Git

### I committed to the wrong branch

If you haven't pushed yet:

```bash
git switch -c fix/my-actual-branch     # keeps your commits on a new branch
git switch staging
git reset --hard origin/staging        # puts staging back as it was on GitHub
```

Ask if you're unsure. `reset --hard` throws away uncommitted changes.

### I committed a secret

Tell a maintainer **immediately**. The secret has to be replaced, because removing the commit isn't enough once it's been pushed. See [SECURITY.md](../SECURITY.md).

### Merge conflict

See [Contributing → Keep your branch up to date](../CONTRIBUTING.md#5-keep-your-branch-up-to-date). When in doubt, ask, rather than deleting someone else's code.
