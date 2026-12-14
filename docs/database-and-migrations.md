# Database and migrations

The project uses **MySQL**, accessed through **SQLAlchemy** models. Changes to the database structure are made with **Alembic migrations**.

## What is a migration?

The tables are described in Python classes in `backend/src/db/models/`. But changing a class doesn't change any existing database. A **migration** is a small Python file in `backend/alembic/versions/` with instructions like "add column `team_name` to `form_submissions`". Alembic keeps track of which migrations each database has already run and only runs the new ones. That's how your local database, staging and production all end up with the same structure.

## Your local database

- It runs in the `db` container, and its data is kept in a Docker volume, so it survives `docker compose down`.
- The `migrate` service runs all pending migrations every time you start the project.
- You can connect with any MySQL client at `localhost:3307`, using the user and password from your `.env`.
- To start over with an empty database: `docker compose down -v`, then `docker compose up`. **This deletes all local data.**

## Changing the database structure

### 1. Start from an up-to-date database

```bash
docker compose up -d --wait db
docker compose run --rm migrate
```

### 2. Change the model

Edit or add a class in `backend/src/db/models/`. New model files must be imported in `models/__init__.py`, or Alembic won't see them.

### 3. Generate a migration

```bash
docker compose run --rm migrate python -m alembic revision --autogenerate -m "Add team name to form submissions"
```

A new file appears in `backend/alembic/versions/`. **Open it and read it.** Autogenerate is helpful but not perfect:

- Check that it contains only the changes you intended.
- Renamed columns show up as "drop column + add column", **which would delete the data**. Change them to `op.alter_column(..., new_column_name=...)`.
- If you add a column that isn't nullable to a table that already has rows, give it a `server_default`, or fill it in within the migration.
- Fill in `downgrade()` if reversing the change is possible.

### 4. Apply and check it

```bash
docker compose run --rm migrate
docker compose run --rm migrate python -m alembic current     # should show the new revision as (head)
docker compose run --rm migrate python -m alembic check       # should report no pending changes
docker compose run --rm migrate python -m unittest discover -s tests -v
```

Then use the site locally and check that everything that touches the changed table still works.

### 5. Commit

Commit the migration file **together with** the model change, in the same pull request.

## Rules

- **Never edit or delete a migration that has been merged.** Staging and production have already run it. To fix a mistake, add a new migration.
- **Never run migrations against staging or production yourself.** The deploy does that.
- **Destructive changes need extra care.** Dropping columns or tables, or changing types in a way that loses data, can't be undone by a rollback. Mention it clearly in your pull request.
- **Only one migration "head".** If two branches both add migrations, `alembic heads` shows two heads after merging. Ask a maintainer to help create a merge migration.

## What happens on staging and production

The deploy runs `alembic upgrade head` automatically after copying the new code, so your migration runs on staging as soon as your pull request is merged into `staging`. Check staging carefully afterwards.

Before every deploy, a full database backup is taken. However, the automatic **rollback does not undo migrations**. If a release with a migration has to be reverted, a maintainer restores the database by hand (see [Deployment](deployment.md#rolling-back)). That's one more reason to keep migrations small and well tested.

## History notes

The migration history has a few quirks from when the project was recovered from the hosting server. They're normal, so don't "fix" them:

- There are **two root migrations**: `e2726560a13b_init.py` (creates the original tables) and `cee881e5451e_init.py` (an empty baseline). They're joined by the merge migration `merge_heads_20260326.py`.
- **Restoring migration files doesn't change a database.** Before running migrations against an existing database that wasn't created by them, compare its tables and its `alembic_version` table with the history.
- The division migrations (`f9a2b3c4d5e6`, then `a0b3c4d5e6f7`) drop old columns, and they **can't be downgraded**. See [Event divisions](features/event-divisions.md#database-migrations).
