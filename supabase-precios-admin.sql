-- Precios solo para admin: tablas aparte + trigger que desvía lo que la app escribe en "precio".
-- (Antes de aplicar se hizo cp_backup(): el respaldo del día conserva los precios originales.)
create table if not exists public.precios_clientes(cliente_id uuid primary key, precio integer, updated_at timestamptz default now());
create table if not exists public.precios_trabajos(trabajo_id uuid primary key, precio numeric, updated_at timestamptz default now());
alter table public.precios_clientes enable row level security;
alter table public.precios_trabajos enable row level security;
drop policy if exists px_c_adm on public.precios_clientes;
drop policy if exists px_t_adm on public.precios_trabajos;
create policy px_c_adm on public.precios_clientes for all to authenticated using ((select public.cp_is_admin())) with check ((select public.cp_is_admin()));
create policy px_t_adm on public.precios_trabajos for all to authenticated using ((select public.cp_is_admin())) with check ((select public.cp_is_admin()));
revoke all on public.precios_clientes, public.precios_trabajos from anon;

insert into public.precios_clientes(cliente_id,precio) select id,precio from public.clientes where precio is not null on conflict (cliente_id) do update set precio=excluded.precio;
insert into public.precios_trabajos(trabajo_id,precio) select id,precio from public.trabajos where precio is not null on conflict (trabajo_id) do update set precio=excluded.precio;

create or replace function public.cp_precio_divert() returns trigger language plpgsql security definer set search_path=public as $$
begin
  if new.precio is null then return new; end if;
  if auth.uid() is not null and not public.cp_is_admin() then raise exception 'Solo el administrador puede cambiar precios'; end if;
  if tg_table_name='clientes' then
    insert into public.precios_clientes(cliente_id,precio) values(new.id,new.precio) on conflict (cliente_id) do update set precio=excluded.precio, updated_at=now();
  else
    insert into public.precios_trabajos(trabajo_id,precio) values(new.id,new.precio) on conflict (trabajo_id) do update set precio=excluded.precio, updated_at=now();
  end if;
  new.precio := null;
  return new;
end $$;

create or replace function public.cp_precio_limpiar() returns trigger language plpgsql security definer set search_path=public as $$
begin
  if tg_table_name='clientes' then delete from public.precios_clientes where cliente_id=old.id;
  else delete from public.precios_trabajos where trabajo_id=old.id; end if;
  return old;
end $$;

create or replace function public.cp_trabajo_precio_guard() returns trigger language plpgsql security definer set search_path=public as $$
begin
  if auth.uid() is not null and not public.cp_is_admin() and new.precio is distinct from old.precio then
    raise exception 'Solo el administrador puede cambiar precios';
  end if;
  return new;
end $$;

drop trigger if exists cp_a_precio_divert on public.clientes;
drop trigger if exists cp_a_precio_divert on public.trabajos;
create trigger cp_a_precio_divert before insert or update on public.clientes for each row execute function public.cp_precio_divert();
create trigger cp_a_precio_divert before insert or update on public.trabajos for each row execute function public.cp_precio_divert();
drop trigger if exists cp_precio_limpiar on public.clientes;
drop trigger if exists cp_precio_limpiar on public.trabajos;
create trigger cp_precio_limpiar after delete on public.clientes for each row execute function public.cp_precio_limpiar();
create trigger cp_precio_limpiar after delete on public.trabajos for each row execute function public.cp_precio_limpiar();

-- El respaldo diario también guarda los precios
create or replace function public.cp_backup() returns void language plpgsql security definer set search_path=public as $$
begin
  insert into public.backups_diarios(fecha,datos) values (
    (now() at time zone 'America/Argentina/Buenos_Aires')::date,
    jsonb_build_object(
      'clientes',(select coalesce(jsonb_agg(to_jsonb(c)),'[]') from public.clientes c),
      'trabajos',(select coalesce(jsonb_agg(to_jsonb(t)),'[]') from public.trabajos t),
      'precios_clientes',(select coalesce(jsonb_agg(to_jsonb(p)),'[]') from public.precios_clientes p),
      'precios_trabajos',(select coalesce(jsonb_agg(to_jsonb(p)),'[]') from public.precios_trabajos p),
      'transacciones',(select coalesce(jsonb_agg(to_jsonb(x)),'[]') from public.transacciones x),
      'asignaciones',(select coalesce(jsonb_agg(to_jsonb(a)),'[]') from public.asignaciones a),
      'notas',(select coalesce(jsonb_agg(to_jsonb(n)),'[]') from public.notas n),
      'ajustes_ruta',(select coalesce(jsonb_agg(to_jsonb(r)),'[]') from public.ajustes_ruta r),
      'users',(select coalesce(jsonb_agg(jsonb_build_object('id',u.id,'nombre',u.nombre,'rol',u.rol,'activo',u.activo)),'[]') from public.users u)))
  on conflict (fecha) do update set datos=excluded.datos, creado=now();
  delete from public.backups_diarios where fecha < (now() at time zone 'America/Argentina/Buenos_Aires')::date - 30;
end $$;

-- Vaciar los precios de las tablas que lee el empleado (sin llenar la auditoría)
alter table public.clientes disable trigger cp_aud;
alter table public.trabajos disable trigger cp_aud;
update public.clientes set precio=null where precio is not null;
update public.trabajos set precio=null where precio is not null;
alter table public.clientes enable trigger cp_aud;
alter table public.trabajos enable trigger cp_aud;
