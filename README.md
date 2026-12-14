# AUBG Olympics Website

The official website of AUBG Olympics: information about the organization, its team, sponsors and upcoming events, plus online registration for participants and an admin panel for managing events, registrations and site content.

| | Website | API |
|---|---|---|
| **Production** | https://aubgolympics.com | https://api.aubgolympics.com |
| **Staging** (test copy) | https://staging.aubgolympics.com | https://staging-api.aubgolympics.com |

## Quick start

You need **Git** and **Docker** installed. New to the project? Follow the full [Getting started guide](docs/getting-started.md). It covers installing these tools and getting access.

```bash
git clone https://github.com/AUBG-Olympics/NewWebsite.git
cd NewWebsite
# put the development .env file you received into backend/.env
docker compose up --build
```

Then open http://localhost:5173.

## Documentation

| I want to… | Read |
|---|---|
| Set up the project on my computer | [Getting started](docs/getting-started.md) |
| Understand where the code lives | [Project structure](docs/project-structure.md) |
| Make a change and open a pull request | [Contributing](CONTRIBUTING.md) |
| Run tests, add packages, use everyday commands | [Development guide](docs/development.md) |
| Change the database schema | [Database and migrations](docs/database-and-migrations.md) |
| Understand the settings in `.env` | [Configuration](docs/configuration.md) |
| Fix something that doesn't work | [Troubleshooting](docs/troubleshooting.md) |
| Deploy or roll back (maintainers) | [Deployment](docs/deployment.md) |
| Learn how event divisions work | [Event divisions](docs/features/event-divisions.md) |

All documents are listed in the [docs index](docs/README.md), which also has a glossary of the terms used.

## Technology

| Part | Technology |
|---|---|
| Frontend | React, TypeScript, Vite, Tailwind CSS |
| Backend | Python, FastAPI, SQLAlchemy, Alembic |
| Database | MySQL |
| Sign-in | Google OAuth 2.0 + JWT |
| Images | Cloudinary |
| Registration exports | Google Sheets API |
| Local development | Docker Compose |
| Deployment | GitHub Actions to cPanel / CloudLinux hosting |

## Contributing

Work happens on feature branches that are merged into `staging`, tested on the staging site, and then released to production. Read [CONTRIBUTING.md](CONTRIBUTING.md) before opening your first pull request.

## Security

Never commit passwords, API keys or `.env` files. To report a security problem, see [SECURITY.md](SECURITY.md). Please don't open a public issue for it.
