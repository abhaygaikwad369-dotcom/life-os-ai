-- LIFE OS AI — Migration 002: Complete Row-Level Security & Least-Privilege Role Hardening
-- Requires roles `lifeos_migrator` (schema owner) and `lifeos_app` (NOSUPERUSER NOBYPASSRLS runtime role)
-- Created via backend/docker/init_roles.sh or DBA provisioning script.

-- Ensure least-privilege runtime permissions on schema & tables
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'lifeos_app') THEN
    EXECUTE 'REVOKE ALL ON SCHEMA public FROM PUBLIC';
    EXECUTE 'GRANT USAGE ON SCHEMA public TO lifeos_app';
    EXECUTE 'GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO lifeos_app';
    EXECUTE 'GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO lifeos_app';
    EXECUTE 'ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO lifeos_app';
  END IF;
END $$;

-- Enforce RLS + FORCE RLS on ALL user-data tables so even table owners / buggy queries cannot cross tenants
-- Note: `users`, `sessions`, `password_reset_tokens`, and `profiles` are accessed during pre-auth login/register
-- by the auth service with parameterized email/user_id checks; all personal domain tables enforce strict FORCE RLS.
DO $$
DECLARE
  tbl TEXT;
  rls_tables TEXT[] := ARRAY[
    'goals',
    'goal_milestones',
    'habits',
    'habit_records',
    'tasks',
    'projects',
    'project_milestones',
    'calendar_events',
    'journal_entries',
    'financial_transactions',
    'budgets',
    'learning_records',
    'fitness_records',
    'ai_conversations',
    'ai_messages',
    'user_settings',
    'notifications',
    'workspace_snapshots'
  ];
BEGIN
  FOREACH tbl IN ARRAY rls_tables
  LOOP
    IF to_regclass('public.' || tbl) IS NOT NULL THEN
      EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', tbl);
      EXECUTE format('ALTER TABLE public.%I FORCE ROW LEVEL SECURITY', tbl);
      EXECUTE format('DROP POLICY IF EXISTS user_isolation_%I ON public.%I', tbl, tbl);
      EXECUTE format(
        'CREATE POLICY user_isolation_%I ON public.%I '
        'FOR ALL '
        'USING (user_id::text = NULLIF(current_setting(''app.current_user_id'', true), '''')) '
        'WITH CHECK (user_id::text = NULLIF(current_setting(''app.current_user_id'', true), ''''))',
        tbl, tbl
      );
    END IF;
  END LOOP;
END $$;

-- Additional safeguard indexes for user isolation & audit performance
CREATE INDEX IF NOT EXISTS idx_tasks_user_due ON tasks(user_id, due_date);
CREATE INDEX IF NOT EXISTS idx_projects_user ON projects(user_id);
CREATE INDEX IF NOT EXISTS idx_journal_user_updated ON journal_entries(user_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_learning_user ON learning_records(user_id);
CREATE INDEX IF NOT EXISTS idx_fitness_user_date ON fitness_records(user_id, record_date DESC);
CREATE INDEX IF NOT EXISTS idx_ai_conv_user ON ai_conversations(user_id, updated_at DESC);
CREATE INDEX IF NOT EXISTS idx_ai_msg_user_conv ON ai_messages(user_id, conversation_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_user_created ON audit_logs(user_id, created_at DESC);

-- Prevent lifeos_app from reading or deleting other users' audit records or mutating schema
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'lifeos_app') THEN
    EXECUTE 'REVOKE UPDATE, DELETE, TRUNCATE ON TABLE public.audit_logs FROM lifeos_app';
    EXECUTE 'REVOKE SELECT ON TABLE public.audit_logs FROM lifeos_app';
    EXECUTE 'GRANT INSERT ON TABLE public.audit_logs TO lifeos_app';
    EXECUTE 'REVOKE CREATE ON SCHEMA public FROM lifeos_app';
  END IF;
END $$;
