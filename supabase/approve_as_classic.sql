-- =====================================================================
-- Approve a shared book "as a classic"
--
-- When a reader shares a published book ("Share in Explore > Other"), the
-- admin does not publish the reader's own book. They add a new classic
-- book from the request (the existing "Add a classic book" form, filled in
-- from the request), and its PDF is copied from the reader's file into the
-- admin's folder. The reader's own book is left as it was and goes back to
-- Private.
--
-- books.classic_book_id remembers which classic was made from the reader's
-- book, so their library can say so. It is cleared again if that classic is
-- deleted. Only an admin changes it (readers cannot: see the guard trigger
-- in library_actions.sql, which an admin is exempt from).
--
-- The classic keeps the publisher and publication year from the request in
-- books.publisher and books.publication_year, which share_other_book.sql
-- adds.
--
-- Run once in the Supabase SQL editor (after share_other_book.sql). Safe to
-- run again.
-- =====================================================================

alter table public.books
  add column if not exists classic_book_id uuid
    references public.books (id) on delete set null;
