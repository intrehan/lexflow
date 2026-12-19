-- ============================================================================
-- LexFlow — Mulani Law Associates
-- Complete PostgreSQL Schema, Indexes, Triggers, RLS Policies & Storage Setup
-- Run this script in your Supabase SQL Editor.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================================================
-- 1. TABLES
-- ============================================================================

-- 1.1 Profiles (extends auth.users)
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    full_name TEXT NOT NULL CHECK (char_length(trim(full_name)) >= 2),
    email TEXT NOT NULL UNIQUE,
    phone TEXT DEFAULT '',
    role TEXT NOT NULL DEFAULT 'employee' CHECK (role IN ('admin', 'employee')),
    department TEXT DEFAULT 'General Practice',
    designation TEXT DEFAULT 'Associate',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    avatar_color TEXT DEFAULT '#3DE0FF',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 1.2 Clients
CREATE TABLE IF NOT EXISTS public.clients (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    client_name TEXT NOT NULL CHECK (char_length(trim(client_name)) >= 2),
    contact_person TEXT DEFAULT '',
    mobile_number TEXT NOT NULL DEFAULT '',
    email TEXT DEFAULT '',
    address TEXT DEFAULT '',
    notes TEXT DEFAULT '',
    created_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 1.3 Matters / Cases
CREATE TABLE IF NOT EXISTS public.matters (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    case_title TEXT NOT NULL CHECK (char_length(trim(case_title)) >= 2),
    case_number TEXT NOT NULL UNIQUE CHECK (char_length(trim(case_number)) >= 2),
    client_id UUID NOT NULL REFERENCES public.clients(id) ON DELETE RESTRICT,
    court_forum TEXT NOT NULL DEFAULT '',
    advocate_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    case_status TEXT NOT NULL DEFAULT 'Active'
        CHECK (case_status IN ('Active', 'Pending', 'On Hold', 'Closed', 'Disposed')),
    opening_date DATE NOT NULL DEFAULT CURRENT_DATE,
    next_hearing_date TIMESTAMPTZ,
    case_description TEXT DEFAULT '',
    created_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 1.4 Tasks / Work Items
CREATE TABLE IF NOT EXISTS public.tasks (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reference_number TEXT NOT NULL UNIQUE,
    work_title TEXT NOT NULL CHECK (char_length(trim(work_title)) >= 2),
    client_id UUID NOT NULL REFERENCES public.clients(id) ON DELETE RESTRICT,
    matter_id UUID REFERENCES public.matters(id) ON DELETE SET NULL,
    work_description TEXT NOT NULL DEFAULT '',
    assigned_to UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
    created_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    priority TEXT NOT NULL DEFAULT 'Medium'
        CHECK (priority IN ('Low', 'Medium', 'High', 'Urgent')),
    status TEXT NOT NULL DEFAULT 'Pending'
        CHECK (status IN ('Pending', 'In Progress', 'Review', 'Completed')),
    work_category TEXT NOT NULL DEFAULT 'Litigation',
    deadline TIMESTAMPTZ NOT NULL,
    creation_date DATE NOT NULL DEFAULT CURRENT_DATE,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 1.5 Task History (Mandatory Audit Trail for Every Status Change)
CREATE TABLE IF NOT EXISTS public.task_history (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    task_id UUID NOT NULL REFERENCES public.tasks(id) ON DELETE CASCADE,
    changed_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    employee_name TEXT NOT NULL,
    previous_status TEXT,
    new_status TEXT NOT NULL CHECK (new_status IN ('Pending', 'In Progress', 'Review', 'Completed')),
    progress_note TEXT NOT NULL CHECK (char_length(trim(progress_note)) >= 1),
    change_reason TEXT NOT NULL CHECK (char_length(trim(change_reason)) >= 1),
    changed_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 1.6 Notes (Progress / Case / Client Notes)
CREATE TABLE IF NOT EXISTS public.notes (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    entity_type TEXT NOT NULL CHECK (entity_type IN ('task', 'matter', 'client')),
    entity_id UUID NOT NULL,
    author_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    author_name TEXT NOT NULL DEFAULT '',
    title TEXT DEFAULT '',
    content TEXT NOT NULL CHECK (char_length(trim(content)) >= 1),
    is_internal BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 1.7 Comments (Team & Admin Communication on Tasks & Matters)
CREATE TABLE IF NOT EXISTS public.comments (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    task_id UUID REFERENCES public.tasks(id) ON DELETE CASCADE,
    matter_id UUID REFERENCES public.matters(id) ON DELETE CASCADE,
    author_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    author_name TEXT NOT NULL,
    body TEXT NOT NULL CHECK (char_length(trim(body)) >= 1),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT comments_target_check CHECK (task_id IS NOT NULL OR matter_id IS NOT NULL)
);

-- 1.8 Documents
CREATE TABLE IF NOT EXISTS public.documents (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    file_name TEXT NOT NULL,
    file_path TEXT NOT NULL UNIQUE,
    file_type TEXT NOT NULL DEFAULT 'other',
    mime_type TEXT NOT NULL DEFAULT 'application/octet-stream',
    file_size BIGINT NOT NULL DEFAULT 0,
    client_id UUID REFERENCES public.clients(id) ON DELETE SET NULL,
    matter_id UUID REFERENCES public.matters(id) ON DELETE SET NULL,
    task_id UUID REFERENCES public.tasks(id) ON DELETE SET NULL,
    uploaded_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    uploader_name TEXT NOT NULL,
    uploaded_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 1.9 Notifications
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    sender_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    type TEXT NOT NULL DEFAULT 'announcement'
        CHECK (type IN ('assignment', 'deadline', 'status_change', 'comment', 'announcement', 'reminder')),
    title TEXT NOT NULL,
    message TEXT NOT NULL,
    link_route TEXT DEFAULT '#/dashboard',
    is_read BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 1.10 Reminders
CREATE TABLE IF NOT EXISTS public.reminders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    title TEXT NOT NULL CHECK (char_length(trim(title)) >= 1),
    description TEXT DEFAULT '',
    reminder_date TIMESTAMPTZ NOT NULL,
    reminder_type TEXT NOT NULL DEFAULT 'personal'
        CHECK (reminder_type IN ('deadline', 'hearing', 'personal', 'important')),
    task_id UUID REFERENCES public.tasks(id) ON DELETE SET NULL,
    matter_id UUID REFERENCES public.matters(id) ON DELETE SET NULL,
    is_completed BOOLEAN NOT NULL DEFAULT FALSE,
    notified BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 1.11 Activity Logs
CREATE TABLE IF NOT EXISTS public.activity_logs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    user_name TEXT NOT NULL,
    action_type TEXT NOT NULL
        CHECK (action_type IN (
            'work_created', 'work_assigned', 'status_updated',
            'employee_changed', 'document_uploaded', 'note_added',
            'comment_added', 'client_changed', 'matter_changed',
            'deletion', 'announcement', 'reminder_created'
        )),
    entity_type TEXT NOT NULL,
    entity_id UUID,
    description TEXT NOT NULL,
    metadata JSONB DEFAULT '{}'::JSONB,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 2. INDEXES
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_profiles_role_active ON public.profiles(role, is_active);
CREATE INDEX IF NOT EXISTS idx_clients_name ON public.clients(client_name);
CREATE INDEX IF NOT EXISTS idx_matters_client ON public.matters(client_id);
CREATE INDEX IF NOT EXISTS idx_matters_advocate ON public.matters(advocate_id);
CREATE INDEX IF NOT EXISTS idx_matters_status ON public.matters(case_status);
CREATE INDEX IF NOT EXISTS idx_matters_hearing ON public.matters(next_hearing_date);

CREATE INDEX IF NOT EXISTS idx_tasks_assigned_to ON public.tasks(assigned_to);
CREATE INDEX IF NOT EXISTS idx_tasks_client ON public.tasks(client_id);
CREATE INDEX IF NOT EXISTS idx_tasks_matter ON public.tasks(matter_id);
CREATE INDEX IF NOT EXISTS idx_tasks_status ON public.tasks(status);
CREATE INDEX IF NOT EXISTS idx_tasks_priority ON public.tasks(priority);
CREATE INDEX IF NOT EXISTS idx_tasks_deadline ON public.tasks(deadline);

CREATE INDEX IF NOT EXISTS idx_task_history_task ON public.task_history(task_id, changed_at DESC);
CREATE INDEX IF NOT EXISTS idx_notes_entity ON public.notes(entity_type, entity_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_comments_task ON public.comments(task_id, created_at ASC);
CREATE INDEX IF NOT EXISTS idx_comments_matter ON public.comments(matter_id, created_at ASC);
CREATE INDEX IF NOT EXISTS idx_documents_refs ON public.documents(client_id, matter_id, task_id);
CREATE INDEX IF NOT EXISTS idx_notifications_user_unread ON public.notifications(user_id, is_read, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_reminders_user_date ON public.reminders(user_id, reminder_date);
CREATE INDEX IF NOT EXISTS idx_activity_logs_created ON public.activity_logs(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_activity_logs_user ON public.activity_logs(user_id, created_at DESC);

-- ============================================================================
-- 3. UPDATED_AT & AUTH BOOTSTRAP TRIGGERS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_profiles_updated_at ON public.profiles;
CREATE TRIGGER trg_profiles_updated_at BEFORE UPDATE ON public.profiles
    FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_clients_updated_at ON public.clients;
CREATE TRIGGER trg_clients_updated_at BEFORE UPDATE ON public.clients
    FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_matters_updated_at ON public.matters;
CREATE TRIGGER trg_matters_updated_at BEFORE UPDATE ON public.matters
    FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_tasks_updated_at ON public.tasks;
CREATE TRIGGER trg_tasks_updated_at BEFORE UPDATE ON public.tasks
    FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

DROP TRIGGER IF EXISTS trg_notes_updated_at ON public.notes;
CREATE TRIGGER trg_notes_updated_at BEFORE UPDATE ON public.notes
    FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- Prevent non-admin employees from modifying admin-controlled task fields
CREATE OR REPLACE FUNCTION public.enforce_task_update_scope()
RETURNS TRIGGER AS $$
BEGIN
    IF NOT public.is_admin() THEN
        NEW.reference_number := OLD.reference_number;
        NEW.work_title := OLD.work_title;
        NEW.client_id := OLD.client_id;
        NEW.matter_id := OLD.matter_id;
        NEW.work_description := OLD.work_description;
        NEW.assigned_to := OLD.assigned_to;
        NEW.created_by := OLD.created_by;
        NEW.priority := OLD.priority;
        NEW.work_category := OLD.work_category;
        NEW.deadline := OLD.deadline;
        NEW.creation_date := OLD.creation_date;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_tasks_employee_scope ON public.tasks;
CREATE TRIGGER trg_tasks_employee_scope
    BEFORE UPDATE ON public.tasks
    FOR EACH ROW EXECUTE FUNCTION public.enforce_task_update_scope();

-- Automatically create a profile row when a new auth user signs up.
-- Security rule: Only the VERY FIRST user in an empty workspace becomes 'admin'
-- automatically; all subsequent signups default to 'employee'.
-- Admin role assignments afterward are performed by an Admin or Edge Function.
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    admin_exists BOOLEAN;
    assigned_role TEXT;
BEGIN
    SELECT EXISTS(SELECT 1 FROM public.profiles WHERE role = 'admin') INTO admin_exists;
    IF NOT admin_exists THEN
        assigned_role := 'admin';
    ELSE
        assigned_role := 'employee';
    END IF;

    INSERT INTO public.profiles (
        id,
        full_name,
        email,
        phone,
        role,
        department,
        designation,
        is_active
    )
    VALUES (
        NEW.id,
        COALESCE(NULLIF(trim(NEW.raw_user_meta_data->>'full_name'), ''), split_part(NEW.email, '@', 1)),
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'phone', ''),
        assigned_role,
        COALESCE(NULLIF(trim(NEW.raw_user_meta_data->>'department'), ''), 'General Practice'),
        COALESCE(NULLIF(trim(NEW.raw_user_meta_data->>'designation'), ''), CASE WHEN assigned_role = 'admin' THEN 'Managing Partner' ELSE 'Associate' END),
        TRUE
    )
    ON CONFLICT (id) DO NOTHING;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- ============================================================================
-- 4. SECURITY HELPER FUNCTIONS FOR RLS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.is_active_user()
RETURNS BOOLEAN
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = auth.uid() AND is_active = TRUE
    );
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT EXISTS (
        SELECT 1 FROM public.profiles
        WHERE id = auth.uid() AND role = 'admin' AND is_active = TRUE
    );
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION public.can_access_task(p_task_id UUID)
RETURNS BOOLEAN
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT public.is_admin() OR EXISTS (
        SELECT 1 FROM public.tasks t
        WHERE t.id = p_task_id
          AND public.is_active_user()
          AND (t.assigned_to = auth.uid() OR t.created_by = auth.uid())
    );
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION public.can_access_matter(p_matter_id UUID)
RETURNS BOOLEAN
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT public.is_admin() OR EXISTS (
        SELECT 1 FROM public.matters m
        WHERE m.id = p_matter_id
          AND public.is_active_user()
          AND (
              m.advocate_id = auth.uid()
              OR EXISTS (
                  SELECT 1 FROM public.tasks t
                  WHERE t.matter_id = m.id AND t.assigned_to = auth.uid()
              )
          )
    );
$$ LANGUAGE sql STABLE;

CREATE OR REPLACE FUNCTION public.can_access_client(p_client_id UUID)
RETURNS BOOLEAN
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT public.is_admin() OR EXISTS (
        SELECT 1 FROM public.clients c
        WHERE c.id = p_client_id
          AND public.is_active_user()
          AND (
              EXISTS (
                  SELECT 1 FROM public.tasks t
                  WHERE t.client_id = c.id AND t.assigned_to = auth.uid()
              )
              OR EXISTS (
                  SELECT 1 FROM public.matters m
                  WHERE m.client_id = c.id AND m.advocate_id = auth.uid()
              )
          )
    );
$$ LANGUAGE sql STABLE;

-- ============================================================================
-- 5. ENABLE ROW LEVEL SECURITY & POLICIES
-- ============================================================================

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.clients ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.matters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.task_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reminders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.activity_logs ENABLE ROW LEVEL SECURITY;

-- PROFILES
DROP POLICY IF EXISTS "profiles_select" ON public.profiles;
CREATE POLICY "profiles_select" ON public.profiles
    FOR SELECT USING (
        id = auth.uid() OR public.is_active_user()
    );

DROP POLICY IF EXISTS "profiles_update_own" ON public.profiles;
CREATE POLICY "profiles_update_own" ON public.profiles
    FOR UPDATE USING (id = auth.uid() AND public.is_active_user())
    WITH CHECK (
        id = auth.uid()
        AND role = (SELECT p.role FROM public.profiles p WHERE p.id = auth.uid())
        AND is_active = (SELECT p.is_active FROM public.profiles p WHERE p.id = auth.uid())
    );

DROP POLICY IF EXISTS "profiles_admin_all" ON public.profiles;
CREATE POLICY "profiles_admin_all" ON public.profiles
    FOR ALL USING (public.is_admin())
    WITH CHECK (public.is_admin());

-- CLIENTS
DROP POLICY IF EXISTS "clients_select" ON public.clients;
CREATE POLICY "clients_select" ON public.clients
    FOR SELECT USING (public.can_access_client(id));

DROP POLICY IF EXISTS "clients_admin_insert" ON public.clients;
CREATE POLICY "clients_admin_insert" ON public.clients
    FOR INSERT WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "clients_admin_update" ON public.clients;
CREATE POLICY "clients_admin_update" ON public.clients
    FOR UPDATE USING (public.is_admin()) WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "clients_admin_delete" ON public.clients;
CREATE POLICY "clients_admin_delete" ON public.clients
    FOR DELETE USING (public.is_admin());

-- MATTERS
DROP POLICY IF EXISTS "matters_select" ON public.matters;
CREATE POLICY "matters_select" ON public.matters
    FOR SELECT USING (public.can_access_matter(id));

DROP POLICY IF EXISTS "matters_admin_insert" ON public.matters;
CREATE POLICY "matters_admin_insert" ON public.matters
    FOR INSERT WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "matters_admin_update" ON public.matters;
CREATE POLICY "matters_admin_update" ON public.matters
    FOR UPDATE USING (public.is_admin()) WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "matters_admin_delete" ON public.matters;
CREATE POLICY "matters_admin_delete" ON public.matters
    FOR DELETE USING (public.is_admin());

-- TASKS
DROP POLICY IF EXISTS "tasks_select" ON public.tasks;
CREATE POLICY "tasks_select" ON public.tasks
    FOR SELECT USING (public.can_access_task(id));

DROP POLICY IF EXISTS "tasks_admin_insert" ON public.tasks;
CREATE POLICY "tasks_admin_insert" ON public.tasks
    FOR INSERT WITH CHECK (public.is_admin());

DROP POLICY IF EXISTS "tasks_update" ON public.tasks;
CREATE POLICY "tasks_update" ON public.tasks
    FOR UPDATE USING (
        public.is_admin() OR (public.is_active_user() AND assigned_to = auth.uid())
    )
    WITH CHECK (
        public.is_admin() OR (public.is_active_user() AND assigned_to = auth.uid())
    );

DROP POLICY IF EXISTS "tasks_admin_delete" ON public.tasks;
CREATE POLICY "tasks_admin_delete" ON public.tasks
    FOR DELETE USING (public.is_admin());

-- TASK HISTORY
DROP POLICY IF EXISTS "task_history_select" ON public.task_history;
CREATE POLICY "task_history_select" ON public.task_history
    FOR SELECT USING (public.can_access_task(task_id));

DROP POLICY IF EXISTS "task_history_insert" ON public.task_history;
CREATE POLICY "task_history_insert" ON public.task_history
    FOR INSERT WITH CHECK (
        public.can_access_task(task_id) AND (changed_by = auth.uid() OR public.is_admin())
    );

-- NOTES
DROP POLICY IF EXISTS "notes_select" ON public.notes;
CREATE POLICY "notes_select" ON public.notes
    FOR SELECT USING (
        public.is_admin()
        OR (entity_type = 'task' AND public.can_access_task(entity_id))
        OR (entity_type = 'matter' AND public.can_access_matter(entity_id))
        OR (entity_type = 'client' AND public.can_access_client(entity_id))
    );

DROP POLICY IF EXISTS "notes_insert" ON public.notes;
CREATE POLICY "notes_insert" ON public.notes
    FOR INSERT WITH CHECK (
        public.is_active_user()
        AND author_id = auth.uid()
        AND (
            public.is_admin()
            OR (entity_type = 'task' AND public.can_access_task(entity_id))
            OR (entity_type = 'matter' AND public.can_access_matter(entity_id))
        )
    );

DROP POLICY IF EXISTS "notes_delete" ON public.notes;
CREATE POLICY "notes_delete" ON public.notes
    FOR DELETE USING (public.is_admin() OR author_id = auth.uid());

-- COMMENTS
DROP POLICY IF EXISTS "comments_select" ON public.comments;
CREATE POLICY "comments_select" ON public.comments
    FOR SELECT USING (
        public.is_admin()
        OR (task_id IS NOT NULL AND public.can_access_task(task_id))
        OR (matter_id IS NOT NULL AND public.can_access_matter(matter_id))
    );

DROP POLICY IF EXISTS "comments_insert" ON public.comments;
CREATE POLICY "comments_insert" ON public.comments
    FOR INSERT WITH CHECK (
        public.is_active_user()
        AND author_id = auth.uid()
        AND (
            public.is_admin()
            OR (task_id IS NOT NULL AND public.can_access_task(task_id))
            OR (matter_id IS NOT NULL AND public.can_access_matter(matter_id))
        )
    );

DROP POLICY IF EXISTS "comments_delete" ON public.comments;
CREATE POLICY "comments_delete" ON public.comments
    FOR DELETE USING (public.is_admin() OR author_id = auth.uid());

-- DOCUMENTS
DROP POLICY IF EXISTS "documents_select" ON public.documents;
CREATE POLICY "documents_select" ON public.documents
    FOR SELECT USING (
        public.is_admin()
        OR uploaded_by = auth.uid()
        OR (task_id IS NOT NULL AND public.can_access_task(task_id))
        OR (matter_id IS NOT NULL AND public.can_access_matter(matter_id))
        OR (client_id IS NOT NULL AND public.can_access_client(client_id))
    );

DROP POLICY IF EXISTS "documents_insert" ON public.documents;
CREATE POLICY "documents_insert" ON public.documents
    FOR INSERT WITH CHECK (
        public.is_active_user()
        AND uploaded_by = auth.uid()
        AND (
            public.is_admin()
            OR (task_id IS NOT NULL AND public.can_access_task(task_id))
            OR (matter_id IS NOT NULL AND public.can_access_matter(matter_id))
        )
    );

DROP POLICY IF EXISTS "documents_delete" ON public.documents;
CREATE POLICY "documents_delete" ON public.documents
    FOR DELETE USING (public.is_admin() OR uploaded_by = auth.uid());

-- NOTIFICATIONS
DROP POLICY IF EXISTS "notifications_select" ON public.notifications;
CREATE POLICY "notifications_select" ON public.notifications
    FOR SELECT USING (user_id = auth.uid() OR public.is_admin());

DROP POLICY IF EXISTS "notifications_insert" ON public.notifications;
CREATE POLICY "notifications_insert" ON public.notifications
    FOR INSERT WITH CHECK (
        public.is_active_user()
        AND (
            public.is_admin()
            OR sender_id = auth.uid()
        )
    );

DROP POLICY IF EXISTS "notifications_update" ON public.notifications;
CREATE POLICY "notifications_update" ON public.notifications
    FOR UPDATE USING (user_id = auth.uid() OR public.is_admin())
    WITH CHECK (user_id = auth.uid() OR public.is_admin());

DROP POLICY IF EXISTS "notifications_delete" ON public.notifications;
CREATE POLICY "notifications_delete" ON public.notifications
    FOR DELETE USING (user_id = auth.uid() OR public.is_admin());

-- REMINDERS
DROP POLICY IF EXISTS "reminders_select" ON public.reminders;
CREATE POLICY "reminders_select" ON public.reminders
    FOR SELECT USING (user_id = auth.uid() OR public.is_admin());

DROP POLICY IF EXISTS "reminders_insert" ON public.reminders;
CREATE POLICY "reminders_insert" ON public.reminders
    FOR INSERT WITH CHECK (
        public.is_active_user() AND (user_id = auth.uid() OR public.is_admin())
    );

DROP POLICY IF EXISTS "reminders_update" ON public.reminders;
CREATE POLICY "reminders_update" ON public.reminders
    FOR UPDATE USING (user_id = auth.uid() OR public.is_admin())
    WITH CHECK (user_id = auth.uid() OR public.is_admin());

DROP POLICY IF EXISTS "reminders_delete" ON public.reminders;
CREATE POLICY "reminders_delete" ON public.reminders
    FOR DELETE USING (user_id = auth.uid() OR public.is_admin());

-- ACTIVITY LOGS
DROP POLICY IF EXISTS "activity_logs_select" ON public.activity_logs;
CREATE POLICY "activity_logs_select" ON public.activity_logs
    FOR SELECT USING (public.is_admin() OR user_id = auth.uid());

DROP POLICY IF EXISTS "activity_logs_insert" ON public.activity_logs;
CREATE POLICY "activity_logs_insert" ON public.activity_logs
    FOR INSERT WITH CHECK (public.is_active_user() AND (user_id = auth.uid() OR public.is_admin()));

-- ============================================================================
-- 6. SUPABASE STORAGE BUCKET & POLICIES
-- ============================================================================

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
    'lexflow-documents',
    'lexflow-documents',
    FALSE,
    26214400, -- 25 MB limit
    ARRAY[
        'application/pdf',
        'application/msword',
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
        'application/vnd.ms-excel',
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        'image/png',
        'image/jpeg',
        'image/webp',
        'text/plain'
    ]
)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "lexflow_docs_select" ON storage.objects;
CREATE POLICY "lexflow_docs_select" ON storage.objects
    FOR SELECT USING (
        bucket_id = 'lexflow-documents'
        AND public.is_active_user()
        AND (
            public.is_admin()
            OR EXISTS (
                SELECT 1 FROM public.documents d
                WHERE d.file_path = name
                  AND (
                      d.uploaded_by = auth.uid()
                      OR (d.task_id IS NOT NULL AND public.can_access_task(d.task_id))
                      OR (d.matter_id IS NOT NULL AND public.can_access_matter(d.matter_id))
                      OR (d.client_id IS NOT NULL AND public.can_access_client(d.client_id))
                  )
            )
        )
    );

DROP POLICY IF EXISTS "lexflow_docs_insert" ON storage.objects;
CREATE POLICY "lexflow_docs_insert" ON storage.objects
    FOR INSERT WITH CHECK (
        bucket_id = 'lexflow-documents'
        AND public.is_active_user()
    );

DROP POLICY IF EXISTS "lexflow_docs_delete" ON storage.objects;
CREATE POLICY "lexflow_docs_delete" ON storage.objects
    FOR DELETE USING (
        bucket_id = 'lexflow-documents'
        AND (
            public.is_admin()
            OR EXISTS (
                SELECT 1 FROM public.documents d
                WHERE d.file_path = name AND d.uploaded_by = auth.uid()
            )
        )
    );

-- ============================================================================
-- 7. ENABLE REALTIME
-- ============================================================================

DO $$
DECLARE
    tbl TEXT;
BEGIN
    FOREACH tbl IN ARRAY ARRAY['tasks', 'task_history', 'comments', 'notifications', 'reminders', 'activity_logs']
    LOOP
        IF NOT EXISTS (
            SELECT 1 FROM pg_publication_tables
            WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = tbl
        ) THEN
            EXECUTE format('ALTER PUBLICATION supabase_realtime ADD TABLE public.%I', tbl);
        END IF;
    END LOOP;
END $$;
