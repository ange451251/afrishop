-- AFRISHOP: schema initiale Supabase
-- À exécuter une seule fois dans Supabase > SQL Editor.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  phone text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.stores (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  slug text not null unique,
  description text,
  city text,
  phone text,
  logo_url text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  slug text not null unique,
  icon text,
  created_at timestamptz not null default now()
);

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  store_id uuid not null references public.stores(id) on delete cascade,
  category_id uuid references public.categories(id) on delete set null,
  name text not null,
  slug text not null,
  description text,
  price_xof integer not null check (price_xof >= 0),
  stock integer not null default 0 check (stock >= 0),
  image_url text,
  is_published boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (store_id, slug)
);

create table if not exists public.addresses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  recipient_name text not null,
  phone text not null,
  city text not null,
  district text,
  details text not null,
  is_default boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.orders (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete restrict,
  address_id uuid references public.addresses(id) on delete set null,
  order_number text not null unique default ('AFR-' || upper(substr(replace(gen_random_uuid()::text, '-', ''), 1, 10))),
  status text not null default 'pending' check (status in ('pending','confirmed','shipped','delivered','cancelled')),
  payment_method text check (payment_method in ('orange_money','wave','mtn_money','cash_on_delivery')),
  payment_status text not null default 'unpaid' check (payment_status in ('unpaid','pending','paid','failed','refunded')),
  total_xof integer not null default 0 check (total_xof >= 0),
  created_at timestamptz not null default now()
);

create table if not exists public.order_items (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id uuid references public.products(id) on delete set null,
  product_name text not null,
  quantity integer not null check (quantity > 0),
  unit_price_xof integer not null check (unit_price_xof >= 0)
);

create index if not exists products_store_id_idx on public.products(store_id);
create index if not exists products_category_id_idx on public.products(category_id);
create index if not exists products_published_idx on public.products(is_published);
create index if not exists stores_owner_id_idx on public.stores(owner_id);
create index if not exists orders_user_id_idx on public.orders(user_id);
create index if not exists addresses_user_id_idx on public.addresses(user_id);

alter table public.profiles enable row level security;
alter table public.stores enable row level security;
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.addresses enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;

drop policy if exists "Profiles: read own" on public.profiles;
create policy "Profiles: read own" on public.profiles for select to authenticated using (auth.uid() = id);
drop policy if exists "Profiles: insert own" on public.profiles;
create policy "Profiles: insert own" on public.profiles for insert to authenticated with check (auth.uid() = id);
drop policy if exists "Profiles: update own" on public.profiles;
create policy "Profiles: update own" on public.profiles for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "Stores: public read active" on public.stores;
create policy "Stores: public read active" on public.stores for select using (is_active = true);
drop policy if exists "Stores: owner insert" on public.stores;
create policy "Stores: owner insert" on public.stores for insert to authenticated with check (auth.uid() = owner_id);
drop policy if exists "Stores: owner update" on public.stores;
create policy "Stores: owner update" on public.stores for update to authenticated using (auth.uid() = owner_id) with check (auth.uid() = owner_id);
drop policy if exists "Stores: owner delete" on public.stores;
create policy "Stores: owner delete" on public.stores for delete to authenticated using (auth.uid() = owner_id);

drop policy if exists "Categories: public read" on public.categories;
create policy "Categories: public read" on public.categories for select using (true);

drop policy if exists "Products: public read published" on public.products;
create policy "Products: public read published" on public.products for select using (is_published = true);
drop policy if exists "Products: owner read all" on public.products;
create policy "Products: owner read all" on public.products for select to authenticated using (
  exists (select 1 from public.stores s where s.id = store_id and s.owner_id = auth.uid())
);
drop policy if exists "Products: store owner insert" on public.products;
create policy "Products: store owner insert" on public.products for insert to authenticated with check (
  exists (select 1 from public.stores s where s.id = store_id and s.owner_id = auth.uid())
);
drop policy if exists "Products: store owner update" on public.products;
create policy "Products: store owner update" on public.products for update to authenticated using (
  exists (select 1 from public.stores s where s.id = store_id and s.owner_id = auth.uid())
) with check (
  exists (select 1 from public.stores s where s.id = store_id and s.owner_id = auth.uid())
);
drop policy if exists "Products: store owner delete" on public.products;
create policy "Products: store owner delete" on public.products for delete to authenticated using (
  exists (select 1 from public.stores s where s.id = store_id and s.owner_id = auth.uid())
);

drop policy if exists "Addresses: own access" on public.addresses;
create policy "Addresses: own access" on public.addresses for all to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "Orders: buyer read own" on public.orders;
create policy "Orders: buyer read own" on public.orders for select to authenticated using (auth.uid() = user_id);
drop policy if exists "Orders: buyer create own" on public.orders;
create policy "Orders: buyer create own" on public.orders for insert to authenticated with check (auth.uid() = user_id);

drop policy if exists "Order items: buyer read own" on public.order_items;
create policy "Order items: buyer read own" on public.order_items for select to authenticated using (
  exists (select 1 from public.orders o where o.id = order_id and o.user_id = auth.uid())
);
drop policy if exists "Order items: buyer create own" on public.order_items;
create policy "Order items: buyer create own" on public.order_items for insert to authenticated with check (
  exists (select 1 from public.orders o where o.id = order_id and o.user_id = auth.uid())
);

insert into public.categories (name, slug, icon) values
  ('Mode & accessoires', 'mode-accessoires', '👗'),
  ('Téléphones', 'telephones', '📱'),
  ('Maison', 'maison', '🛋️'),
  ('Beauté', 'beaute', '💄'),
  ('Électronique', 'electronique', '🎧'),
  ('Alimentation', 'alimentation', '🥑')
on conflict (slug) do nothing;
