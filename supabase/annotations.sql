-- =====================================================================
-- InkLeaf: annotations (marks drawn on a page in the Reader)
--
-- Run this whole file once in the Supabase dashboard:
--   SQL Editor -> New query -> paste -> Run.
-- It is safe to run again.
--
-- Requires: public.books (from add_classic_book.sql).
--
-- A reader's marks are always their own, even on a classic that every
-- reader can open, so one reader never sees another's.
-- =====================================================================

create table if not exists public.annotations (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references auth.users (id) on delete cascade,
  book_id      uuid not null references public.books (id) on delete cascade,
  page         integer not null
                 check (page >= 1),
  type         text not null
                 check (type in (
                   'highlight', 'underline', 'strike', 'note',
                   'pen', 'marker', 'line', 'arrow', 'rect', 'circle',
                   'textbox'
                 )),
  -- 0xRRGGBB, without alpha; the alpha is `opacity`.
  color        integer not null
                 check (color between 0 and 16777215),
  stroke_width double precision not null default 3
                 check (stroke_width > 0 and stroke_width <= 40),
  opacity      double precision not null default 1
                 check (opacity > 0 and opacity <= 1),
  -- Normalized (0 to 1) coordinates; the shape depends on `type`.
  data         jsonb not null default '{}'::jsonb
                 check (octet_length(data::text) <= 262144),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create index if not exists annotations_user_book_idx
  on public.annotations (user_id, book_id, page);

alter table public.annotations enable row level security;

drop policy if exists annotations_select on public.annotations;
drop policy if exists annotations_insert on public.annotations;
drop policy if exists annotations_delete on public.annotations;

create policy annotations_select on public.annotations
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy annotations_insert on public.annotations
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.books b where b.id = book_id)
  );

create policy annotations_delete on public.annotations
  for delete to authenticated
  using (user_id = (select auth.uid()));
