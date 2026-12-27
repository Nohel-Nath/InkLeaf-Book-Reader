-- ---------------------------------------------------------------------
-- Book covers
-- The cover of a book is page 1 of its PDF, drawn by the app when the book
-- is uploaded and kept as a small PNG, so every reader sees it before
-- downloading the book.
--
--   1. Storage bucket "covers" (private)
--   2. Storage policies: who can add, see and remove a cover
--   3. set_book_cover(book id): records the cover on the book
--
-- A cover is stored at "{owner_id}/{book_id}.png" and books.cover_path holds
-- that same text. Who can see it follows the book:
--   * a private book's cover: its owner, and the admin
--   * a public, ready book's cover: every signed-in reader
-- so when a book is made public its cover becomes visible with it, and when
-- it goes back to private the cover is hidden again.
-- Run this once in the Supabase SQL editor.
-- ---------------------------------------------------------------------


-- ---------------------------------------------------------------------
-- 1. Storage bucket "covers" (private)
-- 2097152 bytes = 2 MB. Only PNG images are accepted.
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('covers', 'covers', false, 2097152, array['image/png'])
on conflict (id) do update
  set public             = false,
      file_size_limit    = 2097152,
      allowed_mime_types = array['image/png'];


-- ---------------------------------------------------------------------
-- 2. Storage policies on storage.objects
-- ---------------------------------------------------------------------
drop policy if exists covers_insert on storage.objects;
drop policy if exists covers_update on storage.objects;
drop policy if exists covers_select on storage.objects;
drop policy if exists covers_delete on storage.objects;

-- Add: into your own folder, for a book you own. The file name must be that
-- book's id, so nobody can park stray files.
create policy covers_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'covers'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and exists (
      select 1
      from public.books b
      where b.owner_id = (select auth.uid())
        and b.id::text || '.png' = storage.filename(name)
    )
  );

-- Replace (an upload over an existing cover): same rule.
create policy covers_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'covers'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'covers'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- See: your own covers, an admin, or the cover of any book that is public
-- and ready.
create policy covers_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'covers'
    and (
      (storage.foldername(name))[1] = (select auth.uid())::text
      or public.is_admin()
      or exists (
        select 1
        from public.books b
        where b.cover_path = name
          and b.visibility = 'public'
          and b.status = 'ready'
      )
    )
  );

-- Remove: your own covers, or an admin.
create policy covers_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'covers'
    and (
      (storage.foldername(name))[1] = (select auth.uid())::text
      or public.is_admin()
    )
  );


-- ---------------------------------------------------------------------
-- 3. set_book_cover(book id)
-- Called by the app after it has uploaded the cover PNG. A reader cannot
-- change books.cover_path themselves (the guard trigger blocks it), so this
-- function does it. It only works for the caller's own book (or for an
-- admin), and only if the cover file really exists in Storage.
-- ---------------------------------------------------------------------
create or replace function public.set_book_cover(p_book_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner uuid;
  v_path  text;
begin
  select b.owner_id
    into v_owner
    from public.books b
   where b.id = p_book_id
     and (b.owner_id = auth.uid() or public.is_admin())
   for update;

  if not found then
    raise exception 'Book not found' using errcode = 'P0002';
  end if;

  v_path := v_owner::text || '/' || p_book_id::text || '.png';

  if not exists (
    select 1
      from storage.objects o
     where o.bucket_id = 'covers'
       and o.name = v_path
  ) then
    raise exception 'The cover has not been uploaded'
      using errcode = 'P0001';
  end if;

  update public.books
     set cover_path = v_path
   where id = p_book_id;
end;
$$;

revoke all on function public.set_book_cover(uuid) from public, anon;
grant execute on function public.set_book_cover(uuid) to authenticated;
