-- Macera RPG online kayıt tablosu.
-- Supabase → SQL Editor → New query → bu dosyanın tamamını yapıştır → Run.

create table if not exists public.saves (
  user_id uuid primary key references auth.users(id) on delete cascade,
  username text,
  data text not null,
  updated_at timestamptz not null default now()
);

-- Satır güvenliği: herkes yalnızca kendi kaydını okuyup yazabilir.
alter table public.saves enable row level security;

drop policy if exists "kendi kaydini okur" on public.saves;
drop policy if exists "kendi kaydini ekler" on public.saves;
drop policy if exists "kendi kaydini gunceller" on public.saves;
create policy "kendi kaydini okur" on public.saves for select using (auth.uid() = user_id);
create policy "kendi kaydini ekler" on public.saves for insert with check (auth.uid() = user_id);
create policy "kendi kaydini gunceller" on public.saves for update using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Oyuncunun kendi hesabını (ve kaydını) silmesi için.
create or replace function public.delete_me() returns void
language sql security definer set search_path = public
as $$
  delete from auth.users where id = auth.uid();
$$;
revoke all on function public.delete_me() from public, anon;
grant execute on function public.delete_me() to authenticated;
