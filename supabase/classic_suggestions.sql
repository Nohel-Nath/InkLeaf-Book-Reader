-- =====================================================================
-- Classic edition
--
-- Adds books.edition so a classic can say which edition or translation it
-- is. Explore and "Add a classic book" read and write it, and so does
-- "Share in Explore > Other", so run this once before using them.
--
-- (This file used to create a classic_suggestions table for a "Suggest a
-- classic" feature that has been removed. If you ran an earlier version of
-- this file, that table is no longer used and can be dropped:
--   drop table if exists public.classic_suggestions;
-- Nothing else needs it.)
--
-- Run once in the Supabase SQL editor (after add_classic_book.sql). Safe to
-- run again.
-- =====================================================================

alter table public.books
  add column if not exists edition text
    check (edition is null or char_length(btrim(edition)) between 1 and 200);
