-- Archangel Ultra Angelic — Core Supabase Schema
-- Run this in your Supabase SQL Editor to enable optional cloud sync.

create table if not exists profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  role text not null default 'admin',
  created_at timestamptz not null default now()
);

create table if not exists chat_threads (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  title text not null default 'New Chat',
  mode text not null default 'general',
  pinned boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists chat_messages (
  id uuid primary key default gen_random_uuid(),
  thread_id uuid not null references chat_threads(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('user', 'assistant')),
  content text not null,
  created_at timestamptz not null default now()
);

create table if not exists workforce_members (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  full_name text not null,
  role_title text not null default 'Team Member',
  status text not null default 'available',
  skills text not null default '',
  notes text not null default '',
  created_at timestamptz not null default now()
);

create table if not exists workforce_tasks (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  assignee_id uuid references workforce_members(id) on delete set null,
  title text not null,
  description text not null default '',
  priority text not null default 'medium',
  status text not null default 'queued',
  due_date date,
  created_at timestamptz not null default now()
);

create table if not exists workforce_shifts (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  member_id uuid not null references workforce_members(id) on delete cascade,
  shift_date date not null,
  start_time text not null,
  end_time text not null,
  clock_in_at timestamptz,
  clock_out_at timestamptz,
  status text not null default 'scheduled',
  notes text not null default '',
  created_at timestamptz not null default now()
);

-- Enable Row Level Security on every table
alter table profiles enable row level security;
alter table chat_threads enable row level security;
alter table chat_messages enable row level security;
alter table workforce_members enable row level security;
alter table workforce_tasks enable row level security;
alter table workforce_shifts enable row level security;

create policy "users_own_profiles" on profiles for all using (auth.uid() = id);
create policy "users_own_threads" on chat_threads for all using (auth.uid() = user_id);
create policy "users_own_messages" on chat_messages for all using (auth.uid() = user_id);
create policy "users_own_members" on workforce_members for all using (auth.uid() = owner_id);
create policy "users_own_tasks" on workforce_tasks for all using (auth.uid() = owner_id);
create policy "users_own_shifts" on workforce_shifts for all using (auth.uid() = owner_id);
