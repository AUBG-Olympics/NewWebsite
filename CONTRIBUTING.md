# Contributing

Thanks for helping build the AUBG Olympics website! This page explains how a change goes from your laptop to the live site. If you haven't set up the project yet, start with [Getting started](docs/getting-started.md).

## How changes flow

```text
your branch  ──PR──▶  staging  ──PR──▶  main
                         │                │
           deployed automatically    deployed to production
           to staging.aubgolympics   by a maintainer
```

1. You make your change on **your own branch**.
2. You open a **pull request into `staging`**. Someone reviews it, and then it's merged.
3. Every merge into `staging` is **deployed automatically** to https://staging.aubgolympics.com, where everyone can check it. Staging has its own database, so testing there is safe.
4. When `staging` is ready, a **maintainer** merges `staging` into `main` and deploys it to production.

You never push directly to `staging` or `main`.

## Step by step

### 1. Pick a task

Pick an issue from the [Issues](https://github.com/AUBG-Olympics/NewWebsite/issues) tab, or one a maintainer has given you, and assign it to yourself so nobody else starts the same thing. If something is unclear, ask in the issue before you start.

### 2. Create a branch from `staging`

```bash
git switch staging
git pull
git switch -c feature/sponsor-logos
```

Name branches `type/short-description`:

| Prefix | Use it for | Example |
|---|---|---|
| `feature/` | New functionality | `feature/team-page` |
| `fix/` | Bug fixes | `fix/waitlist-count` |
| `docs/` | Documentation only | `docs/setup-windows` |
| `chore/` | Clean-up, dependency updates, tooling | `chore/update-vite` |

### 3. Make your change

- Keep each branch focused on one thing. Small pull requests get reviewed faster.
- Run the project locally and check that your change works. See the [Development guide](docs/development.md).
- Changing a database model? Follow [Database and migrations](docs/database-and-migrations.md). It's easy to get wrong.
- Run the tests before pushing.

### 4. Commit

```bash
git status              # check which files changed
git add path/to/file    # or: git add -A to add everything shown
git commit -m "Add sponsor logos to the home page"
```

Write commit messages as a short command describing what the commit does: "Fix waitlist count for doubles", not "fixed stuff" or "changes".

Before committing, check `git status` for things that **must not** be committed:
- `.env` files or anything containing passwords, keys or tokens
- `node_modules/`, `venv/`, `.pnpm-store/`, `build-output/`, `dist/`
- local database files

Most of these are already in `.gitignore`. If one of them shows up in `git status`, ask before committing.

### 5. Keep your branch up to date

If `staging` changed while you were working, bring those changes into your branch:

```bash
git pull origin staging
```

If Git reports a **merge conflict**, open the files it lists. Look for the `<<<<<<<`, `=======` and `>>>>>>>` markers, keep the right code, delete the markers, then run `git add` on the files and `git commit`. Ask for help if you're not sure which version to keep.

### 6. Push and open a pull request

```bash
git push -u origin feature/sponsor-logos
```

GitHub prints a link to open a pull request. You can also use the **Pull requests** tab. Then:

- Set the **base** branch to **`staging`**, not `main`.
- Fill in the template: what changed, why, and how you tested it.
- Add screenshots for anything visual.
- Link the issue: write `Closes #12` in the description, and the issue closes automatically when the PR is merged.

### 7. Review

A maintainer or teammate reviews your pull request. Comments are normal and not a judgement of you. Push more commits to the same branch to address them, and the pull request updates automatically.

### 8. After merging

- The staging deploy runs by itself. Follow it in the **Actions** tab, then **check your change on https://staging.aubgolympics.com**.
- Delete your branch with the button on the merged pull request, and locally:
  ```bash
  git switch staging && git pull
  git branch -d feature/sponsor-logos
  ```

## Rules

- **No secrets in Git, ever.** If you accidentally commit a password or key, tell a maintainer immediately. Deleting the commit isn't enough, because the secret has to be changed. See [SECURITY.md](SECURITY.md).
- **Don't edit or delete existing migration files.** Add a new migration instead.
- **Use "Create a merge commit"** when merging pull requests. Don't use squash or rebase, because they make `staging` and `main` drift apart.
- **Don't add packages with `npm install`.** The frontend uses **pnpm** (see the [Development guide](docs/development.md#adding-or-updating-packages)).
- **Ask early.** If you're stuck for more than an hour, ask. Nobody expects you to know everything.

## For maintainers: releasing to production

1. Open a pull request from `staging` into `main` and merge it with **"Create a merge commit"**.
2. Deploy to production by following [Deployment](docs/deployment.md).
