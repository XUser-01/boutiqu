-- =====================================================================
--  BOUTIQUE — schema.sql
--  À coller dans Supabase > SQL Editor > « Run ».
--  Ce script peut être relancé sans danger (il ne supprime aucune donnée).
--
--  Ce qu'il met en place :
--   1. les tables privées (products, boxes, box_items, settings)
--   2. la sécurité (RLS) : seul le compte connecté (rôle « authenticated »)
--      peut lire/écrire ; le public (rôle « anon ») n'a AUCUN accès direct
--   3. des « vues » publiques qui n'exposent jamais coût, stock ni frais
--   4. les fonctions atomiques : adjust_stock, sell_product, use_box,
--      cancel_sale, save_box
--   5. le bucket (dossier) de photos publiques « photos »
--   6. le journal des ventes (sales) qui nourrit les statistiques
-- =====================================================================


-- ---------------------------------------------------------------------
-- 1. TABLES
-- ---------------------------------------------------------------------
-- Les montants sont en FCFA, en nombres entiers (pas de centimes).

create table if not exists public.products (
  id          uuid primary key default gen_random_uuid(),
  name        text    not null check (char_length(btrim(name)) between 1 and 80),
  category    text    not null default '' check (char_length(category) <= 40),
  color       text    not null default '' check (char_length(color) <= 40),
  description text    not null default '' check (char_length(description) <= 600),
  photo_url   text,
  cost        integer not null default 0 check (cost  between 0 and 100000000),
  price       integer not null default 0 check (price between 0 and 100000000),
  stock       integer not null default 0 check (stock between 0 and 1000000),
  visible     boolean not null default true,
  created_at  timestamptz not null default now()
);

create table if not exists public.boxes (
  id              uuid primary key default gen_random_uuid(),
  name            text    not null check (char_length(btrim(name)) between 1 and 80),
  photo_url       text,
  extra_text      text    not null default '' check (char_length(extra_text) <= 200),
  description     text    not null default '' check (char_length(description) <= 600),
  price           integer not null default 0 check (price           between 0 and 100000000),
  packaging_cost  integer not null default 0 check (packaging_cost  between 0 and 100000000),
  transport_cost  integer not null default 0 check (transport_cost  between 0 and 100000000),
  visible         boolean not null default true,
  created_at      timestamptz not null default now()
);

-- Composition d'une box. On interdit de supprimer un article utilisé dans
-- une box (ON DELETE RESTRICT) : sinon le coût de la box changerait en silence.
-- Pour une base créée avec une ancienne version du script : ajoute les colonnes manquantes.
alter table public.products add column if not exists description text not null default '' check (char_length(description) <= 600);
alter table public.products add column if not exists category text not null default '' check (char_length(category) <= 40);
alter table public.boxes    add column if not exists description text not null default '' check (char_length(description) <= 600);

-- Journal des ventes : une ligne par vente validée dans l'admin.
-- Le nom, le prix et le coût sont recopiés au moment de la vente : les
-- statistiques restent justes même si l'article change ou est supprimé.
create table if not exists public.sales (
  id          uuid primary key default gen_random_uuid(),
  sold_at     timestamptz not null default now(),
  kind        text    not null check (kind in ('product', 'box')),
  product_id  uuid    references public.products(id) on delete set null,
  box_id      uuid    references public.boxes(id)    on delete set null,
  item_name   text    not null,
  qty         integer not null check (qty between 1 and 1000),
  unit_price  integer not null check (unit_price >= 0),
  unit_cost   integer not null check (unit_cost  >= 0)
);
create index if not exists sales_sold_at_idx on public.sales (sold_at desc);

create table if not exists public.box_items (
  box_id      uuid    not null references public.boxes(id)    on delete cascade,
  product_id  uuid    not null references public.products(id) on delete restrict,
  qty         integer not null check (qty between 1 and 1000),
  primary key (box_id, product_id)
);

create index if not exists box_items_product_idx on public.box_items (product_id);

-- Une seule ligne (id = 1) : les réglages de la boutique.
create table if not exists public.settings (
  id               smallint primary key default 1 check (id = 1),
  shop_name        text not null default 'Ma Boutique'
                        check (char_length(btrim(shop_name)) between 1 and 60),
  tagline          text not null default 'Accessoires, bijoux et soins'
                        check (char_length(tagline) <= 160),
  -- format international SANS « + » (ex. 22670123456). Vide = pas encore réglé.
  whatsapp_number  text not null default ''
                        check (whatsapp_number = '' or whatsapp_number ~ '^[1-9][0-9]{7,14}$')
);

insert into public.settings (id) values (1) on conflict (id) do nothing;


-- ---------------------------------------------------------------------
-- 2. SÉCURITÉ : RLS (Row Level Security) + droits
-- ---------------------------------------------------------------------
alter table public.products  enable row level security;
alter table public.boxes     enable row level security;
alter table public.box_items enable row level security;
alter table public.settings  enable row level security;
alter table public.sales     enable row level security;

drop policy if exists admin_all on public.sales;
create policy admin_all on public.sales
  for all to authenticated using (true) with check (true);

-- Politiques : lecture + écriture réservées au rôle « authenticated »
-- (le compte unique de la vendeuse). Le rôle « anon » n'en a aucune.
drop policy if exists admin_all on public.products;
create policy admin_all on public.products
  for all to authenticated using (true) with check (true);

drop policy if exists admin_all on public.boxes;
create policy admin_all on public.boxes
  for all to authenticated using (true) with check (true);

drop policy if exists admin_all on public.box_items;
create policy admin_all on public.box_items
  for all to authenticated using (true) with check (true);

-- settings : lisible par tout le monde (nom, phrase d'accueil, numéro WhatsApp :
-- rien de sensible, c'est affiché sur la vitrine) ; modifiable par la vendeuse.
drop policy if exists settings_read on public.settings;
create policy settings_read on public.settings
  for select to anon, authenticated using (true);

drop policy if exists settings_update on public.settings;
create policy settings_update on public.settings
  for update to authenticated using (id = 1) with check (id = 1);

drop policy if exists settings_insert on public.settings;
create policy settings_insert on public.settings
  for insert to authenticated with check (id = 1);

-- Droits : on retire tout (Supabase en donne beaucoup par défaut),
-- puis on redonne uniquement le nécessaire.
revoke all on public.products, public.boxes, public.box_items, public.settings, public.sales
  from public, anon, authenticated;

grant select, insert, update, delete on public.products, public.boxes, public.box_items
  to authenticated;
grant select, insert, delete on public.sales to authenticated;
grant select on public.settings to anon;
grant select, insert, update     on public.settings to authenticated;


-- ---------------------------------------------------------------------
-- 3. VUES PUBLIQUES (la seule porte d'entrée de la vitrine)
-- ---------------------------------------------------------------------
-- Ces vues s'exécutent avec les droits de leur propriétaire : elles peuvent
-- donc lire les tables privées, mais n'exposent QUE les colonnes ci-dessous.
-- (Supabase peut afficher l'avertissement « Security Definer View » :
--  c'est voulu, voir le README.)

create or replace view public.public_products as
select
  p.id,
  p.name,
  p.color,
  p.photo_url,
  p.price,
  (p.stock <= 0) as sold_out,
  p.description,
  p.category,
  (p.created_at > now() - interval '21 days') as is_new
from public.products p
where p.visible = true
order by (p.stock <= 0), p.name;

create or replace view public.public_boxes as
select
  b.id,
  b.name,
  b.photo_url,
  b.price,
  -- « 2 × Soleil rouge, 1 × Perle bleue, <texte additionnel> »
  concat_ws(', ', nullif(c.items_text, ''), nullif(btrim(b.extra_text), '')) as contents,
  coalesce(c.short_of_stock, false) as sold_out,
  b.description
from public.boxes b
left join lateral (
  select
    string_agg(bi.qty::text || ' × ' || p.name, ', ' order by p.name) as items_text,
    bool_or(p.stock < bi.qty)                                          as short_of_stock
  from public.box_items bi
  join public.products p on p.id = bi.product_id
  where bi.box_id = b.id
) c on true
where b.visible = true
order by coalesce(c.short_of_stock, false), b.name;

-- Un SEUL appel pour la vitrine : réglages + articles + box en JSON.
-- (fonction « invoker » : elle ne lit que les vues publiques et settings)
create or replace function public.public_shop()
returns jsonb
language sql
stable
security invoker
set search_path = public
as $$
  select jsonb_build_object(
    'settings', (
      select to_jsonb(s)
      from (select shop_name, tagline, whatsapp_number from public.settings where id = 1) s
    ),
    'products', coalesce((
      select jsonb_agg(to_jsonb(p))
      from (select * from public.public_products order by sold_out, name) p
    ), '[]'::jsonb),
    'boxes', coalesce((
      select jsonb_agg(to_jsonb(b))
      from (select * from public.public_boxes order by sold_out, name) b
    ), '[]'::jsonb)
  );
$$;

-- Droits sur les vues : lecture seule. (Une vue simple comme public_products
-- est « modifiable » par défaut dans Postgres : on retire donc tout, puis
-- on redonne uniquement SELECT.)
revoke all on public.public_products, public.public_boxes from public, anon, authenticated;
grant select on public.public_products, public.public_boxes to anon, authenticated;


-- ---------------------------------------------------------------------
-- 4. FONCTIONS ATOMIQUES (tout ou rien, sans stock négatif)
-- ---------------------------------------------------------------------

-- adjust_stock(product_id, delta) : ajoute delta au stock (−1 = « vendu »).
-- Renvoie le nouveau stock. Échoue si le stock deviendrait négatif.
create or replace function public.adjust_stock(p_product_id uuid, p_delta integer)
returns integer
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_stock integer;
  v_name  text;
begin
  if p_delta is null or p_delta = 0 then
    raise exception 'Quantité invalide.';
  end if;

  update products
     set stock = stock + p_delta
   where id = p_product_id
     and stock + p_delta >= 0
  returning stock into v_stock;

  if found then
    return v_stock;
  end if;

  select name, stock into v_name, v_stock from products where id = p_product_id;
  if not found then
    raise exception 'Cet article n''existe plus.';
  end if;

  raise exception 'Stock insuffisant pour « % » : il en reste %, impossible d''en retirer %.',
    v_name, v_stock, abs(p_delta);
end;
$$;

-- use_box(box_id, n) : « Box vendue ×n ». Retire du stock les articles de la
-- box (quantité × n). Si UN SEUL article manque, rien n'est modifié et le
-- message nomme les articles en manque.
create or replace function public.use_box(p_box_id uuid, p_n integer default 1)
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_box_name text;
  v_missing  text;
begin
  if p_n is null or p_n < 1 or p_n > 1000 then
    raise exception 'Le nombre de box vendues doit être entre 1 et 1000.';
  end if;

  select name into v_box_name from boxes where id = p_box_id;
  if not found then
    raise exception 'Cette box n''existe plus.';
  end if;

  if not exists (select 1 from box_items where box_id = p_box_id) then
    raise exception 'La box « % » ne contient aucun article : il n''y a rien à retirer du stock.', v_box_name;
  end if;

  -- Verrouille les articles concernés (toujours dans le même ordre :
  -- deux ventes simultanées ne peuvent pas se bloquer entre elles).
  perform 1
    from products
   where id in (select product_id from box_items where box_id = p_box_id)
   order by id
     for update;

  select string_agg(
           format('« %s » (il en faut %s, il en reste %s)', p.name, bi.qty * p_n, p.stock),
           ', ' order by p.name)
    into v_missing
    from box_items bi
    join products p on p.id = bi.product_id
   where bi.box_id = p_box_id
     and p.stock < bi.qty * p_n;

  if v_missing is not null then
    raise exception 'Stock insuffisant pour la box « % » ×% — il manque : %. Rien n''a été modifié.',
      v_box_name, p_n, v_missing;
  end if;

  update products p
     set stock = p.stock - bi.qty * p_n
    from box_items bi
   where bi.box_id = p_box_id
     and bi.product_id = p.id;

  -- Journal : coût d'une box = articles + emballage + transport.
  insert into sales (kind, box_id, item_name, qty, unit_price, unit_cost)
  select 'box', b.id, b.name, p_n, b.price,
         b.packaging_cost + b.transport_cost
           + coalesce((select sum(bi.qty * p.cost) from box_items bi
                         join products p on p.id = bi.product_id
                        where bi.box_id = b.id), 0)
    from boxes b where b.id = p_box_id;
end;
$$;

-- sell_product(product_id, n) : « n articles vendus ». Retire du stock et
-- note la vente dans le journal. Renvoie le nouveau stock.
create or replace function public.sell_product(p_product_id uuid, p_n integer default 1)
returns integer
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_stock integer;
begin
  if p_n is null or p_n < 1 or p_n > 1000 then
    raise exception 'Le nombre d''articles vendus doit être entre 1 et 1000.';
  end if;
  v_stock := adjust_stock(p_product_id, -p_n);
  insert into sales (kind, product_id, item_name, qty, unit_price, unit_cost)
  select 'product', id, name, p_n, price, cost from products where id = p_product_id;
  return v_stock;
end;
$$;

-- cancel_sale(sale_id) : annule une vente saisie par erreur. Remet en stock
-- ce qu'elle avait retiré (pour une box : selon sa composition actuelle)
-- et efface la ligne du journal, en une seule fois.
create or replace function public.cancel_sale(p_sale_id uuid)
returns void
language plpgsql
security invoker
set search_path = public
as $$
declare
  v sales%rowtype;
begin
  delete from sales where id = p_sale_id returning * into v;
  if not found then
    raise exception 'Cette vente a déjà été annulée.';
  end if;
  if v.kind = 'product' and v.product_id is not null then
    update products set stock = stock + v.qty where id = v.product_id;
  elsif v.kind = 'box' and v.box_id is not null then
    update products p set stock = p.stock + bi.qty * v.qty
      from box_items bi where bi.box_id = v.box_id and bi.product_id = p.id;
  end if;
end;
$$;

-- save_box(...) : enregistre une box ET sa composition en une seule
-- transaction (jamais de box à moitié enregistrée).
-- p_items = [{"product_id": "...", "qty": 2}, ...]  ; p_id null = nouvelle box.
drop function if exists public.save_box(uuid, text, text, text, integer, integer, integer, boolean, jsonb);
create or replace function public.save_box(
  p_id             uuid,
  p_name           text,
  p_photo_url      text,
  p_extra_text     text,
  p_price          integer,
  p_packaging_cost integer,
  p_transport_cost integer,
  p_visible        boolean,
  p_items          jsonb,
  p_description    text default ''
)
returns uuid
language plpgsql
security invoker
set search_path = public
as $$
declare
  v_id uuid;
begin
  if p_id is null then
    insert into boxes (name, photo_url, extra_text, description, price, packaging_cost, transport_cost, visible)
    values (p_name, p_photo_url, coalesce(p_extra_text, ''), coalesce(p_description, ''), p_price,
            p_packaging_cost, p_transport_cost, coalesce(p_visible, true))
    returning id into v_id;
  else
    update boxes
       set name = p_name,
           photo_url = p_photo_url,
           extra_text = coalesce(p_extra_text, ''),
           description = coalesce(p_description, ''),
           price = p_price,
           packaging_cost = p_packaging_cost,
           transport_cost = p_transport_cost,
           visible = coalesce(p_visible, true)
     where id = p_id
    returning id into v_id;

    if not found then
      raise exception 'Cette box n''existe plus.';
    end if;
  end if;

  delete from box_items where box_id = v_id;

  insert into box_items (box_id, product_id, qty)
  select v_id, (e ->> 'product_id')::uuid, sum((e ->> 'qty')::integer)
    from jsonb_array_elements(coalesce(p_items, '[]'::jsonb)) e
   where (e ->> 'qty')::integer > 0
   group by (e ->> 'product_id')::uuid;

  return v_id;
end;
$$;

-- Qui peut appeler quoi : le public (anon) ne peut appeler que public_shop().
revoke all on function public.adjust_stock(uuid, integer)  from public, anon, authenticated;
revoke all on function public.use_box(uuid, integer)       from public, anon, authenticated;
revoke all on function public.sell_product(uuid, integer)  from public, anon, authenticated;
revoke all on function public.cancel_sale(uuid)            from public, anon, authenticated;
revoke all on function public.save_box(uuid, text, text, text, integer, integer, integer, boolean, jsonb, text)
  from public, anon, authenticated;
revoke all on function public.public_shop()                from public, anon, authenticated;

grant execute on function public.adjust_stock(uuid, integer) to authenticated;
grant execute on function public.use_box(uuid, integer)      to authenticated;
grant execute on function public.sell_product(uuid, integer) to authenticated;
grant execute on function public.cancel_sale(uuid)           to authenticated;
grant execute on function public.save_box(uuid, text, text, text, integer, integer, integer, boolean, jsonb, text)
  to authenticated;
grant execute on function public.public_shop()               to anon, authenticated;


-- ---------------------------------------------------------------------
-- 5. PHOTOS : bucket public « photos »
-- ---------------------------------------------------------------------
-- « public » = tout le monde peut AFFICHER une photo si on connaît son
-- adresse (c'est ce dont la vitrine a besoin). On n'ajoute volontairement
-- AUCUNE politique de lecture pour anon : personne ne peut donc lister les
-- fichiers du bucket (les photos des articles masqués restent introuvables).
-- Seul le compte connecté peut envoyer / remplacer / supprimer des fichiers.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', true, 2097152, array['image/webp', 'image/jpeg'])
on conflict (id) do update
  set public             = true,
      file_size_limit    = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists photos_admin_select on storage.objects;
create policy photos_admin_select on storage.objects
  for select to authenticated using (bucket_id = 'photos');

drop policy if exists photos_admin_insert on storage.objects;
create policy photos_admin_insert on storage.objects
  for insert to authenticated with check (bucket_id = 'photos');

drop policy if exists photos_admin_update on storage.objects;
create policy photos_admin_update on storage.objects
  for update to authenticated
  using (bucket_id = 'photos') with check (bucket_id = 'photos');

drop policy if exists photos_admin_delete on storage.objects;
create policy photos_admin_delete on storage.objects
  for delete to authenticated using (bucket_id = 'photos');

-- Fin. Si « Success. No rows returned » s'affiche : tout est en place.
