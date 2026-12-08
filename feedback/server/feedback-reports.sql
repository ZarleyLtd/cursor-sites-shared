-- Feedback reports: table and bucket template (spec: cursor-sites-shared/feedback/FEEDBACK_REPORT.md).
--
-- Replace <schema> with the app's schema and <app> with its short name (bucket <app>-feedback).
-- Apply it the shared-supabase way: `supabase migration new <app>_feedback_reports`, then the
-- Supabase MCP apply_migration. Never `supabase db push`.
--
-- Adapt the marked lines:
--   * club_id: only for apps with clubs, societies or similar tenants; point it at that table,
--     or drop the column.
--   * account_id: point it at the app's accounts table, or drop it if reports aren't tied to accounts.
--   * reporter_role: list the app's own roles.
-- Written only by the app's Edge Function: RLS on, no policies.

create table <schema>.feedback_reports (
  id uuid primary key default gen_random_uuid(),
  club_id text null references <schema>.clubs(club_id) on delete set null,      -- adapt or drop
  account_id uuid null references <schema>.accounts(id) on delete set null,     -- adapt or drop
  reporter_handle text not null,
  reporter_role text not null,
  kind text not null,
  description text not null,
  page text null,
  url text null,
  app_version text null,
  context jsonb not null default '{}'::jsonb,
  page_text text null,
  image_paths text[] not null default '{}',
  status text not null default 'new',
  review_note text null,
  plan_ref text null,
  duplicate_of uuid null references <schema>.feedback_reports(id) on delete set null,
  reviewed_at timestamptz null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint feedback_reports_kind_check check (kind in ('bug', 'idea')),
  constraint feedback_reports_status_check
    check (status in ('new', 'planned', 'done', 'declined', 'duplicate')),
  constraint feedback_reports_role_check
    check (reporter_role in ('main-admin', 'club-admin', 'approver', 'player')),  -- the app's roles
  constraint feedback_reports_images_check check (cardinality(image_paths) <= 3)
);

comment on table <schema>.feedback_reports is
  'Bug and idea reports sent from the app, with captured context. Reviewed by the feedback-review skill.';
comment on column <schema>.feedback_reports.context is
  'Captured details: device, scroll, open dialogs, field values, page extras.';
comment on column <schema>.feedback_reports.review_note is
  'Written by the reviewer for the reporter, in plain language.';
comment on column <schema>.feedback_reports.plan_ref is
  'Where the work is planned or done: docs/plans/feedback-<date>.md#item-n, later a commit.';

create index feedback_reports_status_idx on <schema>.feedback_reports (status, created_at desc);
create index feedback_reports_account_idx on <schema>.feedback_reports (account_id, created_at desc);
create index feedback_reports_club_idx on <schema>.feedback_reports (club_id);
create index feedback_reports_duplicate_idx on <schema>.feedback_reports (duplicate_of);

alter table <schema>.feedback_reports enable row level security;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values
  ('<app>-feedback', '<app>-feedback', false, 1048576,
   array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;
