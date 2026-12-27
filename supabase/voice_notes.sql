-- =====================================================================
-- InkLeaf: voice notes (the mic in the Reader)
--
-- Run this whole file once in the Supabase dashboard:
--   SQL Editor -> New query -> paste -> Run.
-- It is safe to run again.
--
-- Requires: public.books (from add_classic_book.sql).
--
-- A reader's voice notes are always their own, even on a classic that every
-- reader can open, so one reader never hears another's. The recordings live
-- in the private "voice-notes" bucket, one folder per reader and book:
--   {user id}/{book id}/{note id}.m4a
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. Table
-- ---------------------------------------------------------------------
create table if not exists public.voice_notes (
  id          uuid primary key,
  user_id     uuid not null references auth.users (id) on delete cascade,
  book_id     uuid not null references public.books (id) on delete cascade,
  page        integer not null
                check (page >= 1),
  -- Where the pin sits, measured on the PDF page: 0 to 1 across and down the
  -- page itself. A pin can also sit in the empty space around the page, so
  -- values a little below 0 or above 1 are allowed.
  anchor_x    double precision not null default 0.95
                check (anchor_x between -2 and 3),
  anchor_y    double precision not null default 0.1
                check (anchor_y between -2 and 3),
  -- Set when the note was recorded from selected text: the sentence, and the
  -- lines it covers (two corners per line: left, top, right, bottom).
  quote       text
                check (quote is null or char_length(quote) <= 2000),
  quote_rects jsonb
                check (quote_rects is null
                       or octet_length(quote_rects::text) <= 16384),
  label       text
                check (label is null or char_length(label) <= 120),
  -- About 36 loudness levels (0 to 100) so a list can show the shape of the
  -- recording without downloading it.
  waveform    integer[] not null default '{}'
                check (cardinality(waveform) <= 120),
  audio_path  text not null,
  duration_ms integer not null
                check (duration_ms > 0 and duration_ms <= 310000),
  size_bytes  integer not null
                check (size_bytes > 0 and size_bytes <= 10485760),
  created_at  timestamptz not null default now()
);

create index if not exists voice_notes_user_book_idx
  on public.voice_notes (user_id, book_id, page);

-- For a table made by an earlier version of this file: let a pin sit outside
-- the page (see the comment on anchor_x above).
alter table public.voice_notes
  drop constraint if exists voice_notes_anchor_x_check;
alter table public.voice_notes
  drop constraint if exists voice_notes_anchor_y_check;
alter table public.voice_notes
  add constraint voice_notes_anchor_x_check check (anchor_x between -2 and 3);
alter table public.voice_notes
  add constraint voice_notes_anchor_y_check check (anchor_y between -2 and 3);


-- ---------------------------------------------------------------------
-- 2. A cap on how many notes one reader keeps in one book, so storage
--    cannot be filled by accident.
-- ---------------------------------------------------------------------
create or replace function public.voice_notes_limit()
returns trigger
language plpgsql
as $$
begin
  if (select count(*) from public.voice_notes
       where user_id = new.user_id and book_id = new.book_id) >= 200 then
    raise exception 'Too many voice notes in this book'
      using errcode = '23514';
  end if;
  return new;
end;
$$;

drop trigger if exists voice_notes_limit on public.voice_notes;
create trigger voice_notes_limit
  before insert on public.voice_notes
  for each row execute function public.voice_notes_limit();


-- ---------------------------------------------------------------------
-- 3. Row Level Security
-- A reader sees and changes only their own rows, and adds one only for a
-- book they are allowed to read.
-- ---------------------------------------------------------------------
alter table public.voice_notes enable row level security;

drop policy if exists voice_notes_select on public.voice_notes;
drop policy if exists voice_notes_insert on public.voice_notes;
drop policy if exists voice_notes_delete on public.voice_notes;

create policy voice_notes_select on public.voice_notes
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy voice_notes_insert on public.voice_notes
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.books b where b.id = book_id)
    and audio_path = user_id::text || '/' || book_id::text || '/' || id::text || '.m4a'
  );

create policy voice_notes_delete on public.voice_notes
  for delete to authenticated
  using (user_id = (select auth.uid()));

-- Moving a pin: a reader may change where their own note's pin sits (and its
-- label), and nothing else about it.
drop policy if exists voice_notes_update on public.voice_notes;

create policy voice_notes_update on public.voice_notes
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

revoke update on public.voice_notes from authenticated;
grant update (anchor_x, anchor_y, label) on public.voice_notes to authenticated;


-- ---------------------------------------------------------------------
-- 4. Storage bucket "voice-notes" (private)
-- 10485760 bytes = 10 MB. Only audio is accepted.
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'voice-notes', 'voice-notes', false, 10485760,
  array['audio/mp4', 'audio/x-m4a', 'audio/m4a', 'audio/aac']
)
on conflict (id) do update
  set public             = false,
      file_size_limit    = 10485760,
      allowed_mime_types = array['audio/mp4', 'audio/x-m4a', 'audio/m4a', 'audio/aac'];


-- ---------------------------------------------------------------------
-- 5. Storage policies on storage.objects
-- File path is "{user id}/{book id}/{note id}.m4a": the first folder is the
-- reader, the second the book.
-- ---------------------------------------------------------------------
drop policy if exists voice_files_insert on storage.objects;
drop policy if exists voice_files_select on storage.objects;
drop policy if exists voice_files_delete on storage.objects;

-- Upload: into your own folder, for a book you can read.
create policy voice_files_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'voice-notes'
    and (storage.foldername(name))[1] = (select auth.uid())::text
    and exists (
      select 1 from public.books b
       where b.id::text = (storage.foldername(name))[2]
    )
  );

-- Hear: your own recordings only.
create policy voice_files_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'voice-notes'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

-- Delete: your own recordings only.
create policy voice_files_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'voice-notes'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
