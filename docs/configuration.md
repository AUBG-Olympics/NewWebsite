# Configuration

The backend reads its settings from `backend/.env`. That file contains secrets, so it is **never committed**. For local development you get a ready-made one from a maintainer. `backend/.env.sample` shows which settings exist.

Each environment has its own `.env` with its own values:

| Environment | Where its `.env` lives | Who manages it |
|---|---|---|
| Local | `backend/.env` on your computer | You (from the file a maintainer gives you) |
| Staging | On the server, in the staging API folder | Maintainers |
| Production | On the server, in the production API folder | Maintainers |

## Settings

### Application

| Variable | Required | Description |
|---|---|---|
| `APP_ENV` | Yes | Which environment this is: `dev` locally, `staging` on staging, `prod` on production. |
| `SECRET_KEY` | Yes | Signs the login tokens (JWTs). At least 32 characters. |
| `SESSION_SECRET` | Yes | Signs session cookies. At least 32 characters, and **different** from `SECRET_KEY`. |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | Yes | How long a login stays valid, in minutes. |
| `DATABASE_URL` | Yes | Database connection, for example `mysql+pymysql://user:password@localhost/dbname`. See [the password note](#passwords-in-database_url). |
| `FRONTEND_URL` | Yes | The website's address. Used for redirects after login and for CORS. Locally: `http://localhost:5173`. |
| `ADMINS` | Yes | Comma-separated Google emails that get admin access. |

### Google sign-in

| Variable | Required | Description |
|---|---|---|
| `GOOGLE_AUTH_CLIENT_ID` | Yes | OAuth client ID used for signing in |
| `GOOGLE_AUTH_CLIENT_SECRET` | Yes | The matching client secret |
| `GOOGLE_REDIRECT_URI` | Yes | Where Google sends users after sign-in. Locally: `http://localhost:4000/api/auth/callback` |

Local development, staging and production each use their **own** Google OAuth client. Never change the production client's settings to fix a local problem.

### Google Sheets export (production only for now)

| Variable | Description |
|---|---|
| `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET` | OAuth client used for the Sheets/Drive API |
| `GOOGLE_REFRESH_TOKEN` | Lets the backend act on behalf of the export account |
| `GOOGLE_EXPORT_FOLDER_ID` | The Google Drive folder where registration spreadsheets are created |
| `SHEETS_EDITORS` | Comma-separated emails that get edit access to exported spreadsheets |

### Cloudinary image uploads (production only for now)

| Variable | Description |
|---|---|
| `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET` | Cloudinary account credentials |

The deploy refuses to run if Sheets or Cloudinary are configured on **staging**. This keeps test data out of the real spreadsheets and image library. As a result, those two features can't be tested on staging yet.

## Who is an admin

Admin access is decided by the backend, not by Google. Signing in with Google proves who you are, and the backend then checks your email against the allowlist (the `ADMINS` setting, used by `backend/src/util/permissions.py`). To give someone admin access, add their email to `ADMINS` in that environment's `.env` and restart the backend.

<!-- TODO(maintainer): confirm that permissions.py reads ADMINS (and not a hardcoded list), and update this section if not. -->

## Rules for secrets

- Generate secrets randomly, never by hand:
  ```bash
  python3 -c "import secrets; print(secrets.token_urlsafe(48))"
  ```
- Never reuse production secrets locally or on staging.
- Never paste secrets into issues, pull requests, chats or commits.
- If a secret leaks, it has to be **replaced**. Deleting the message or commit doesn't help. Tell a maintainer.

### Passwords in `DATABASE_URL`

`DATABASE_URL` is a URL, so the characters `@ : / # ? % &` and spaces in the password must be URL-encoded. An unencoded `@`, for example, makes the backend try to connect to the wrong host. You can either:

- generate database passwords that only use letters and digits, or
- encode the password first:
  ```bash
  python3 -c "import getpass, urllib.parse; print(urllib.parse.quote(getpass.getpass('Password: '), safe=''))"
  ```
