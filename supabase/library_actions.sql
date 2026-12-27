-- =====================================================================
-- InkLeaf: My Library -> Rename and Delete
--
-- Run this whole file once in the Supabase dashboard:
--   SQL Editor -> New query -> paste -> Run.
-- It is safe to run again.
--
-- Requires add_classic_book.sql and add_book.sql to have been run first.
--
-- What already works without this file
--   - Deleting a book: the books_delete policy lets an owner delete their own
--     row, the Storage delete policy lets them remove files in their own
--     folder, and the foreign keys (on delete cascade) remove their progress,
--     marks, bookmarks and chats for the book.
--   - Renaming a PRIVATE or IN-REVIEW book.
--
-- What this file fixes
--   Renaming a book that is already PUBLIC (shared in Explore). The old
--   update policy insisted the row stay private or in review, so renaming a
--   public book was refused. RLS cannot compare the old and new row, so the
--   rule "a reader can never make a book public" moves into the guard
--   trigger, which can.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. Owner update policy: their own non-classic books, whatever the
-- visibility. (Becoming public is blocked by the trigger below.)
-- ---------------------------------------------------------------------
drop policy if exists books_update_owner on public.books;

create policy books_update_owner on public.books
  for update to authenticated
  using (owner_id = (select auth.uid()) and source = 'user')
  with check (owner_id = (select auth.uid()) and source = 'user');


-- ---------------------------------------------------------------------
-- 2. Guard trigger: same rules as before, plus "a reader cannot make a book
-- public". Going from public back to private or in review is allowed (that
-- is "Stop sharing"). The admin, the dashboard, the service role and trusted
-- database functions are not limited.
-- ---------------------------------------------------------------------
create or replace function public.books_guard_update()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if auth.uid() is null
     or public.is_admin()
     or current_user <> 'authenticated'
  then
    return new;
  end if;

  if new.visibility = 'public' and old.visibility is distinct from 'public'
  then
    raise exception 'Only an admin can make a book public'
      using errcode = '42501';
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
