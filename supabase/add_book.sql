-- =====================================================================
-- InkLeaf: "Add a book" (reader uploads a PDF)
--
-- Run this whole file once in the Supabase dashboard:
--   SQL Editor -> New query -> paste -> Run.
-- It is safe to run again: every statement is idempotent.
--
-- Requires add_classic_book.sql to have been run first (public.books,
-- public.is_admin(), the "books" bucket and its policies).
--
-- What it does
--   1. Tightens what a reader may insert into public.books, so an uploaded
--      book is always theirs, private, and still "processing".
--   2. Lets trusted database functions (not readers) change protected book
--      columns such as status.
--   3. Adds complete_book_upload(), which marks a reader's book "ready" only
--      after checking that its PDF is really in Storage.
--
-- What it does NOT need to change
--   - The "books" bucket (private, 50 MB, PDF only) and its Storage policies
--     already allow a reader to upload into their own folder for a book row
--     they own.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. A reader can only add their own private, still-processing book
-- Before, a reader could insert a row with status = 'ready' or a made-up
-- reader_count. Now everything except the title, size and format is fixed.
-- ---------------------------------------------------------------------
drop policy if exists books_insert_user on public.books;

create policy books_insert_user on public.books
  for insert to authenticated
  with check (
    owner_id = (select auth.uid())
    and source = 'user'
    and kind = 'book'
    and visibility = 'private'
    and status = 'processing'
    and original_format = 'pdf'
    and free_reason is null
    and cover_path is null
    and page_count is null
    and reader_count = 0
    and submitted_at is null
    and published_at is null
    and reviewed_by is null
    and reject_reason is null
  );


-- ---------------------------------------------------------------------
-- 2. Guard trigger: trusted functions may change protected columns
-- A reader's own request runs as the "authenticated" role, so the checks
-- still apply to them. A SECURITY DEFINER function runs as its owner, so it
-- is let through. The admin, the dashboard and the service role already were.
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

-- The trigger itself already exists (add_classic_book.sql); re-creating the
-- function above is enough. This keeps it in place if it was ever dropped.
drop trigger if exists books_guard_update on public.books;
create trigger books_guard_update
  before update on public.books
  for each row execute function public.books_guard_update();


-- ---------------------------------------------------------------------
-- 3. complete_book_upload(book id)
-- Called by the app after the PDF has been uploaded. It only works for the
-- caller's own book, and only if the file really exists in Storage.
-- Page counting, the cover image and text extraction are done later by a
-- server-side step; until then the book opens with a generated cover.
-- ---------------------------------------------------------------------
create or replace function public.complete_book_upload(p_book_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_path text;
begin
  select b.file_path
    into v_path
    from public.books b
   where b.id = p_book_id
     and b.owner_id = auth.uid()
     and b.source = 'user'
   for update;

  if not found then
    raise exception 'Book not found' using errcode = 'P0002';
  end if;

  if not exists (
    select 1
      from storage.objects o
     where o.bucket_id = 'books'
       and o.name = v_path
  ) then
    raise exception 'The book file has not been uploaded'
      using errcode = 'P0001';
  end if;

  update public.books
     set status = 'ready'
   where id = p_book_id
     and status = 'processing';
end;
$$;

revoke all on function public.complete_book_upload(uuid) from public, anon;
grant execute on function public.complete_book_upload(uuid) to authenticated;
