-- Macera RPG: GM ban (yasaklama) sistemi.
-- Supabase → SQL Editor → New query → bu dosyanın tamamını yapıştır → Run.
-- (supabase.sql daha önce çalıştırılmış olmalı.)

create table if not exists public.bans (
  username text primary key,
  reason text,
  banned_by text,
  created_at timestamptz not null default now()
);
alter table public.bans enable row level security;

-- Giriş yapan kişi GM mi? / Giriş yapanın kullanıcı adı
create or replace function public.is_gm() returns boolean
language sql stable as $$
  select coalesce(auth.jwt() ->> 'email', '') = 'gamemaster1@oyuncu.macerarpg.app'
$$;
create or replace function public.my_name() returns text
language sql stable as $$
  select split_part(coalesce(auth.jwt() ->> 'email', ''), '@', 1)
$$;

drop policy if exists "ban okuma" on public.bans;
drop policy if exists "gm ban ekler" on public.bans;
drop policy if exists "gm ban gunceller" on public.bans;
drop policy if exists "gm ban siler" on public.bans;
-- oyuncu sadece kendi banını görür; GM hepsini görür
create policy "ban okuma" on public.bans for select using (public.is_gm() or username = public.my_name());
-- sadece GM banlar / ban kaldırır; GM kendini banlayamaz
create policy "gm ban ekler" on public.bans for insert with check (public.is_gm() and username <> 'gamemaster1');
create policy "gm ban gunceller" on public.bans for update using (public.is_gm()) with check (public.is_gm() and username <> 'gamemaster1');
create policy "gm ban siler" on public.bans for delete using (public.is_gm());

-- GM oyuncu listesini (kullanıcı adları) görebilir
drop policy if exists "gm kayitlari okur" on public.saves;
create policy "gm kayitlari okur" on public.saves for select using (public.is_gm());

-- banlı oyuncu buluta kayıt yapamaz
drop policy if exists "kendi kaydini ekler" on public.saves;
drop policy if exists "kendi kaydini gunceller" on public.saves;
create policy "kendi kaydini ekler" on public.saves for insert with check (
  auth.uid() = user_id and not exists (select 1 from public.bans b where b.username = public.my_name()));
create policy "kendi kaydini gunceller" on public.saves for update using (auth.uid() = user_id) with check (
  auth.uid() = user_id and not exists (select 1 from public.bans b where b.username = public.my_name()));
