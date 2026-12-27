-- =====================================================================
-- Protected books
--
-- Adds 'protected' as a book visibility. A protected book is visible only to
-- its owner (exactly like a private one: the books_select policy only shows
-- public rows to other readers, so nothing else changes there), and the app
-- asks for the owner's account password every time it is opened.
--
-- The owner can switch a book between 'private' and 'protected' with the
-- existing books_update_owner policy and guard trigger (library_actions.sql):
-- neither blocks these two values. Only 'public' stays admin-only.
--
-- Run once in the Supabase SQL editor. Safe to run again.
-- =====================================================================

alter table public.books
  drop constraint if exists books_visibility_check;

alter table public.books
  add constraint books_visibility_check
  check (visibility in ('private', 'protected', 'in_review', 'public'));
