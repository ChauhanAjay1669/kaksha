-- Kaksha Phase 4: Row Level Security (RLS) Policies

DO $$
DECLARE
  tbl TEXT;
  user_tables TEXT[] := ARRAY[
    'user_profiles', 'subjects', 'timetable_slots', 'attendance_logs',
    'tasks', 'subtasks', 'exams', 'syllabus_topics', 'mock_test_logs',
    'semesters', 'semester_courses', 'focus_sessions',
    'practice_attempts', 'deleted_records'
  ];
BEGIN
  FOREACH tbl IN ARRAY user_tables LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY;', tbl);
    EXECUTE format('DROP POLICY IF EXISTS "%s_select_own" ON public.%I;', tbl, tbl);
    EXECUTE format('DROP POLICY IF EXISTS "%s_insert_own" ON public.%I;', tbl, tbl);
    EXECUTE format('DROP POLICY IF EXISTS "%s_update_own" ON public.%I;', tbl, tbl);
    EXECUTE format('DROP POLICY IF EXISTS "%s_delete_own" ON public.%I;', tbl, tbl);

    EXECUTE format('CREATE POLICY "%s_select_own" ON public.%I FOR SELECT USING (auth.uid() = user_id);', tbl, tbl);
    EXECUTE format('CREATE POLICY "%s_insert_own" ON public.%I FOR INSERT WITH CHECK (auth.uid() = user_id);', tbl, tbl);
    EXECUTE format('CREATE POLICY "%s_update_own" ON public.%I FOR UPDATE USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);', tbl, tbl);
    EXECUTE format('CREATE POLICY "%s_delete_own" ON public.%I FOR DELETE USING (auth.uid() = user_id);', tbl, tbl);
  END LOOP;
END $$;

-- Public Read-Only + Admin-Only Write Tables
ALTER TABLE public.question_sets ENABLE ROW LEVEL SECURITY;
CREATE POLICY "qsets_public_read" ON public.question_sets
  FOR SELECT USING (is_published = TRUE OR public.is_admin());
CREATE POLICY "qsets_admin_write" ON public.question_sets
  FOR ALL USING (public.is_admin()) WITH CHECK (public.is_admin());

ALTER TABLE public.questions ENABLE ROW LEVEL SECURITY;
CREATE POLICY "questions_public_read" ON public.questions
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.question_sets qs
      WHERE qs.id = question_set_id AND (qs.is_published = TRUE OR public.is_admin())
    )
  );
CREATE POLICY "questions_admin_write" ON public.questions
  FOR ALL USING (public.is_admin()) WITH CHECK (public.is_admin());

-- Hybrid Public + Private Tables
ALTER TABLE public.roadmaps ENABLE ROW LEVEL SECURITY;
CREATE POLICY "roadmaps_select" ON public.roadmaps
  FOR SELECT USING ((is_public = TRUE AND user_id IS NULL) OR auth.uid() = user_id OR public.is_admin());
CREATE POLICY "roadmaps_write_own" ON public.roadmaps
  FOR ALL USING (auth.uid() = user_id OR public.is_admin())
  WITH CHECK (auth.uid() = user_id OR public.is_admin());

ALTER TABLE public.roadmap_steps ENABLE ROW LEVEL SECURITY;
CREATE POLICY "roadmap_steps_select" ON public.roadmap_steps
  FOR SELECT USING (user_id IS NULL OR auth.uid() = user_id OR public.is_admin());
CREATE POLICY "roadmap_steps_write_own" ON public.roadmap_steps
  FOR ALL USING (auth.uid() = user_id OR public.is_admin())
  WITH CHECK (auth.uid() = user_id OR public.is_admin());

ALTER TABLE public.cheatsheets ENABLE ROW LEVEL SECURITY;
CREATE POLICY "cheatsheets_select" ON public.cheatsheets
  FOR SELECT USING ((is_public = TRUE AND user_id IS NULL) OR auth.uid() = user_id OR public.is_admin());
CREATE POLICY "cheatsheets_write_own" ON public.cheatsheets
  FOR ALL USING (auth.uid() = user_id OR public.is_admin())
  WITH CHECK (auth.uid() = user_id OR public.is_admin());
