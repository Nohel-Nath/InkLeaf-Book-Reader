-- =====================================================================
-- InkLeaf: Home -> "Recent uploads"
--
-- OPTIONAL. Home works without running this file.
--
-- Home reads the `books` table in two ways:
--   1. the signed-in reader's own books  (owner_id = me, source = 'user'),
--      newest first, at most 5
--   2. the admin's classics (source = 'classic', public, ready),
--      newest first, to fill the remaining places
--
-- Row Level Security already allows both reads: the books_select policy from
-- add_classic_book.sql lets a reader see their own rows and every public row.
-- No policy changes are needed.
--
-- This index only makes query 1 faster once readers have many books. It is
-- safe to run more than once.
--
-- Run it in the Supabase dashboard: SQL Editor -> New query -> paste -> Run.
-- =====================================================================

create index if not exists books_owner_recent_idx
  on public.books (owner_id, created_at desc)
  where source = 'user';

-- Query 2 is already served by books_explore_idx
-- (source, published_at desc) where visibility = 'public',
-- created in add_classic_book.sql.
