# Documentation

## Guides

| Document | For | What's in it |
|---|---|---|
| [Getting started](getting-started.md) | Everyone | Installing the tools, getting access, running the site locally |
| [Project structure](project-structure.md) | Everyone | What each folder contains and where to make common changes |
| [Contributing](../CONTRIBUTING.md) | Everyone | Branches, commits, pull requests, how changes reach the live site |
| [Development guide](development.md) | Everyone | Everyday commands, tests, adding packages |
| [Configuration](configuration.md) | Everyone | Every setting in `.env` and what it does |
| [Database and migrations](database-and-migrations.md) | Anyone changing data models | How to change the database schema safely |
| [Troubleshooting](troubleshooting.md) | Everyone | Common problems and their fixes |
| [Deployment](deployment.md) | Maintainers | Environments, deploying, rolling back, the server |
| [Event divisions](features/event-divisions.md) | Anyone working on events or registrations | How divisions, limits, waitlists and exports work |

## Glossary

**Branch.** A separate line of work in Git. You make your changes on your own branch so they don't affect anyone else until they're reviewed.

**Pull request (PR).** A request to merge your branch into another one, such as `staging`. Teammates review it on GitHub before it's merged.

**`staging`.** The branch, and the website, where changes are tested before going live. Everything merged into `staging` is deployed to https://staging.aubgolympics.com automatically.

**`main`.** The branch that matches the live website. Only maintainers merge into it, and only from `staging`.

**Production.** The real, public website: https://aubgolympics.com.

**Docker / Docker Compose.** Tools that run the whole project (database, backend, frontend) in isolated containers, so you don't have to install Python, Node or MySQL yourself.

**Container.** One running piece of the project inside Docker, for example the `backend` container.

**Migration.** A small Python file that changes the database structure, for example adding a column. Migrations run in order, so every database ends up with the same structure.

**`.env` file.** A private file holding settings and secrets, like passwords and API keys. It is never committed to Git.

**Lock file.** A file that pins the exact version of every package (`frontend/pnpm-lock.yaml`, `backend/requirements.lock.txt`), so everyone and every server uses the same versions.

**Maintainer.** A team member with permission to release to production and manage the server.
