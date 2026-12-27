-- =====================================================================
-- InkLeaf: Reader (bookmarks and reading mode)
--
-- Run this whole file once in the Supabase dashboard:
--   SQL Editor -> New query -> paste -> Run.
-- It is safe to run again: every statement is idempotent.
--
-- Requires, already run:
--   add_classic_book.sql   (public.books, public.is_admin(), the "books"
--                           bucket and its Storage policies)
--   reading_progress.sql   (public.reading_progress and its policies)
--
-- What the Reader needs, and where it comes from
--   - Read a book's row .................. books_select           (existing)
--   - Download the PDF (signed link) ..... books_files_select     (existing)
--   - Save / load page, offset, zoom ..... reading_progress       (existing)
--   - Bookmarks .......................... public.bookmarks       (NEW, below)
--   - Swipe / Scroll reading mode ........ public.user_settings   (NEW, below)
-- Nothing in books, reading_progress or Storage needs to change.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. bookmarks
-- One bookmark per user, book and page. A reader sees and changes only their
-- own bookmarks, and can only add one to a book they are allowed to read
-- (the EXISTS check runs under the books policies, so someone else's private
-- book never passes). Deleting a book or an account removes its bookmarks.
-- ---------------------------------------------------------------------
create table if not exists public.bookmarks (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users (id) on delete cascade,
  book_id    uuid not null references public.books (id) on delete cascade,
  page       integer not null
               check (page between 1 and 100000),
  label      text
               check (label is null or char_length(label) <= 200),
  created_at timestamptz not null default now(),
  unique (user_id, book_id, page)
);
-- The unique constraint above also creates the index that the list query
-- ("my bookmarks in this book, by page") uses, so no extra index is needed.

alter table public.bookmarks enable row level security;

drop policy if exists bookmarks_select on public.bookmarks;
drop policy if exists bookmarks_insert on public.bookmarks;
drop policy if exists bookmarks_update on public.bookmarks;
drop policy if exists bookmarks_delete on public.bookmarks;

create policy bookmarks_select on public.bookmarks
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy bookmarks_insert on public.bookmarks
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.books b where b.id = bookmarks.book_id
    )
  );

-- Lets the app re-save a bookmark with a new label (an "upsert") without
-- hitting the one-bookmark-per-page rule. The row must stay the reader's own.
create policy bookmarks_update on public.bookmarks
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from public.books b where b.id = bookmarks.book_id
    )
  );

create policy bookmarks_delete on public.bookmarks
  for delete to authenticated
  using (user_id = (select auth.uid()));


-- ---------------------------------------------------------------------
-- 2. user_settings
-- One row per user. A missing row means the defaults (Swipe), so the app
-- only writes a row when the reader changes the setting in Profile.
-- ---------------------------------------------------------------------
create table if not exists public.user_settings (
  user_id      uuid primary key references auth.users (id) on delete cascade,
  reading_mode text not null default 'swipe'
                 check (reading_mode in ('swipe', 'scroll')),
  updated_at   timestamptz not null default now()
);

create or replace function public.user_settings_touch()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists user_settings_touch on public.user_settings;
create trigger user_settings_touch
  before update on public.user_settings
  for each row execute function public.user_settings_touch();

alter table public.user_settings enable row level security;

drop policy if exists user_settings_select on public.user_settings;
drop policy if exists user_settings_insert on public.user_settings;
drop policy if exists user_settings_update on public.user_settings;

create policy user_settings_select on public.user_settings
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy user_settings_insert on public.user_settings
  for insert to authenticated
  with check (user_id = (select auth.uid()));

create policy user_settings_update on public.user_settings
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

-- No delete policy: the row goes away with the account (on delete cascade).


-- =====================================================================
-- Reference only (nothing below runs): the equivalent SQL of what the
-- Reader will ask the database to do. The app sends these as API calls;
-- RLS applies to each one as the signed-in reader.
--
-- Open a book (access check; RLS hides books the reader may not see):
--   select id, title, status, visibility, file_path, file_size, page_count
--     from public.books where id = :book_id;
--
-- Load where the reader stopped:
--   select last_page, page_offset, zoom, total_pages, is_finished
--     from public.reading_progress where book_id = :book_id;
--
-- Save progress (one row per user and book, latest save wins):
--   insert into public.reading_progress
--     (user_id, book_id, last_page, page_offset, zoom, total_pages, is_finished)
--   values (auth.uid(), :book_id, :page, :offset, :zoom, :total, :finished)
--   on conflict (user_id, book_id) do update set
--     last_page = excluded.last_page, page_offset = excluded.page_offset,
--     zoom = excluded.zoom, total_pages = excluded.total_pages,
--     is_finished = excluded.is_finished;
--
-- List bookmarks for a book:
--   select id, page, label from public.bookmarks
--    where book_id = :book_id order by page;
--
-- Add / remove a bookmark:
--   insert into public.bookmarks (user_id, book_id, page, label)
--   values (auth.uid(), :book_id, :page, :label)
--   on conflict (user_id, book_id, page) do update set label = excluded.label;
--   delete from public.bookmarks where id = :bookmark_id;
--
-- Reading mode:
--   select reading_mode from public.user_settings;          -- no row = swipe
--   insert into public.user_settings (user_id, reading_mode)
--   values (auth.uid(), :mode)
--   on conflict (user_id) do update set reading_mode = excluded.reading_mode;
--
-- Check the policies after running this file:
--   select tablename, policyname, cmd from pg_policies
--    where schemaname = 'public'
--      and tablename in ('bookmarks', 'user_settings', 'reading_progress')
--    order by tablename, policyname;
-- =====================================================================
