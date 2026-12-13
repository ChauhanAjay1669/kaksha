# Kaksha — Supabase Cloud & Cloudinary Architecture (Phase 4)

Cloud synchronization and media uploads are **100% optional** and disabled by default. All core features work completely offline without a Supabase account.

---

## 1. Supabase PostgreSQL Schema

All user-owned tables carry `user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE` and server-managed `updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()`.

```sql
-- 0001_initial_schema.sql
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Helper trigger to keep updated_at accurate on server updates
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Admin role lookup table (NEVER trust a client-side PIN for server authorization)
CREATE TABLE public.admin_users (
  user_id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.admin_users WHERE user_id = auth.uid()
  );
$$ LANGUAGE sql SECURITY DEFINER STABLE;

-- 1. User Profiles
CREATE TABLE public.user_profiles (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL UNIQUE REFERENCES auth.users(id) ON DELETE CASCADE,
  display_name TEXT NOT NULL,
  usage_type TEXT NOT NULL,
  institution_name TEXT,
  course_or_class TEXT,
  semester TEXT,
  academic_year TEXT,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Subjects
CREATE TABLE public.subjects (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  code TEXT NOT NULL DEFAULT '',
  color_hex TEXT NOT NULL DEFAULT '#00796B',
  teacher_name TEXT,
  category TEXT NOT NULL DEFAULT 'academic',
  target_attendance_percent DOUBLE PRECISION NOT NULL DEFAULT 75.0 CHECK (target_attendance_percent BETWEEN 0 AND 100),
  initial_attended INTEGER NOT NULL DEFAULT 0 CHECK (initial_attended >= 0),
  initial_total INTEGER NOT NULL DEFAULT 0 CHECK (initial_total >= initial_attended),
  credits DOUBLE PRECISION NOT NULL DEFAULT 0.0 CHECK (credits >= 0),
  weekly_target_minutes INTEGER NOT NULL DEFAULT 0 CHECK (weekly_target_minutes >= 0),
  is_archived BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. Timetable Slots
CREATE TABLE public.timetable_slots (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  subject_id UUID NOT NULL REFERENCES public.subjects(id) ON DELETE CASCADE,
  day_of_week INTEGER NOT NULL CHECK (day_of_week BETWEEN 1 AND 7),
  start_time_minutes INTEGER NOT NULL CHECK (start_time_minutes BETWEEN 0 AND 1439),
  end_time_minutes INTEGER NOT NULL CHECK (end_time_minutes > start_time_minutes),
  room TEXT,
  slot_type TEXT NOT NULL DEFAULT 'lecture',
  week_parity TEXT NOT NULL DEFAULT 'all',
  batch_tag TEXT,
  reminder_minutes_before INTEGER NOT NULL DEFAULT 10,
  auto_silent BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. Attendance Logs
CREATE TABLE public.attendance_logs (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  subject_id UUID NOT NULL REFERENCES public.subjects(id) ON DELETE CASCADE,
  slot_id UUID REFERENCES public.timetable_slots(id) ON DELETE SET NULL,
  date TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('present', 'absent', 'cancelled')),
  note TEXT,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE UNIQUE INDEX idx_pg_attendance_slot_unique
  ON public.attendance_logs(user_id, subject_id, slot_id, date) WHERE slot_id IS NOT NULL;
CREATE UNIQUE INDEX idx_pg_attendance_manual_unique
  ON public.attendance_logs(user_id, subject_id, date) WHERE slot_id IS NULL;

-- 5. Tasks & 6. Subtasks
CREATE TABLE public.tasks (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  subject_id UUID REFERENCES public.subjects(id) ON DELETE SET NULL,
  title TEXT NOT NULL,
  notes TEXT,
  due_date_time TIMESTAMPTZ,
  priority TEXT NOT NULL DEFAULT 'medium' CHECK (priority IN ('low', 'medium', 'high')),
  is_completed BOOLEAN NOT NULL DEFAULT FALSE,
  repeat_rule TEXT NOT NULL DEFAULT 'none',
  repeat_configuration TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE public.subtasks (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  task_id UUID NOT NULL REFERENCES public.tasks(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  is_done BOOLEAN NOT NULL DEFAULT FALSE,
  sort_order INTEGER NOT NULL DEFAULT 0,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 7. Exams, 8. Syllabus Topics, 9. Mock Test Logs
CREATE TABLE public.exams (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  subject_id UUID REFERENCES public.subjects(id) ON DELETE SET NULL,
  title TEXT NOT NULL,
  exam_date_time TIMESTAMPTZ NOT NULL,
  venue TEXT,
  max_marks DOUBLE PRECISION NOT NULL DEFAULT 100.0 CHECK (max_marks > 0),
  obtained_marks DOUBLE PRECISION,
  weightage_percent DOUBLE PRECISION NOT NULL DEFAULT 100.0 CHECK (weightage_percent BETWEEN 0 AND 100),
  reminders_enabled BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE public.syllabus_topics (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  exam_id UUID NOT NULL REFERENCES public.exams(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  is_completed BOOLEAN NOT NULL DEFAULT FALSE,
  revision_stage INTEGER NOT NULL DEFAULT 0,
  last_revised_at TIMESTAMPTZ,
  next_revision_date TIMESTAMPTZ,
  sort_order INTEGER NOT NULL DEFAULT 0,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE public.mock_test_logs (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  exam_id UUID NOT NULL REFERENCES public.exams(id) ON DELETE CASCADE,
  test_name TEXT NOT NULL,
  score DOUBLE PRECISION NOT NULL,
  max_score DOUBLE PRECISION NOT NULL CHECK (max_score > 0),
  accuracy_percent DOUBLE PRECISION NOT NULL CHECK (accuracy_percent BETWEEN 0 AND 100),
  test_date TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 10. Semesters & 11. Semester Courses
CREATE TABLE public.semesters (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  academic_year TEXT NOT NULL DEFAULT '',
  calculation_preset TEXT NOT NULL DEFAULT 'generic_10',
  sgpa DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE public.semester_courses (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  semester_id UUID NOT NULL REFERENCES public.semesters(id) ON DELETE CASCADE,
  course_name TEXT NOT NULL,
  course_code TEXT NOT NULL DEFAULT '',
  credits DOUBLE PRECISION NOT NULL CHECK (credits > 0),
  grade TEXT NOT NULL,
  grade_points DOUBLE PRECISION NOT NULL CHECK (grade_points >= 0),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 12. Focus Sessions
CREATE TABLE public.focus_sessions (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  subject_id UUID REFERENCES public.subjects(id) ON DELETE SET NULL,
  start_time TIMESTAMPTZ NOT NULL,
  end_time TIMESTAMPTZ,
  duration_minutes INTEGER NOT NULL CHECK (duration_minutes >= 0),
  completed BOOLEAN NOT NULL DEFAULT FALSE,
  session_type TEXT NOT NULL DEFAULT 'pomodoro',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 13. Public Preparation Content (Read-Only for normal users, Admin-write)
CREATE TABLE public.question_sets (
  id UUID PRIMARY KEY,
  title TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  category TEXT NOT NULL,
  topic TEXT NOT NULL,
  difficulty TEXT NOT NULL DEFAULT 'medium',
  total_questions INTEGER NOT NULL DEFAULT 0,
  version INTEGER NOT NULL DEFAULT 1,
  is_published BOOLEAN NOT NULL DEFAULT TRUE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE public.questions (
  id UUID PRIMARY KEY,
  question_set_id UUID NOT NULL REFERENCES public.question_sets(id) ON DELETE CASCADE,
  question_text TEXT NOT NULL,
  question_type TEXT NOT NULL DEFAULT 'mcq_single',
  options_json JSONB NOT NULL,
  correct_answer_json JSONB NOT NULL,
  explanation TEXT NOT NULL,
  marks DOUBLE PRECISION NOT NULL DEFAULT 1.0,
  negative_marks DOUBLE PRECISION NOT NULL DEFAULT 0.0,
  difficulty TEXT NOT NULL DEFAULT 'medium',
  topic TEXT NOT NULL,
  source TEXT NOT NULL DEFAULT 'Kaksha Bank',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE public.practice_attempts (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  question_id UUID NOT NULL REFERENCES public.questions(id) ON DELETE CASCADE,
  selected_answer_json JSONB NOT NULL,
  is_correct BOOLEAN NOT NULL,
  time_taken_seconds INTEGER NOT NULL DEFAULT 0,
  attempted_at TIMESTAMPTZ NOT NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE public.roadmaps (
  id UUID PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE, -- NULL = public template
  title TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  category TEXT NOT NULL,
  total_steps INTEGER NOT NULL DEFAULT 0,
  is_public BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE public.roadmap_steps (
  id UUID PRIMARY KEY,
  roadmap_id UUID NOT NULL REFERENCES public.roadmaps(id) ON DELETE CASCADE,
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  sort_order INTEGER NOT NULL,
  estimated_minutes INTEGER,
  is_completed BOOLEAN NOT NULL DEFAULT FALSE,
  related_question_set_id UUID REFERENCES public.question_sets(id) ON DELETE SET NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE public.cheatsheets (
  id UUID PRIMARY KEY,
  user_id UUID REFERENCES auth.users(id) ON DELETE CASCADE, -- NULL = public cheatsheet
  title TEXT NOT NULL,
  category TEXT NOT NULL,
  markdown_content TEXT NOT NULL,
  image_url TEXT,
  is_pinned BOOLEAN NOT NULL DEFAULT FALSE,
  is_public BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 14. Sync Tombstones
CREATE TABLE public.deleted_records (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  table_name TEXT NOT NULL,
  record_id UUID NOT NULL,
  deleted_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Indexes for delta sync & user queries
CREATE INDEX idx_pg_subjects_user_updated ON public.subjects(user_id, updated_at);
CREATE INDEX idx_pg_tasks_user_updated ON public.tasks(user_id, updated_at);
CREATE INDEX idx_pg_attendance_user_updated ON public.attendance_logs(user_id, updated_at);
CREATE INDEX idx_pg_exams_user_updated ON public.exams(user_id, updated_at);
CREATE INDEX idx_pg_deleted_user_time ON public.deleted_records(user_id, deleted_at);
```

---

## 2. Row Level Security (RLS) Policies

Every table enables RLS (`ALTER TABLE ... ENABLE ROW LEVEL SECURITY;`).

### Private User-Owned Tables
Applied to: `user_profiles`, `subjects`, `timetable_slots`, `attendance_logs`, `tasks`, `subtasks`, `exams`, `syllabus_topics`, `mock_test_logs`, `semesters`, `semester_courses`, `focus_sessions`, `practice_attempts`, `deleted_records`.

```sql
-- Example template (repeated per user-owned table)
ALTER TABLE public.subjects ENABLE ROW LEVEL SECURITY;

CREATE POLICY "subjects_select_own" ON public.subjects
  FOR SELECT USING (auth.uid() = user_id);

CREATE POLICY "subjects_insert_own" ON public.subjects
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "subjects_update_own" ON public.subjects
  FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

CREATE POLICY "subjects_delete_own" ON public.subjects
  FOR DELETE USING (auth.uid() = user_id);
```

### Public Read-Only + Admin Write Tables
Applied to: `question_sets`, `questions`:
```sql
ALTER TABLE public.question_sets ENABLE ROW LEVEL SECURITY;
CREATE POLICY "qsets_public_read" ON public.question_sets
  FOR SELECT USING (is_published = TRUE OR public.is_admin());
CREATE POLICY "qsets_admin_all" ON public.question_sets
  FOR ALL USING (public.is_admin()) WITH CHECK (public.is_admin());
```

### Hybrid Public + Private Tables (`roadmaps`, `roadmap_steps`, `cheatsheets`)
- `SELECT`: `(is_public = TRUE AND user_id IS NULL) OR auth.uid() = user_id`
- `INSERT / UPDATE / DELETE`: `auth.uid() = user_id` (or `public.is_admin()` for public templates).

---

## 3. Delta Sync & Conflict Resolution

- **Consent Gate:** No data is uploaded until the user signs in and explicitly toggles Cloud Sync ON.
- **Delta Pull:** Fetch rows where `updated_at > last_synced_at` and tombstones from `deleted_records` where `deleted_at > last_synced_at`.
- **Delta Push:** Push local rows where `is_synced = false`, then mark `is_synced = true`. Push local `deleted_records` tombstones, then purge local tombstones.
- **Conflict Resolution (Last-Write-Wins):** Compare local `updated_at` (UTC) vs remote `updated_at` (UTC). Newer timestamp wins; stale remote rows never overwrite newer local edits.
- **Documented Limitation:** Timestamp-based LWW relies on device clock accuracy; if a user edits the same record offline on two devices with skewed clocks, the device with the later UTC timestamp wins.

---

## 4. Cloudinary Media Upload Architecture

- **Purpose:** Optional cloud backup/sync for timetable photos, PYQ PDFs, and cheatsheet diagrams.
- **Security:** Client uses **only** `CLOUDINARY_CLOUD_NAME` and an **unsigned upload preset** restricted to folder `kaksha_uploads/`. `CLOUDINARY_API_SECRET` is **never** included in the Flutter app.
- **Validation & Compression:**
  - Allowed types: `jpg`, `png`, `webp`, `pdf`.
  - Max file size: `5 MB` enforced client-side before upload (and in Cloudinary preset).
  - Images are compressed locally via `flutter_image_compress` before caching and uploading.
- **Delivery:** Image URLs request `f_auto,q_auto` transformations; PDFs are delivered as raw/image assets without `f_auto` when unsupported.
- **Offline Caching:** Downloaded media is cached in `getApplicationDocumentsDirectory()/media_cache/` so cheatsheets and attachments remain viewable offline.
