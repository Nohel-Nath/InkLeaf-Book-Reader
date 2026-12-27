-- =====================================================================
-- Share in Explore: "Other" (a published book)
--
-- Besides "My own notes" and "My own writing", a reader can ask to share a
-- published book (for example an edition whose copyright has ended). The
-- request carries the book's details so the admin can check its copyright
-- before approving it. It still goes through the same review: the book is
-- only visible to its owner until the admin makes it public.
--
-- books.author and books.title are protected from direct changes by readers
-- (see the guard trigger in library_actions.sql), so this request goes
-- through a function. It runs with the owner's rights but only touches a
-- book that belongs to the caller, is theirs (not a classic) and is still
-- private, and it can only move it to 'in_review', never to 'public'.
--
-- Run once in the Supabase SQL editor (after add_classic_book.sql and
-- classic_suggestions.sql, which also adds books.edition). Safe to run again.
-- =====================================================================

alter table public.books
  add column if not exists edition text
    check (edition is null or char_length(btrim(edition)) between 1 and 200);

alter table public.books
  add column if not exists publisher text
    check (publisher is null or char_length(btrim(publisher)) between 1 and 200);

alter table public.books
  add column if not exists publication_year integer
    check (publication_year is null or publication_year between 1 and 2100);

create or replace function public.submit_published_book_for_review(
  p_book_id     uuid,
  p_title       text,
  p_author      text,
  p_edition     text,
  p_publisher   text,
  p_year        integer,
  p_description text
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_updated integer;
begin
  update public.books
     set title            = btrim(p_title),
         author           = btrim(p_author),
         edition          = btrim(p_edition),
         publisher        = nullif(btrim(coalesce(p_publisher, '')), ''),
         publication_year = p_year,
         description      = nullif(btrim(coalesce(p_description, '')), ''),
         kind             = 'book',
         visibility       = 'in_review',
         submitted_at     = now()
   where id = p_book_id
     and owner_id = (select auth.uid())
     and source = 'user'
     and visibility = 'private';

  get diagnostics v_updated = row_count;
  if v_updated = 0 then
    raise exception 'That book could not be found' using errcode = 'P0002';
  end if;
end;
$$;

revoke all on function public.submit_published_book_for_review(
  uuid, text, text, text, text, integer, text
) from public, anon;
grant execute on function public.submit_published_book_for_review(
  uuid, text, text, text, text, integer, text
) to authenticated;
