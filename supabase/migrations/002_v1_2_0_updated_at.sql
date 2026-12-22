-- v1.2.0: track last update time on synced rows so Cloud Sync can merge changes safely.
alter table public.aua_workforce_members add column if not exists updated_at timestamptz not null default now();
alter table public.aua_workforce_tasks add column if not exists updated_at timestamptz not null default now();
alter table public.aua_workforce_shifts add column if not exists updated_at timestamptz not null default now();
alter table public.aua_chat_messages add column if not exists updated_at timestamptz not null default now();
