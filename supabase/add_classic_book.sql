-- =====================================================================
-- InkLeaf: "Add a classic book"
--
-- Run this whole file once in the Supabase dashboard:
--   SQL Editor -> New query -> paste -> Run.
-- It is safe to run again: every statement is idempotent.
--
-- What it creates
--   1. public.is_admin()            who counts as an admin (profiles.role)
--   2. public.books                 one row per book (classic or user)
--   3. RLS policies on books        who can read / add / change / delete
--   4. a guard trigger on books     users cannot publish or edit protected columns
--   5. the private "books" bucket   PDF files, 50 MB, PDF only
--   6. policies on storage.objects  who can upload / download / delete files
--
-- Requires: public.profiles with columns (id uuid, role text).
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. is_admin()
-- security definer so it can read profiles whatever profiles' own RLS says;
-- search_path is pinned so it cannot be hijacked.
-- ---------------------------------------------------------------------
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and p.role = 'admin'
  );
$$;

revoke all on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;


-- ---------------------------------------------------------------------
-- 2. books table
-- file_path is generated, so it always equals "{owner_id}/{book_id}.pdf",
-- the exact path the Storage policies check. The app never invents it.
-- ---------------------------------------------------------------------
create table if not exists public.books (
  id              uuid primary key default gen_random_uuid(),
  owner_id        uuid not null references auth.users (id) on delete cascade,
  title           text not null
                    check (char_length(btrim(title)) between 1 and 200),
  author          text
                    check (author is null or char_length(btrim(author)) between 1 and 200),
  first_published integer
                    check (first_published is null or first_published between 1 and 2100),
  source          text not null default 'user'
                    check (source in ('user', 'classic')),
  kind            text not null default 'book'
                    check (kind in ('book', 'notes', 'writing')),
  description     text,
  free_reason     text
                    check (free_reason in ('author_died', 'open_licence', 'permission')),
  file_path       text generated always as (owner_id::text || '/' || id::text || '.pdf') stored,
  cover_path      text,
  original_format text not null default 'pdf'
                    check (original_format in ('pdf', 'docx')),
  file_size       bigint
                    check (file_size is null or file_size between 1 and 52428800),
  page_count      integer
                    check (page_count is null or page_count > 0),
  visibility      text not null default 'private'
                    check (visibility in ('private', 'in_review', 'public')),
  status          text not null default 'processing'
                    check (status in ('processing', 'ready', 'failed')),
  reader_count    integer not null default 0,
  submitted_at    timestamptz,
  published_at    timestamptz,
  reviewed_by     uuid references auth.users (id) on delete set null,
  reject_reason   text,
  created_at      timestamptz not null default now(),

  -- A classic must say who wrote it and why it is free to share.
  constraint books_classic_needs_details check (
    source <> 'classic'
    or (kind = 'book' and author is not null and free_reason is not null)
  )
);

create index if not exists books_owner_idx
  on public.books (owner_id);
create index if not exists books_explore_idx
  on public.books (source, published_at desc)
  where visibility = 'public';


-- ---------------------------------------------------------------------
-- 3. Row Level Security on books
-- ---------------------------------------------------------------------
alter table public.books enable row level security;

drop policy if exists books_select          on public.books;
drop policy if exists books_insert_admin    on public.books;
drop policy if exists books_insert_user     on public.books;
drop policy if exists books_update_admin    on public.books;
drop policy if exists books_update_owner    on public.books;
drop policy if exists books_delete          on public.books;

-- Read: your own books, everything public, and (admin) everything.
create policy books_select on public.books
  for select to authenticated
  using (
    owner_id = (select auth.uid())
    or visibility = 'public'
    or public.is_admin()
  );

-- Add (admin): any book, including classics, always owned by the admin.
create policy books_insert_admin on public.books
  for insert to authenticated
  with check (
    public.is_admin()
    and owner_id = (select auth.uid())
  );

-- Add (reader): only their own private, non-classic books.
create policy books_insert_user on public.books
  for insert to authenticated
  with check (
    owner_id = (select auth.uid())
    and source = 'user'
    and visibility = 'private'
  );

-- Change (admin): anything, including making a book public.
create policy books_update_admin on public.books
  for update to authenticated
  using (public.is_admin())
  with check (public.is_admin());

-- Change (reader): their own non-classic books, and only to private or
-- in review. They can never set public.
create policy books_update_owner on public.books
  for update to authenticated
  using (owner_id = (select auth.uid()) and source = 'user')
  with check (
    owner_id = (select auth.uid())
    and source = 'user'
    and visibility in ('private', 'in_review')
  );

-- Delete: the owner or an admin.
create policy books_delete on public.books
  for delete to authenticated
  using (owner_id = (select auth.uid()) or public.is_admin());


-- ---------------------------------------------------------------------
-- 4. Guard trigger
-- RLS decides WHICH rows a reader may update; this decides WHICH COLUMNS.
-- Readers may only change title, description, kind, visibility and
-- submitted_at. Admins, the dashboard and the service role are not limited
-- (auth.uid() is null for the last two).
-- ---------------------------------------------------------------------
create or replace function public.books_guard_update()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if auth.uid() is null or public.is_admin() then
    return new;
  end if;

  -- file_path is not compared: it is a generated column, which Postgres
  -- only fills in after BEFORE triggers run, so here it always looks
  -- changed. A reader cannot write it anyway.
  if new.id              is distinct from old.id
     or new.owner_id        is distinct from old.owner_id
     or new.author          is distinct from old.author
     or new.first_published is distinct from old.first_published
     or new.source          is distinct from old.source
     or new.free_reason     is distinct from old.free_reason
     or new.cover_path      is distinct from old.cover_path
     or new.original_format is distinct from old.original_format
     or new.file_size       is distinct from old.file_size
     or new.page_count      is distinct from old.page_count
     or new.status          is distinct from old.status
     or new.reader_count    is distinct from old.reader_count
     or new.published_at    is distinct from old.published_at
     or new.reviewed_by     is distinct from old.reviewed_by
     or new.reject_reason   is distinct from old.reject_reason
     or new.created_at      is distinct from old.created_at
  then
    raise exception 'You are not allowed to change these book details'
      using errcode = '42501';
  end if;

  return new;
end;
$$;

drop trigger if exists books_guard_update on public.books;
create trigger books_guard_update
  before update on public.books
  for each row execute function public.books_guard_update();


-- ---------------------------------------------------------------------
-- 5. Storage bucket "books" (private)
-- 52428800 bytes = 50 MB. Only PDFs are accepted.
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('books', 'books', false, 52428800, array['application/pdf'])
on conflict (id) do update
  set public             = false,
      file_size_limit    = 52428800,
      allowed_mime_types = array['application/pdf'];


-- ---------------------------------------------------------------------
-- 6. Storage policies on storage.objects
-- File path is "{owner_id}/{book_id}.pdf", so the first folder is the owner.
-- ---------------------------------------------------------------------
drop policy if exists books_files_insert on storage.objects;
drop policy if exists books_files_select on storage.objects;
drop policy if exists books_files_update on storage.objects;
drop policy if exists books_files_delete on storage.objects;

-- Upload: into your own folder, and only for a book row you already own.
-- (The app adds the row first, then uploads, so nobody can park stray files.)
create policy books_files_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'books'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and exists (
      select 1
      from public.books b
      where b.file_path = name
        and b.owner_id = (select auth.uid())
    )
  );

-- Download: your own files, an admin, or any book that is public and ready.
create policy books_files_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'books'
    and (
      (storage.foldername(name))[1] = (select auth.uid())::text
      or public.is_admin()
      or exists (
        select 1
        from public.books b
        where b.file_path = name
          and b.visibility = 'public'
          and b.status = 'ready'
      )
    )
  );

-- Replace a file: your own folder only.
create policy books_files_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'books'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- Delete: your own files, or an admin.
create policy books_files_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'books'
    and (
      (storage.foldername(name))[1] = (select auth.uid())::text
      or public.is_admin()
    )
  );
