# AUBG Olympics Website

The official website of AUBG Olympics, providing information about the organization, its members, sponsors, upcoming events and competitions. The website also provides participant registration and an administrative panel for managing events, registrations and website content.

**Production website:** https://aubgolympics.com

**Production API:** https://api.aubgolympics.com

## Technology Stack

| Component | Technology |
|---|---|
| Frontend | React, TypeScript, Vite |
| Styling | Tailwind CSS |
| Backend | Python, FastAPI |
| Database | MySQL |
| ORM | SQLAlchemy |
| Database migrations | Alembic |
| Authentication | Google OAuth 2.0, JWT |
| Image hosting | Cloudinary |
| Registration exports | Google Sheets API |
| Containerization | Docker, Docker Compose |

## Prerequisites

The following tools are used throughout the development process:

| Dependency | Required for Docker setup | Purpose |
|---|---|---|
| Git | Yes | Version control |
| Docker | Yes | Running application containers |
| Docker Compose v2 | Yes | Managing application services |
| Python 3 | No | Native backend development |
| Node.js and npm | No | Native frontend development |
| Gum | No | Interactive development menu |

Python 3.11 is currently used by the backend Docker container.

Windows users can use Docker Desktop with the WSL 2 backend. WSL is recommended when using the project's shell scripts.

Verify that the required tools are installed:

```bash
git --version
docker --version
docker compose version
```

For native development and optional development utilities:

```bash
python --version
node --version
npm --version
gum --version
```

## Getting Started

### 1. Clone the Repository

```bash
git clone <repository-url>
cd NewWebsite
```

### 2. Configure Environment Variables

Obtain the development `.env` file from the project maintainer through a secure channel.

Place the file in the backend directory:

```text
NewWebsite/
├── backend/
│   ├── .env
│   └── .env.sample
├── frontend/
├── scripts/
└── docker-compose.yml
```

The `backend/.env.sample` file provides a reference for the required configuration variables.

Do not use production credentials for local development.

### 3. Start the Application

There are two ways to start the application.

#### Option A — Docker Compose

This is the recommended method for new developers and does not require Gum.

From the repository root, run:

```bash
docker compose up --build
```

For subsequent launches, the following is usually sufficient:

```bash
docker compose up
```

Docker Compose starts the following services:

- `db` — MySQL database.
- `migrate` — Applies the required database migrations.
- `backend` — FastAPI backend.
- `frontend` — React development server.

The backend starts after the database becomes healthy and database migrations complete successfully.

#### Option B — Interactive Development Menu

The project provides an interactive development menu powered by Gum.

Ensure Gum is installed and run:

```bash
./scripts/gum-menu.sh
```

If the script is not executable, run:

```bash
chmod +x scripts/gum-menu.sh
```

Alternatively:

```bash
bash scripts/gum-menu.sh
```

Gum is optional and is not required when starting the application directly through Docker Compose.

### 4. Access the Application

| Service | Address |
|---|---|
| Frontend | http://localhost:5173 |
| Admin panel | http://localhost:5173/admin |
| Backend API | http://localhost:4000 |
| Swagger documentation | http://localhost:4000/docs |
| API health check | http://localhost:4000/api/health |
| MySQL (host port) | localhost:3307 |

## Development Authentication

Development and production use separate Google Cloud projects and OAuth clients.

Developers do not need to modify the production OAuth configuration to test authentication locally.

### Signing In

1. Obtain the development environment configuration from the project maintainer.
2. Ensure your Google account has been granted the necessary development access.
3. Start the application.
4. Navigate to http://localhost:5173/admin.
5. Sign in with Google.

Administrator permissions are determined by the backend allowlist in:

```text
backend/src/util/permissions.py
```

Successfully authenticating with Google does not automatically grant administrator privileges.

### OAuth Configuration

The development OAuth client uses the following authorized redirect URI:

```text
http://localhost:4000/api/auth/callback
```

Production OAuth settings must not be modified for local development.

## Environment Variables

Backend configuration is managed through `backend/.env`.

### Application Configuration

| Variable | Description |
|---|---|
| `APP_ENV` | Application environment (`dev` or `prod`) |
| `SESSION_SECRET` | Session signing secret |
| `SECRET_KEY` | JWT signing secret |
| `ALGORITHM` | JWT signing algorithm |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | JWT validity period |
| `DATABASE_URL` | SQLAlchemy database connection string |
| `FRONTEND_URL` | Frontend URL |

### Google Authentication

| Variable | Description |
|---|---|
| `GOOGLE_AUTH_CLIENT_ID` | Google OAuth authentication client ID |
| `GOOGLE_AUTH_CLIENT_SECRET` | Google OAuth authentication client secret |
| `GOOGLE_REDIRECT_URI` | OAuth callback URL |

### Google Sheets Integration

| Variable | Description |
|---|---|
| `GOOGLE_CLIENT_ID` | Google Sheets OAuth client ID |
| `GOOGLE_CLIENT_SECRET` | Google Sheets OAuth client secret |
| `GOOGLE_REFRESH_TOKEN` | Google API refresh token |
| `GOOGLE_EXPORT_FOLDER_ID` | Destination Google Drive folder |

Google Sheets export configuration is separate from user authentication. Export functionality may require additional development credentials.

### Security

- Never commit `.env` files or credentials to version control.
- Obtain development credentials through a secure channel.
- Never reuse production JWT or session signing secrets in development.
- Never distribute production Google API credentials.
- Do not modify production configuration to resolve local development issues.

## Common Development Commands

All Docker Compose commands should be executed from the repository root.

### Start the Application

```bash
docker compose up
```

### Start in the Background

```bash
docker compose up -d
```

### Stop the Application

```bash
docker compose down
```

### Rebuild Containers

```bash
docker compose up --build
```

### View Logs

```bash
docker compose logs -f
```

View logs for a specific service:

```bash
docker compose logs -f backend
docker compose logs -f frontend
docker compose logs -f db
```

### Check Container Status

```bash
docker compose ps -a
```

### Access the Backend Container

```bash
docker compose exec backend bash
```

### Access the Frontend Container

```bash
docker compose exec frontend sh
```

### Reload Backend Environment Variables

Changes to environment variables require the backend container to be recreated:

```bash
docker compose up -d --force-recreate --no-deps backend
```

Restarting an existing container does not reload environment variables supplied through Docker Compose.

## Database and Migrations

The development database runs inside a MySQL Docker container.

The database is persisted using a Docker volume, meaning that stopping or recreating the application containers does not normally delete database contents.

Database schema changes are managed through Alembic.

The `migrate` service automatically applies migrations when starting the application through Docker Compose.

For additional migration documentation, refer to:

- `backend/MIGRATIONS.md`
- `backend/RECOVERY.md`

**Warning:** Running `docker compose down -v` deletes the Docker volumes associated with the project, including the local database.

## Testing

### Authentication Tests

With the application running, execute:

```bash
docker compose exec backend python -m unittest discover \
    -s tests -p 'test_auth_redirects.py' -v
```

Additional backend and frontend tests are available in their respective `tests` directories.

Some backend integration tests require access to a disposable MySQL database.

## Troubleshooting

### Docker Is Not Running

Ensure that the Docker daemon or Docker Desktop is running.

Check its status with:

```bash
docker info
```

### Port Already in Use

The default development ports are:

- `5173` — Frontend
- `4000` — Backend
- `3307` — MySQL

Ensure that another application is not occupying these ports.

Changing the frontend or backend port may require corresponding updates to environment variables and Google OAuth redirect configuration.

### Backend Fails to Start

Inspect the backend logs:

```bash
docker compose logs backend
```

Verify that `backend/.env` exists and contains all required configuration variables.

Application secrets must meet the configured minimum length requirements.

### Database Migration Failure

Inspect the database and migration logs:

```bash
docker compose logs db
docker compose logs migrate
```

Refer to `backend/MIGRATIONS.md` before attempting to modify or reset the database.

### Google OAuth: `invalid_client`

Verify that `GOOGLE_AUTH_CLIENT_ID` and `GOOGLE_AUTH_CLIENT_SECRET` belong to the same development OAuth client.

Recreate the backend container after updating the credentials.

### Google OAuth: `redirect_uri_mismatch`

Ensure that the configured OAuth callback matches the authorized redirect URI in Google Cloud Console exactly.

The default development callback is:

```text
http://localhost:4000/api/auth/callback
```

### Authentication Works but Admin Access Is Denied

Verify that your Google account is included in the administrator allowlist in `backend/src/util/permissions.py`.

### CORS Errors

Verify that `FRONTEND_URL` matches the origin from which the frontend is being accessed.

The default development frontend origin is:

```text
http://localhost:5173
```

### Environment Changes Have No Effect

Recreate the backend container instead of restarting it:

```bash
docker compose up -d --force-recreate --no-deps backend
```

## Contributing

Create a separate branch for each feature or bug fix.

```bash
git switch main
git pull
git switch -c feature/feature-name
```

Commit changes with descriptive commit messages and submit a pull request for review.

Do not commit credentials, local databases, generated build artifacts or dependency directories.

## Documentation Status

This documentation is an initial development setup guide. It should be updated as additional installation requirements, platform-specific issues and troubleshooting procedures are identified.

Native installation procedures, production deployment instructions and Google Sheets development configuration require further documentation.
