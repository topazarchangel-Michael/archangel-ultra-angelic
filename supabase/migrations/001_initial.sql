-- Archangel Ultra Angelic v1.1.0 — cloud tables (prefixed aua_ to avoid colliding with existing tables such as public.profiles)
-- Safe to re-run: only creates objects if missing; never drops or alters other tables.

create table if not exists public.aua_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  role text not null default 'admin',
  created_at timestamptz not null default now()
);

create table if not exists public.aua_chat_threads (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null default 'New Chat',
  mode text not null default 'general',
  pinned boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.aua_chat_messages (
  id uuid primary key default gen_random_uuid(),
  thread_id uuid not null references public.aua_chat_threads(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('user', 'assistant')),
  content text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.aua_workforce_members (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  full_name text not null,
  role_title text not null default 'Team Member',
  status text not null default 'available' check (status in ('available', 'on_shift', 'off_duty')),
  skills text not null default '',
  notes text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists public.aua_workforce_tasks (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  assignee_id uuid references public.aua_workforce_members(id) on delete set null,
  title text not null,
  description text not null default '',
  priority text not null default 'medium' check (priority in ('low', 'medium', 'high', 'urgent')),
  status text not null default 'queued' check (status in ('queued', 'in_progress', 'completed')),
  due_date date,
  created_at timestamptz not null default now()
);

create table if not exists public.aua_workforce_shifts (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  member_id uuid not null references public.aua_workforce_members(id) on delete cascade,
  shift_date date not null,
  start_time text not null,
  end_time text not null,
  clock_in_at timestamptz,
  clock_out_at timestamptz,
  status text not null default 'scheduled' check (status in ('scheduled', 'active', 'completed')),
  notes text not null default '',
  created_at timestamptz not null default now()
);

-- Indexes on foreign keys / ownership columns (performance advisor friendly)
create index if not exists aua_chat_threads_user_id_idx on public.aua_chat_threads (user_id);
create index if not exists aua_chat_messages_thread_id_idx on public.aua_chat_messages (thread_id);
create index if not exists aua_chat_messages_user_id_idx on public.aua_chat_messages (user_id);
create index if not exists aua_workforce_members_owner_id_idx on public.aua_workforce_members (owner_id);
create index if not exists aua_workforce_tasks_owner_id_idx on public.aua_workforce_tasks (owner_id);
create index if not exists aua_workforce_tasks_assignee_id_idx on public.aua_workforce_tasks (assignee_id);
create index if not exists aua_workforce_shifts_owner_id_idx on public.aua_workforce_shifts (owner_id);
create index if not exists aua_workforce_shifts_member_id_idx on public.aua_workforce_shifts (member_id);

-- Row Level Security
alter table public.aua_profiles enable row level security;
alter table public.aua_chat_threads enable row level security;
alter table public.aua_chat_messages enable row level security;
alter table public.aua_workforce_members enable row level security;
alter table public.aua_workforce_tasks enable row level security;
alter table public.aua_workforce_shifts enable row level security;

-- Owner-only policies: signed-in users only, and only their own rows (USING + WITH CHECK)
drop policy if exists "aua_profiles_select_own" on public.aua_profiles;
drop policy if exists "aua_profiles_insert_own" on public.aua_profiles;
drop policy if exists "aua_profiles_update_own" on public.aua_profiles;
drop policy if exists "aua_profiles_delete_own" on public.aua_profiles;
create policy "aua_profiles_select_own" on public.aua_profiles for select to authenticated using ((select auth.uid()) = id);
create policy "aua_profiles_insert_own" on public.aua_profiles for insert to authenticated with check ((select auth.uid()) = id);
create policy "aua_profiles_update_own" on public.aua_profiles for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);
create policy "aua_profiles_delete_own" on public.aua_profiles for delete to authenticated using ((select auth.uid()) = id);

drop policy if exists "aua_chat_threads_select_own" on public.aua_chat_threads;
drop policy if exists "aua_chat_threads_insert_own" on public.aua_chat_threads;
drop policy if exists "aua_chat_threads_update_own" on public.aua_chat_threads;
drop policy if exists "aua_chat_threads_delete_own" on public.aua_chat_threads;
create policy "aua_chat_threads_select_own" on public.aua_chat_threads for select to authenticated using ((select auth.uid()) = user_id);
create policy "aua_chat_threads_insert_own" on public.aua_chat_threads for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "aua_chat_threads_update_own" on public.aua_chat_threads for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "aua_chat_threads_delete_own" on public.aua_chat_threads for delete to authenticated using ((select auth.uid()) = user_id);

drop policy if exists "aua_chat_messages_select_own" on public.aua_chat_messages;
drop policy if exists "aua_chat_messages_insert_own" on public.aua_chat_messages;
drop policy if exists "aua_chat_messages_update_own" on public.aua_chat_messages;
drop policy if exists "aua_chat_messages_delete_own" on public.aua_chat_messages;
create policy "aua_chat_messages_select_own" on public.aua_chat_messages for select to authenticated using ((select auth.uid()) = user_id);
create policy "aua_chat_messages_insert_own" on public.aua_chat_messages for insert to authenticated with check ((select auth.uid()) = user_id);
create policy "aua_chat_messages_update_own" on public.aua_chat_messages for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "aua_chat_messages_delete_own" on public.aua_chat_messages for delete to authenticated using ((select auth.uid()) = user_id);

drop policy if exists "aua_workforce_members_select_own" on public.aua_workforce_members;
drop policy if exists "aua_workforce_members_insert_own" on public.aua_workforce_members;
drop policy if exists "aua_workforce_members_update_own" on public.aua_workforce_members;
drop policy if exists "aua_workforce_members_delete_own" on public.aua_workforce_members;
create policy "aua_workforce_members_select_own" on public.aua_workforce_members for select to authenticated using ((select auth.uid()) = owner_id);
create policy "aua_workforce_members_insert_own" on public.aua_workforce_members for insert to authenticated with check ((select auth.uid()) = owner_id);
create policy "aua_workforce_members_update_own" on public.aua_workforce_members for update to authenticated using ((select auth.uid()) = owner_id) with check ((select auth.uid()) = owner_id);
create policy "aua_workforce_members_delete_own" on public.aua_workforce_members for delete to authenticated using ((select auth.uid()) = owner_id);

drop policy if exists "aua_workforce_tasks_select_own" on public.aua_workforce_tasks;
drop policy if exists "aua_workforce_tasks_insert_own" on public.aua_workforce_tasks;
drop policy if exists "aua_workforce_tasks_update_own" on public.aua_workforce_tasks;
drop policy if exists "aua_workforce_tasks_delete_own" on public.aua_workforce_tasks;
create policy "aua_workforce_tasks_select_own" on public.aua_workforce_tasks for select to authenticated using ((select auth.uid()) = owner_id);
create policy "aua_workforce_tasks_insert_own" on public.aua_workforce_tasks for insert to authenticated with check ((select auth.uid()) = owner_id);
create policy "aua_workforce_tasks_update_own" on public.aua_workforce_tasks for update to authenticated using ((select auth.uid()) = owner_id) with check ((select auth.uid()) = owner_id);
create policy "aua_workforce_tasks_delete_own" on public.aua_workforce_tasks for delete to authenticated using ((select auth.uid()) = owner_id);

drop policy if exists "aua_workforce_shifts_select_own" on public.aua_workforce_shifts;
drop policy if exists "aua_workforce_shifts_insert_own" on public.aua_workforce_shifts;
drop policy if exists "aua_workforce_shifts_update_own" on public.aua_workforce_shifts;
drop policy if exists "aua_workforce_shifts_delete_own" on public.aua_workforce_shifts;
create policy "aua_workforce_shifts_select_own" on public.aua_workforce_shifts for select to authenticated using ((select auth.uid()) = owner_id);
create policy "aua_workforce_shifts_insert_own" on public.aua_workforce_shifts for insert to authenticated with check ((select auth.uid()) = owner_id);
create policy "aua_workforce_shifts_update_own" on public.aua_workforce_shifts for update to authenticated using ((select auth.uid()) = owner_id) with check ((select auth.uid()) = owner_id);
create policy "aua_workforce_shifts_delete_own" on public.aua_workforce_shifts for delete to authenticated using ((select auth.uid()) = owner_id);

-- Messages must also belong to a thread owned by the same user
drop policy if exists "aua_chat_messages_insert_own" on public.aua_chat_messages;
create policy "aua_chat_messages_insert_own" on public.aua_chat_messages for insert to authenticated
  with check ((select auth.uid()) = user_id and exists (select 1 from public.aua_chat_threads th where th.id = thread_id and th.user_id = (select auth.uid())));

-- v1.1.0 hardening: this project has anonymous sign-ins enabled, and anonymous users carry the
-- 'authenticated' role. Restrict every aua_ policy to permanent (non-anonymous) signed-in users.
-- v1.1.0 hardening: this project has anonymous sign-ins enabled, and anonymous users carry the
-- 'authenticated' role. Restrict every aua_ policy to permanent (non-anonymous) signed-in users.

drop policy if exists "aua_profiles_select_own" on public.aua_profiles;
drop policy if exists "aua_profiles_insert_own" on public.aua_profiles;
drop policy if exists "aua_profiles_update_own" on public.aua_profiles;
drop policy if exists "aua_profiles_delete_own" on public.aua_profiles;
create policy "aua_profiles_select_own" on public.aua_profiles for select to authenticated using ((select auth.uid()) = id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_profiles_insert_own" on public.aua_profiles for insert to authenticated with check ((select auth.uid()) = id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_profiles_update_own" on public.aua_profiles for update to authenticated using ((select auth.uid()) = id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false) with check ((select auth.uid()) = id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_profiles_delete_own" on public.aua_profiles for delete to authenticated using ((select auth.uid()) = id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);

drop policy if exists "aua_chat_threads_select_own" on public.aua_chat_threads;
drop policy if exists "aua_chat_threads_insert_own" on public.aua_chat_threads;
drop policy if exists "aua_chat_threads_update_own" on public.aua_chat_threads;
drop policy if exists "aua_chat_threads_delete_own" on public.aua_chat_threads;
create policy "aua_chat_threads_select_own" on public.aua_chat_threads for select to authenticated using ((select auth.uid()) = user_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_chat_threads_insert_own" on public.aua_chat_threads for insert to authenticated with check ((select auth.uid()) = user_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_chat_threads_update_own" on public.aua_chat_threads for update to authenticated using ((select auth.uid()) = user_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false) with check ((select auth.uid()) = user_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_chat_threads_delete_own" on public.aua_chat_threads for delete to authenticated using ((select auth.uid()) = user_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);

drop policy if exists "aua_chat_messages_select_own" on public.aua_chat_messages;
drop policy if exists "aua_chat_messages_insert_own" on public.aua_chat_messages;
drop policy if exists "aua_chat_messages_update_own" on public.aua_chat_messages;
drop policy if exists "aua_chat_messages_delete_own" on public.aua_chat_messages;
create policy "aua_chat_messages_select_own" on public.aua_chat_messages for select to authenticated using ((select auth.uid()) = user_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_chat_messages_insert_own" on public.aua_chat_messages for insert to authenticated with check ((select auth.uid()) = user_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_chat_messages_update_own" on public.aua_chat_messages for update to authenticated using ((select auth.uid()) = user_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false) with check ((select auth.uid()) = user_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_chat_messages_delete_own" on public.aua_chat_messages for delete to authenticated using ((select auth.uid()) = user_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);

drop policy if exists "aua_workforce_members_select_own" on public.aua_workforce_members;
drop policy if exists "aua_workforce_members_insert_own" on public.aua_workforce_members;
drop policy if exists "aua_workforce_members_update_own" on public.aua_workforce_members;
drop policy if exists "aua_workforce_members_delete_own" on public.aua_workforce_members;
create policy "aua_workforce_members_select_own" on public.aua_workforce_members for select to authenticated using ((select auth.uid()) = owner_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_workforce_members_insert_own" on public.aua_workforce_members for insert to authenticated with check ((select auth.uid()) = owner_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_workforce_members_update_own" on public.aua_workforce_members for update to authenticated using ((select auth.uid()) = owner_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false) with check ((select auth.uid()) = owner_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_workforce_members_delete_own" on public.aua_workforce_members for delete to authenticated using ((select auth.uid()) = owner_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);

drop policy if exists "aua_workforce_tasks_select_own" on public.aua_workforce_tasks;
drop policy if exists "aua_workforce_tasks_insert_own" on public.aua_workforce_tasks;
drop policy if exists "aua_workforce_tasks_update_own" on public.aua_workforce_tasks;
drop policy if exists "aua_workforce_tasks_delete_own" on public.aua_workforce_tasks;
create policy "aua_workforce_tasks_select_own" on public.aua_workforce_tasks for select to authenticated using ((select auth.uid()) = owner_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_workforce_tasks_insert_own" on public.aua_workforce_tasks for insert to authenticated with check ((select auth.uid()) = owner_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_workforce_tasks_update_own" on public.aua_workforce_tasks for update to authenticated using ((select auth.uid()) = owner_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false) with check ((select auth.uid()) = owner_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_workforce_tasks_delete_own" on public.aua_workforce_tasks for delete to authenticated using ((select auth.uid()) = owner_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);

drop policy if exists "aua_workforce_shifts_select_own" on public.aua_workforce_shifts;
drop policy if exists "aua_workforce_shifts_insert_own" on public.aua_workforce_shifts;
drop policy if exists "aua_workforce_shifts_update_own" on public.aua_workforce_shifts;
drop policy if exists "aua_workforce_shifts_delete_own" on public.aua_workforce_shifts;
create policy "aua_workforce_shifts_select_own" on public.aua_workforce_shifts for select to authenticated using ((select auth.uid()) = owner_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_workforce_shifts_insert_own" on public.aua_workforce_shifts for insert to authenticated with check ((select auth.uid()) = owner_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_workforce_shifts_update_own" on public.aua_workforce_shifts for update to authenticated using ((select auth.uid()) = owner_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false) with check ((select auth.uid()) = owner_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);
create policy "aua_workforce_shifts_delete_own" on public.aua_workforce_shifts for delete to authenticated using ((select auth.uid()) = owner_id and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false);

drop policy if exists "aua_chat_messages_insert_own" on public.aua_chat_messages;
create policy "aua_chat_messages_insert_own" on public.aua_chat_messages for insert to authenticated
  with check (
    (select auth.uid()) = user_id
    and coalesce(((select auth.jwt()) ->> 'is_anonymous')::boolean, false) = false
    and exists (select 1 from public.aua_chat_threads th where th.id = thread_id and th.user_id = (select auth.uid()))
  );

