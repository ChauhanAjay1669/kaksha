-- Kaksha Phase 4: Sample Public Preparation Content Seed
INSERT INTO public.question_sets (id, title, description, category, topic, difficulty, total_questions, is_published)
VALUES (
  '11111111-1111-4111-8111-111111111101',
  'Cloud Placement Aptitude Pack',
  'Publicly synced placement aptitude starter set.',
  'aptitude',
  'Percentages',
  'medium',
  1,
  TRUE
) ON CONFLICT (id) DO NOTHING;

INSERT INTO public.questions (id, question_set_id, question_text, options_json, correct_answer_json, explanation, topic, difficulty)
VALUES (
  '22222222-2222-4222-8222-222222222201',
  '11111111-1111-4111-8111-111111111101',
  'If 40% of a number is 120, what is 75% of that number?',
  '["200", "225", "240", "250"]'::jsonb,
  '[1]'::jsonb,
  'Number = 120 / 0.40 = 300. 75% of 300 = 225.',
  'Percentages',
  'easy'
) ON CONFLICT (id) DO NOTHING;
