# LIFE OS AI — PostgreSQL Setup, Roles, RLS & Backup Guide

## Separated Database Roles (Least Privilege)
| Role | Privileges | Usage |
|---|---|---|
| `postgres` | Superuser | Initial container bootstrap, `pg_dump` backups, disaster recovery only |
| `lifeos_migrator` | `NOSUPERUSER`, schema `public` owner | Runs `npm run migrate` (`001_initial_schema.sql`, `002_roles_and_rls_hardening.sql`) |
| `lifeos_app` | `NOSUPERUSER`, `NOCREATEDB`, `NOCREATEROLE`, `NOBYPASSRLS` | Runtime Node.js backend `DATABASE_URL` (cannot bypass RLS or read/delete `audit_logs`) |

## Row-Level Security (RLS) Policy Matrix
Migration `002_roles_and_rls_hardening.sql` enables **AND `FORCE ROW LEVEL SECURITY`** on all 18 user-owned data tables:
`goals`, `goal_milestones`, `habits`, `habit_records`, `tasks`, `projects`, `project_milestones`, `calendar_events`, `journal_entries`, `financial_transactions`, `budgets`, `learning_records`, `fitness_records`, `ai_conversations`, `ai_messages`, `user_settings`, `notifications`, `workspace_snapshots`.

Policy expression on every table (`FOR ALL`):
```sql
USING (user_id::text = NULLIF(current_setting('app.current_user_id', true), ''))
WITH CHECK (user_id::text = NULLIF(current_setting('app.current_user_id', true), ''))
```
Unscoped queries (missing `app.current_user_id`) return **0 rows** and fail writes cleanly.

## Backup & Restore
```bash
# Backup (writes chmod 600 custom-format dump to ./backups/)
./scripts/backup_db.sh

# Restore into target database
./scripts/restore_db.sh backups/life_os_ai_YYYYMMDDTHHMMSSZ.dump
```
Schedule daily automated backups via cron or managed cloud snapshots, and encrypt off-site backup storage.
