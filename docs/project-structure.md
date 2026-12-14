# Project structure

```text
NewWebsite/
├── frontend/                 The website (React + TypeScript + Vite)
│   ├── src/                  All frontend source code
│   ├── public/               Static files copied as-is (favicon, images…)
│   ├── package.json          Frontend packages and scripts
│   └── pnpm-lock.yaml        Exact package versions (managed by pnpm)
│
├── backend/                  The API (Python + FastAPI)
│   ├── src/
│   │   ├── main.py           Creates the FastAPI app and registers routes
│   │   ├── routes/           API endpoints, one file per area (events, forms, auth…)
│   │   ├── db/
│   │   │   ├── models/       Database tables as SQLAlchemy classes
│   │   │   ├── schemas.py    Request/response shapes (Pydantic)
│   │   │   └── database.py   Database connection setup
│   │   ├── services/         Logic shared between routes (divisions, Google Sheets, Cloudinary)
│   │   └── util/             Helpers: authentication, JWT tokens, admin permissions
│   ├── alembic/versions/     Database migrations (never edit existing ones)
│   ├── tests/                Backend tests
│   ├── requirements.txt      Python packages the app uses directly
│   ├── requirements.lock.txt Exact versions of every Python package (generated)
│   ├── .env.sample           Example of the settings file
│   ├── wsgi.py, passenger_wsgi.py, app.py   Entry points used by the hosting server
│   └── .htaccess             Hosting server configuration
│
├── scripts/
│   ├── deployment/           Scripts that build, deploy and roll back the site
│   └── gum-menu.sh           Optional interactive development menu
│
├── docs/                     Project documentation (you are here)
├── .github/workflows/        GitHub Actions: deploy, rollback, pull request checks
├── docker-compose.yml        Defines the local services (db, migrate, backend, frontend)
├── README.md
└── CONTRIBUTING.md
```

<!-- TODO(maintainer): check frontend/src subfolders (pages/, components/, api/ …) and list them here. -->

## Where do I change…?

| I want to change… | Look in |
|---|---|
| Text, layout or styling of a page | `frontend/src/`, in the page or component file |
| Which URL shows which page | The routes in `frontend/src/`. The app uses React Router. |
| How the frontend calls the API | The API client in `frontend/src/` (search for `VITE_API_BASE_URL`) |
| An API endpoint | `backend/src/routes/` |
| A database table or column | `backend/src/db/models/`, **plus a new migration** (see [Database and migrations](database-and-migrations.md)) |
| Validation of form data | `backend/src/db/schemas.py` |
| Who counts as an admin | See [Configuration](configuration.md#who-is-an-admin) |
| Event divisions, limits, waitlists | `backend/src/services/divisions.py`. See also [Event divisions](features/event-divisions.md). |
| Google Sheets export | `backend/src/services/google_sheets.py`, `division_exports.py` |
| Deployment behaviour | `scripts/deployment/`, `.github/workflows/`. Talk to a maintainer first. |

## How the pieces talk to each other

```text
Browser ──▶ frontend (React) ──HTTP/JSON──▶ backend (FastAPI) ──▶ MySQL
                                                  │
                                                  ├──▶ Google (sign-in, Sheets export)
                                                  └──▶ Cloudinary (image uploads)
```

- The **frontend** is a single-page app. After it's built, it's just HTML/JS/CSS files served by the web server.
- The **backend** is a JSON API under `/api/...`. Its interactive documentation is at http://localhost:4000/docs while the project is running.
- **Sign-in** goes through Google. After that, the backend gives the browser a token (a JWT), which is sent along with admin requests.
