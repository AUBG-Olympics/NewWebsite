## Creating new migrations

Before creating a migration, ensure that the local database is running
and the backend dependencies are installed.

Run the following commands from the backend/ directory.

### 1. Update the local database

Ensure the database is up to date with the existing migration chain.

```sh
python -m alembic heads
python -m alembic current
python -m alembic upgrade head
```

### 2. Modify the models

Create or modify the relevant SQLAlchemy models in src/db/models/.

Ensure that new models are imported in src/db/models/__init__.py
and are included in the metadata loaded by Alembic.

### 3. Generate the migration

```sh
python -m alembic revision --autogenerate -m "Description of changes"
```

This generates a migration file in alembic/versions/.

Review the generated file before applying it. Ensure that it contains
only the intended schema changes and does not accidentally modify
or remove unrelated tables or columns.

### 4. Apply the migration

```sh
python -m alembic upgrade head
```

### 5. Verify the migration

```sh
python -m alembic current
python -m alembic check
python -m unittest discover -s tests -v
```

Alembic should report no new upgrade operations after the migration
has been applied.

### 6. Commit the changes

Commit the generated migration alongside the corresponding model
changes. Do not modify or delete existing historical migrations.

Never generate or test new migrations against the production database.
