-- HISAB database schema for Supabase
-- Run in Supabase SQL Editor. Then promote the first user to admin manually.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  role text not null default 'petugas' check (role in ('admin','petugas')),
  created_at timestamptz not null default now()
);

create table if not exists public.ledgers (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  currency text not null default 'YR',
  created_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now()
);

create table if not exists public.ledger_members (
  ledger_id uuid not null references public.ledgers(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  role text not null default 'petugas' check (role in ('manager','petugas')),
  created_at timestamptz not null default now(),
  primary key (ledger_id,user_id)
);

create table if not exists public.transactions (
  id uuid primary key default gen_random_uuid(),
  ledger_id uuid not null references public.ledgers(id) on delete cascade,
  type text not null check (type in ('income','expense')),
  transaction_date date not null,
  description text not null,
  invoice text,
  amount numeric(16,2) not null check (amount > 0),
  created_by uuid not null references public.profiles(id),
  created_at timestamptz not null default now()
);
create index if not exists transactions_ledger_date_idx
  on public.transactions(ledger_id,transaction_date,created_at);

-- Create a profile automatically for each newly registered auth user.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles(id,display_name,role)
  values(new.id,coalesce(new.raw_user_meta_data->>'display_name','Petugas'),'petugas')
  on conflict (id) do nothing;
  return new;
end; $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.is_hisab_admin()
returns boolean language sql stable security definer set search_path = public as $$
  select exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin');
$$;

create or replace function public.is_ledger_member(target uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select public.is_hisab_admin() or exists(
    select 1 from public.ledger_members m where m.ledger_id=target and m.user_id=auth.uid()
  );
$$;

alter table public.profiles enable row level security;
alter table public.ledgers enable row level security;
alter table public.ledger_members enable row level security;
alter table public.transactions enable row level security;

drop policy if exists "profile read self or admin" on public.profiles;
create policy "profile read self or admin" on public.profiles for select
using (id=auth.uid() or public.is_hisab_admin());
drop policy if exists "admin update profiles" on public.profiles;
create policy "admin update profiles" on public.profiles for update
using (public.is_hisab_admin()) with check (public.is_hisab_admin());

drop policy if exists "members read ledgers" on public.ledgers;
create policy "members read ledgers" on public.ledgers for select
using (public.is_ledger_member(id));
drop policy if exists "admin create ledgers" on public.ledgers;
create policy "admin create ledgers" on public.ledgers for insert
with check (public.is_hisab_admin() and created_by=auth.uid());
drop policy if exists "admin update ledgers" on public.ledgers;
create policy "admin update ledgers" on public.ledgers for update
using (public.is_hisab_admin()) with check (public.is_hisab_admin());
drop policy if exists "admin delete ledgers" on public.ledgers;
create policy "admin delete ledgers" on public.ledgers for delete
using (public.is_hisab_admin());

drop policy if exists "members read membership" on public.ledger_members;
create policy "members read membership" on public.ledger_members for select
using (user_id=auth.uid() or public.is_hisab_admin());
drop policy if exists "admin manage membership" on public.ledger_members;
create policy "admin manage membership" on public.ledger_members for all
using (public.is_hisab_admin()) with check (public.is_hisab_admin());
-- A ledger creator/admin can add themselves as manager after creating the ledger.
drop policy if exists "admin insert membership" on public.ledger_members;
create policy "admin insert membership" on public.ledger_members for insert
with check (public.is_hisab_admin());

drop policy if exists "members read transactions" on public.transactions;
create policy "members read transactions" on public.transactions for select
using (public.is_ledger_member(ledger_id));
drop policy if exists "members insert transactions" on public.transactions;
create policy "members insert transactions" on public.transactions for insert
with check (public.is_ledger_member(ledger_id) and created_by=auth.uid());
drop policy if exists "admin update transactions" on public.transactions;
create policy "admin update transactions" on public.transactions for update
using (public.is_hisab_admin()) with check (public.is_hisab_admin());
drop policy if exists "admin delete transactions" on public.transactions;
create policy "admin delete transactions" on public.transactions for delete
using (public.is_hisab_admin());

-- After creating your first account in Supabase Authentication, run:
-- update public.profiles set role='admin', display_name='Administrator'
-- where id=(select id from auth.users where email='YOUR_ADMIN_EMAIL');
-- Admin can then create ledgers and assign users in ledger_members.
