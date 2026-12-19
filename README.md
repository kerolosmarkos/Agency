# AgencyFlow

AgencyFlow is a Laravel 13 agency management system with server-rendered Blade views, Tailwind CSS 4, Alpine.js and MariaDB/MySQL. It is designed for one agency per installation, with role-based access control, real database-backed dashboards, quotations, projects, tasks, invoices, payments, reports and a client portal.

Current implementation status: **all fourteen planned application phases (00–14) are complete**: foundation, authentication, RBAC, profile, live dashboard, client/service/package CRUD, quotations with project conversion and PDF export, projects/milestones, tasks with a Kanban board, invoices with payments and PDF export, team administration, notifications, activity logs, reports, the isolated client portal with quotation approval/rejection, private attachments, company settings, per-user notification preferences and concurrency-safe document numbering. Phase 16 relocated the live installation and MariaDB data to the encrypted `D:` volume, and Phase 17 hardened local database access and added daily backups; see [docs/development-progress.md](docs/development-progress.md#phase-16--encrypted-d-drive-relocation).

## Requirements

- PHP >= 8.3 with `pdo_mysql`, `mbstring`, `xml`, `ctype`, `fileinfo`, `dom`, `zip`
- Composer 2
- Node.js 20+ and npm
- MariaDB 10.3+ or MySQL 5.7+

## Local setup

```bash
composer install
cp .env.example .env
php artisan key:generate
```

Create two databases:

```sql
CREATE DATABASE IF NOT EXISTS agencyflow;
CREATE DATABASE IF NOT EXISTS agencyflow_test;
```

Create a dedicated database user and grant it access to both databases instead of using a passwordless `root` account, then configure `.env` with that user's credentials. For a seeded local administrator, set:

```dotenv
SEED_ADMIN_NAME="Local Administrator"
SEED_ADMIN_EMAIL="you@example.test"
SEED_ADMIN_PASSWORD="choose-a-strong-local-password"
```

Then run:

```bash
php artisan migrate:fresh --seed
npm install
npm run build
php artisan serve
```

Open <http://localhost:8000>.

> Never commit `.env`. The seed administrator is created only when `SEED_ADMIN_EMAIL` and `SEED_ADMIN_PASSWORD` are present. There are no hardcoded production credentials.

## Development commands

```bash
php artisan about
php artisan route:list
php artisan migrate:status
php artisan test
vendor/bin/pint --test
npm run build
composer audit
```

See [docs/testing.md](docs/testing.md), [docs/security.md](docs/security.md), [docs/deployment.md](docs/deployment.md) and [docs/development-progress.md](docs/development-progress.md).

## Architecture

- `app/Services` contains business rules and transactional operations.
- `app/Http/Requests` contains validation.
- `app/Policies` and Gate abilities in `AppServiceProvider` contain authorization.
- `app/Support` contains backed enums and permission catalogues.
- `resources/views` contains Blade components and module views.
- Portal queries and policies are scoped by the authenticated user's `client_id`; agency-only activity and internal quotation notes are never exposed to clients.
- Attachments are stored on a non-public disk and served only through policy-checked download routes.
- All money is stored as `DECIMAL` and calculated in integer minor units before persistence.
- Quotation, project and invoice numbers come from locked yearly counters in `document_sequences`; deleting a record never reuses its number.
- The saved company profile is applied at runtime by web middleware, and settings changes are limited by `settings.view` / `settings.update`.
- Notification delivery respects per-user, per-category in-app and email preferences; email also requires the global `AGENCYFLOW_NOTIFICATIONS_MAIL` switch.

## Local Windows note

On this machine the live project root is `D:\AgencyFlow`. The previous `E:\AgencyFlow` copy is retained temporarily as an encrypted backup; the D installation is the live copy. The OneDrive path `C:\Users\hhukk\OneDrive\المستندات\Default Project\agencyflow` is a directory junction pointing to `D:\AgencyFlow`, which avoids the OneDrive read-only/ACL behaviour that breaks Laravel cache writes.

MariaDB reads its data from `D:\AgencyFlow\_database\data` and temporary files from `D:\AgencyFlow\_database\tmp`; `datadir`, `tmpdir`, `innodb_data_home_dir` and `innodb_log_group_home_dir` are all set in `C:\xampp\mysql\bin\my.ini`. The `D:` volume is protected with BitLocker AES-256 using a password protector and a recovery-password protector. The password and recovery key are held by the machine owner only and are deliberately **not** stored in this repository.

After login, the scheduled task `AgencyFlow Local Services` starts MariaDB, Apache, the Laravel dev server, Vite and VS Code on `D:\AgencyFlow`. Local access: <http://127.0.0.1:8000/login> and <http://127.0.0.1/phpmyadmin/>. MariaDB and Apache listen on `127.0.0.1` only, the application connects with a dedicated `agencyflow` database user, and phpMyAdmin uses cookie authentication. The scheduled task `AgencyFlow Database Backup` writes a daily `mysqldump` to `D:\AgencyFlow_Backups` and keeps 14 days. The start and backup scripts are kept in `C:\Users\hhukk\AgencyFlow-Scripts`, outside the temporary folder. NPM uses `npm.cmd` because `npm.ps1` is blocked by PowerShell execution policy. Vite uses a WASM Rollup override because native `.node` binaries are blocked by Application Control. These are local environment workarounds, not application requirements.

## GitHub sync

The repository is private at <https://github.com/kerolosmarkos/agencyflow>. Only the repository owner can invite collaborators; invited users get read/pull access and cannot change the code without an explicit invitation with write permission.

- `.git/hooks/post-commit` pushes every local commit to `origin/main` automatically. If the machine is offline, the commit stays local and the next commit retries the push.
- `git-auto-pull.ps1` pulls the latest `main` with `git pull --ff-only`. It skips safely when there are uncommitted local changes.
- Scheduled task `AgencyFlow Git Auto Pull` runs the pull helper every 5 minutes and at logon.
- `.env`, `_database/` and BitLocker secrets are ignored by Git and are never pushed.
- Commits use the GitHub account identity (`kerolosmarkos`) with the privacy-preserving `@users.noreply.github.com` address.
