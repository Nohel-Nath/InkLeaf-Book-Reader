-- =====================================================================
-- Explore: "Most read"
--
-- books.reader_count is how many other readers have started a public book.
-- It goes up by one the first time a reader's progress row is created for
-- it (the owner reading their own book does not count). It runs as the
-- function owner so it is allowed to change the column that readers
-- themselves cannot (see the guard trigger in library_actions.sql).
--
-- Run once in the Supabase SQL editor. Safe to run again.
-- =====================================================================

create or replace function public.count_new_reader()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.books
     set reader_count = reader_count + 1
   where id = new.book_id
     and owner_id <> new.user_id;
  return new;
end;
$$;

revoke all on function public.count_new_reader() from public, anon, authenticated;

drop trigger if exists reading_progress_count_reader on public.reading_progress;
create trigger reading_progress_count_reader
  after insert on public.reading_progress
  for each row execute function public.count_new_reader();

-- Count the readers who started a book before this trigger existed.
update public.books b
   set reader_count = (
     select count(*)
       from public.reading_progress p
      where p.book_id = b.id
        and p.user_id <> b.owner_id
   );
