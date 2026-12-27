-- ---------------------------------------------------------------------
-- Book covers: books added before covers were saved
-- Run after book_covers.sql.
--
-- A book added before covers existed has no cover on the server. The first
-- person who opens it (and so has its PDF on the phone) draws page 1 and
-- saves it, so every reader who may see the book gets it from then on.
--
-- Who may save a cover for a book, only while the book has none:
--   * its owner
--   * an admin
--   * any signed-in reader, if the book is public and ready
-- Once a cover is recorded, only the owner or an admin can replace it.
-- A private book's cover can only be added by its owner or an admin, so
-- the cover of a private book is never touched by anyone else.
-- ---------------------------------------------------------------------


-- ---------------------------------------------------------------------
-- 1. Storage: adding a cover file
-- The file goes in the book owner's folder and is named after the book.
-- ---------------------------------------------------------------------
drop policy if exists covers_insert on storage.objects;

create policy covers_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'covers'
    and exists (
      select 1
      from public.books b
      where b.id::text || '.png' = storage.filename(name)
        and b.owner_id::text = (storage.foldername(name))[1]
        and b.cover_path is null
        and (
          b.owner_id = (select auth.uid())
          or public.is_admin()
          or (b.visibility = 'public' and b.status = 'ready')
        )
    )
  );


-- ---------------------------------------------------------------------
-- 2. set_book_cover(book id)
-- Same checks as before, plus the rule above: a reader who does not own the
-- book can only set the cover of a public, ready book that has none.
-- ---------------------------------------------------------------------
create or replace function public.set_book_cover(p_book_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_owner      uuid;
  v_cover      text;
  v_visibility text;
  v_status     text;
  v_path       text;
begin
  select b.owner_id, b.cover_path, b.visibility, b.status
    into v_owner, v_cover, v_visibility, v_status
    from public.books b
   where b.id = p_book_id
   for update;

  if not found
     or not (
       v_owner = auth.uid()
       or public.is_admin()
       or (v_cover is null and v_visibility = 'public' and v_status = 'ready')
     )
  then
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
