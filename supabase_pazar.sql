-- Macera RPG: Pazar (oyuncular arası alım-satım).
-- Supabase → SQL Editor → New query → bu dosyanın tamamını yapıştır → Run.
-- (supabase.sql ve supabase_ban.sql daha önce çalıştırılmış olmalı.)

create table if not exists public.market (
  id bigserial primary key,
  seller_id uuid not null references auth.users(id) on delete cascade,
  seller text not null,
  item jsonb not null,
  price integer not null check (price between 1 and 10000000),
  status text not null default 'open' check (status in ('open', 'sold', 'cancelled')),
  buyer text,
  claimed boolean not null default false,
  created_at timestamptz not null default now(),
  sold_at timestamptz
);
create index if not exists market_open_idx on public.market (status, created_at desc);
create index if not exists market_seller_idx on public.market (seller_id, status);
alter table public.market enable row level security;

-- Herkes açık ilanları görür; kendi ilanlarını (satılmış/iptal) da görür. GM hepsini görür.
-- Doğrudan ekleme/değiştirme/silme yok: hepsi aşağıdaki güvenli fonksiyonlarla yapılır.
drop policy if exists "pazar okuma" on public.market;
create policy "pazar okuma" on public.market for select to authenticated
  using (status = 'open' or seller_id = auth.uid() or public.is_gm());

create or replace function public.market_banned() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.bans b where b.username = public.my_name())
$$;

-- İlan ver: en fazla 10 açık ilan. Döner: ilan numarası.
create or replace function public.market_list(p_item jsonb, p_price integer) returns bigint
language plpgsql security definer set search_path = public as $$
declare new_id bigint;
begin
  if auth.uid() is null then raise exception 'giris yok'; end if;
  if public.market_banned() then raise exception 'banli'; end if;
  if p_price < 1 or p_price > 10000000 then raise exception 'fiyat'; end if;
  if (select count(*) from public.market where seller_id = auth.uid() and status = 'open') >= 10 then
    raise exception 'ilan siniri';
  end if;
  insert into public.market (seller_id, seller, item, price)
    values (auth.uid(), public.my_name(), p_item, p_price) returning id into new_id;
  return new_id;
end $$;

-- Satın al: ilan hâlâ açıksa satıldı yapar ve eşyayı döner; değilse null.
create or replace function public.market_buy(p_id bigint) returns jsonb
language plpgsql security definer set search_path = public as $$
declare it jsonb;
begin
  if auth.uid() is null or public.market_banned() then return null; end if;
  update public.market set status = 'sold', buyer = public.my_name(), sold_at = now()
    where id = p_id and status = 'open' and seller_id <> auth.uid()
    returning item into it;
  return it;
end $$;

-- İlanı geri çek: kendi açık ilanınsa eşyayı döner; değilse null.
create or replace function public.market_cancel(p_id bigint) returns jsonb
language plpgsql security definer set search_path = public as $$
declare it jsonb;
begin
  update public.market set status = 'cancelled'
    where id = p_id and status = 'open' and seller_id = auth.uid()
    returning item into it;
  return it;
end $$;

-- Satılan eşyaların altınını al. Döner: toplam altın (bir kez verilir).
create or replace function public.market_claim() returns integer
language plpgsql security definer set search_path = public as $$
declare total integer;
begin
  with c as (
    update public.market set claimed = true
      where seller_id = auth.uid() and status = 'sold' and not claimed
      returning price
  ) select coalesce(sum(price), 0) into total from c;
  return total;
end $$;

revoke all on function public.market_banned() from public, anon;
revoke all on function public.market_list(jsonb, integer) from public, anon;
revoke all on function public.market_buy(bigint) from public, anon;
revoke all on function public.market_cancel(bigint) from public, anon;
revoke all on function public.market_claim() from public, anon;
grant execute on function public.market_banned() to authenticated;
grant execute on function public.market_list(jsonb, integer) to authenticated;
grant execute on function public.market_buy(bigint) to authenticated;
grant execute on function public.market_cancel(bigint) to authenticated;
grant execute on function public.market_claim() to authenticated;
