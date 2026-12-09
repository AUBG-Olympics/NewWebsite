## Creating new migrations

All commands should be run from the repository root.
Migrations are executed through the Docker Compose migrate service.

### 1. Prepare the database

Start the database and wait until it is healthy:

```sh
docker compose up -d --wait db
```

Apply any pending migrations:

```sh
docker compose run --rm migrate
```

### 2. Modify the models

Create or modify the relevant SQLAlchemy models in
backend/src/db/models/.

Ensure new models are imported in models/__init__.py
and included in the metadata loaded by Alembic.

### 3. Generate the migration

```sh
docker compose run --rm migrate python -m alembic revision --autogenerate -m "Description of changes"
```

The generated migration will appear in backend/alembic/versions/.

Review the generated file before proceeding. Ensure it contains
only the intended schema changes.

### 4. Apply the migration

```sh
docker compose run --rm migrate
```

Alternatively, migrations are applied automatically during
normal Docker Compose startup.

### 5. Verify the migration

```sh
docker compose run --rm migrate python -m alembic current
docker compose run --rm migrate python -m alembic check
docker compose run --rm migrate python -m unittest discover -s tests -v
```

Alembic should report no new upgrade operations.

### 6. Commit the changes

Commit the generated migration alongside the corresponding
model changes.

Do not modify or delete historical migrations.
Never generate or test migrations against a production database.
