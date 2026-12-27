-- =====================================================================
-- InkLeaf: AI chat (chat threads and messages)
--
-- Run this whole file once in the Supabase dashboard:
--   SQL Editor -> New query -> paste -> Run.
-- It is safe to run again: every statement is idempotent.
--
-- Requires, already run:
--   add_classic_book.sql   (public.books and its policies)
--
-- A reader's chats are always their own, even for a classic that every
-- reader can open, so one reader never sees another's.
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. Tables
-- Deleting a book or an account removes its chats and their messages.
-- ---------------------------------------------------------------------
create table if not exists public.chat_threads (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users (id) on delete cascade,
  book_id    uuid not null references public.books (id) on delete cascade,
  title      text not null default 'New chat'
               check (char_length(title) between 1 and 120),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists chat_threads_user_book_idx
  on public.chat_threads (user_id, book_id, updated_at desc);

create table if not exists public.chat_messages (
  id         uuid primary key default gen_random_uuid(),
  thread_id  uuid not null references public.chat_threads (id) on delete cascade,
  role       text not null check (role in ('user', 'assistant')),
  content    text not null check (char_length(content) between 1 and 30000),
  page_refs  integer[] not null default '{}',
  created_at timestamptz not null default now()
);

create index if not exists chat_messages_thread_idx
  on public.chat_messages (thread_id, created_at);


-- ---------------------------------------------------------------------
-- 2. Row Level Security
-- A reader sees and changes only their own threads, and starts one only on
-- a book they are allowed to read (the EXISTS check runs under the books
-- policies, so someone else's private book never passes). Messages are
-- reached only through the reader's own threads.
-- ---------------------------------------------------------------------
alter table public.chat_threads  enable row level security;
alter table public.chat_messages enable row level security;

drop policy if exists chat_threads_select  on public.chat_threads;
drop policy if exists chat_threads_insert  on public.chat_threads;
drop policy if exists chat_threads_update  on public.chat_threads;
drop policy if exists chat_threads_delete  on public.chat_threads;
drop policy if exists chat_messages_select on public.chat_messages;
drop policy if exists chat_messages_insert on public.chat_messages;

create policy chat_threads_select on public.chat_threads
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy chat_threads_insert on public.chat_threads
  for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and exists (select 1 from public.books b where b.id = book_id)
  );

create policy chat_threads_update on public.chat_threads
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

create policy chat_threads_delete on public.chat_threads
  for delete to authenticated
  using (user_id = (select auth.uid()));

create policy chat_messages_select on public.chat_messages
  for select to authenticated
  using (exists (
    select 1 from public.chat_threads t
    where t.id = thread_id and t.user_id = (select auth.uid())
  ));

create policy chat_messages_insert on public.chat_messages
  for insert to authenticated
  with check (exists (
    select 1 from public.chat_threads t
    where t.id = thread_id and t.user_id = (select auth.uid())
  ));
