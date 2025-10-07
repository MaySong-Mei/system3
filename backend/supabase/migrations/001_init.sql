-- Enable required extensions
create extension if not exists pgcrypto;
create extension if not exists "uuid-ossp";

-- Profiles table (optional extension of auth.users)
create table if not exists public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  created_at timestamptz default now()
);

-- Projects table
create table if not exists public.projects (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  color text,
  archived boolean default false,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- Budgets table: time goal in seconds for a period
create table if not exists public.budgets (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  project_id uuid not null references public.projects(id) on delete cascade,
  period text not null check (period in ('daily','weekly','monthly','custom')),
  seconds_goal integer not null check (seconds_goal >= 0),
  start_date date,
  end_date date,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- Sessions table: tracked time
create table if not exists public.sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  project_id uuid not null references public.projects(id) on delete cascade,
  start_at timestamptz not null,
  end_at timestamptz,
  duration_sec integer,
  note text,
  source text default 'app',
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- Tags table
create table if not exists public.tags (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  created_at timestamptz default now(),
  unique(user_id, name)
);

-- Session-Tags bridge table
create table if not exists public.session_tags (
  session_id uuid references public.sessions(id) on delete cascade,
  tag_id uuid references public.tags(id) on delete cascade,
  primary key (session_id, tag_id)
);

-- Sync log table (for idempotency and debugging)
create table if not exists public.sync_log (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  client_op_id text not null,
  operation text not null,
  entity text not null,
  entity_id uuid,
  status text not null default 'ok',
  client_ts timestamptz,
  server_ts timestamptz default now(),
  unique (user_id, client_op_id)
);

-- Create indexes for performance
create index if not exists idx_sessions_user_start on public.sessions(user_id, start_at);
create index if not exists idx_budgets_user_project on public.budgets(user_id, project_id, start_date, end_date);
create index if not exists idx_projects_user on public.projects(user_id);
create index if not exists idx_tags_user on public.tags(user_id);

-- Trigger function: set updated_at timestamp
create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

-- Apply updated_at trigger to projects
drop trigger if exists trg_projects_updated on public.projects;
create trigger trg_projects_updated
  before update on public.projects
  for each row execute function public.set_updated_at();

-- Apply updated_at trigger to budgets
drop trigger if exists trg_budgets_updated on public.budgets;
create trigger trg_budgets_updated
  before update on public.budgets
  for each row execute function public.set_updated_at();

-- Apply updated_at trigger to sessions
drop trigger if exists trg_sessions_updated on public.sessions;
create trigger trg_sessions_updated
  before update on public.sessions
  for each row execute function public.set_updated_at();

-- Trigger function: auto-calculate session duration when end_at is set
create or replace function public.fill_session_duration()
returns trigger
language plpgsql
as $$
begin
  if new.end_at is not null then
    new.duration_sec := greatest(0, extract(epoch from (new.end_at - new.start_at)))::int;
  end if;
  return new;
end;
$$;

-- Apply duration calculation trigger to sessions
drop trigger if exists trg_sessions_duration on public.sessions;
create trigger trg_sessions_duration
  before insert or update of end_at on public.sessions
  for each row execute function public.fill_session_duration();

-- Enable Row Level Security (RLS)
alter table public.profiles enable row level security;
alter table public.projects enable row level security;
alter table public.budgets enable row level security;
alter table public.sessions enable row level security;
alter table public.tags enable row level security;
alter table public.session_tags enable row level security;
alter table public.sync_log enable row level security;

-- RLS Policies for profiles
create policy p_profiles_rw on public.profiles
  for all using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- RLS Policies for projects
create policy p_projects_rw on public.projects
  for all using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- RLS Policies for budgets
create policy p_budgets_rw on public.budgets
  for all using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- RLS Policies for sessions
create policy p_sessions_rw on public.sessions
  for all using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- RLS Policies for tags
create policy p_tags_rw on public.tags
  for all using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- RLS Policies for session_tags
create policy p_session_tags_rw on public.session_tags
  for all using (
    exists(select 1 from public.sessions s where s.id = session_id and s.user_id = auth.uid())
    and exists(select 1 from public.tags t where t.id = tag_id and t.user_id = auth.uid())
  )
  with check (
    exists(select 1 from public.sessions s where s.id = session_id and s.user_id = auth.uid())
    and exists(select 1 from public.tags t where t.id = tag_id and t.user_id = auth.uid())
  );

-- RLS Policies for sync_log
create policy p_sync_log_rw on public.sync_log
  for all using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- RPC function: compute budget usage in a time window
create or replace function public.compute_budget_usage(
  p_user uuid,
  p_from timestamptz,
  p_to timestamptz
)
returns table(project_id uuid, seconds bigint)
language sql
security definer
set search_path = public
as $$
  select
    s.project_id,
    coalesce(
      sum(
        extract(epoch from (
          least(coalesce(s.end_at, p_to), p_to) - greatest(s.start_at, p_from)
        ))
      ),
      0
    )::bigint
  from public.sessions s
  where s.user_id = p_user
    and coalesce(s.end_at, p_to) > p_from
    and s.start_at < p_to
  group by s.project_id;
$$;

-- Grant execute permissions on RPC function
grant execute on function public.compute_budget_usage(uuid, timestamptz, timestamptz)
  to anon, authenticated;
