#!/bin/sh
set -eu

# PostgreSQL container initialization script — creates separated roles:
# 1. Admin role: POSTGRES_USER (superuser, initialization & backup/recovery only)
# 2. Migration role: lifeos_migrator (DDL/schema ownership only)
# 3. Runtime app role: lifeos_app (NOSUPERUSER, NOBYPASSRLS, DML only)

: "${LIFEOS_MIGRATOR_PASSWORD:?LIFEOS_MIGRATOR_PASSWORD must be set}"
: "${LIFEOS_APP_PASSWORD:?LIFEOS_APP_PASSWORD must be set}"

psql -v ON_ERROR_STOP=1 \
  --username "$POSTGRES_USER" \
  --dbname "$POSTGRES_DB" \
  -v migrator_pw="$LIFEOS_MIGRATOR_PASSWORD" \
  -v app_pw="$LIFEOS_APP_PASSWORD" <<'EOSQL'
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'lifeos_migrator') THEN
    CREATE ROLE lifeos_migrator LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'lifeos_app') THEN
    CREATE ROLE lifeos_app LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOREPLICATION NOBYPASSRLS;
  END IF;
END $$;

CREATE EXTENSION IF NOT EXISTS pgcrypto;

ALTER ROLE lifeos_migrator WITH PASSWORD :'migrator_pw';
ALTER ROLE lifeos_app WITH PASSWORD :'app_pw';

GRANT CONNECT ON DATABASE life_os_ai TO lifeos_migrator, lifeos_app;
ALTER SCHEMA public OWNER TO lifeos_migrator;
GRANT ALL ON SCHEMA public TO lifeos_migrator;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO lifeos_app;
EOSQL
