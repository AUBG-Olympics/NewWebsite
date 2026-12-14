# Getting started

This guide takes you from nothing to the website running on your own computer. It takes about 30 to 60 minutes the first time, mostly waiting for downloads.

## What you'll end up with

Four programs running inside Docker on your computer:

| Service | What it is | Address |
|---|---|---|
| `frontend` | The website (React) | http://localhost:5173 |
| `backend` | The API the website talks to (FastAPI) | http://localhost:4000 |
| `db` | A local MySQL database with test data | `localhost:3307` |
| `migrate` | Sets up the database structure, then stops | – |

Everything is local. Nothing you do here affects the real website.

## 1. Install the tools

### Git

- **Windows:** install Git inside WSL (see the Docker section below): `sudo apt install git`
- **macOS:** run `git --version` in Terminal. If Git isn't installed, macOS offers to install it.
- **Linux:** `sudo apt install git` (Ubuntu/Debian), `sudo dnf install git` (Fedora), `sudo pacman -S git` (Arch)

Tell Git who you are. Use the same email as your GitHub account:

```bash
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

### Docker

- **Windows:**
  1. Install [WSL 2](https://learn.microsoft.com/windows/wsl/install) by opening PowerShell as Administrator and running `wsl --install`. Restart when asked. This gives you an Ubuntu terminal.
  2. Install [Docker Desktop](https://www.docker.com/products/docker-desktop/), and in its settings, turn on **"Use the WSL 2 based engine"**.
  3. **Do all project work inside the Ubuntu (WSL) terminal**, not PowerShell. Clone the project into your WSL home folder (`~/`), not into `C:\`, so scripts work correctly and everything runs much faster.
- **macOS:** install [Docker Desktop](https://www.docker.com/products/docker-desktop/) and start it once.
- **Linux:** install [Docker Engine](https://docs.docker.com/engine/install/) and the Compose plugin. Then add yourself to the `docker` group so you don't need `sudo`: `sudo usermod -aG docker $USER`, then log out and back in.

Check that everything works:

```bash
git --version
docker --version
docker compose version
docker run --rm hello-world
```

The last command should print "Hello from Docker!".

### A code editor

Any editor works. [VS Code](https://code.visualstudio.com/) is a good default. On Windows, install its **WSL** extension and open the project with `code .` from the Ubuntu terminal.

### Optional extras

You don't need these to run the project:

- **Node.js and pnpm**, if you want editor autocompletion for the frontend or want to run frontend commands outside Docker
- **Python 3.12**, if you want to run backend commands outside Docker
- **[Gum](https://github.com/charmbracelet/gum)**, for the interactive menu in `scripts/gum-menu.sh`

## 2. Get access

Ask a maintainer for:

1. **An invitation to the `AUBG-Olympics` GitHub organization**, so you can push branches and open pull requests.
2. **The development `.env` file.** It holds local settings and test credentials, and you'll receive it privately. Never post it in a chat, an issue or a commit.
3. **Admin access for your Google account**, if you'll work on the admin panel. Your email must be added to the development Google OAuth app and to the admin list (see [Configuration](configuration.md#who-is-an-admin)).

<!-- TODO(maintainer): say where/how new members request these (e.g. Discord channel, a person's name). -->

## 3. Get the code

```bash
cd ~
git clone https://github.com/AUBG-Olympics/NewWebsite.git
cd NewWebsite
git switch staging
```

New work always starts from `staging`. See [Contributing](../CONTRIBUTING.md).

## 4. Add the `.env` file

Put the file you received at `backend/.env`:

```text
NewWebsite/
├── backend/
│   ├── .env            ← here
│   └── .env.sample     ← an example showing which settings exist
├── frontend/
└── docker-compose.yml
```

`.env` is listed in `.gitignore`, so Git won't pick it up. Check with `git status`: `.env` must **not** appear there.

## 5. Start everything

From the project folder:

```bash
docker compose up --build
```

The first start downloads images and installs packages, which takes several minutes. You'll see a lot of log output from all services. It's ready when the log output stops scrolling, and the backend and frontend report that they're running.

Leave this terminal open. To stop everything, press `Ctrl+C`, or run `docker compose down` from another terminal.

Next time, `docker compose up` is enough. You only need `--build` after dependencies change.

## 6. Open the site

| What | Address |
|---|---|
| Website | http://localhost:5173 |
| Admin panel | http://localhost:5173/admin |
| API documentation (try API calls in the browser) | http://localhost:4000/docs |
| API health check | http://localhost:4000/api/health |

If the website loads and the health check shows a success message, you're set up.

## 7. Sign in to the admin panel

1. Go to http://localhost:5173/admin and choose **Sign in with Google**.
2. Use the Google account a maintainer gave admin access to.
3. If Google signs you in but the admin panel says you don't have access, your email isn't on the admin list yet. Ask a maintainer.

Local development uses a separate Google OAuth app from production, so signing in locally never touches the real site's login setup.

## Next steps

- Read [Contributing](../CONTRIBUTING.md) before your first change.
- Have a look at [Project structure](project-structure.md) to find your way around.
- If something didn't work, check [Troubleshooting](troubleshooting.md).
