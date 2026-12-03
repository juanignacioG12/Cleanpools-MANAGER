-- ETAPA 3: permisos por rol (cierra el acceso anónimo). Aplicada en Supabase.
create or replace function public.cp_rol() returns text language sql stable security definer set search_path=public as
$$ select rol from public.users where auth_id=auth.uid() and activo is true limit 1 $$;
create or replace function public.cp_is_admin() returns boolean language sql stable security definer set search_path=public as
$$ select coalesce(public.cp_rol() in ('admin','administrador'),false) $$;
create or replace function public.cp_is_staff() returns boolean language sql stable security definer set search_path=public as
$$ select public.cp_rol() is not null $$;
revoke all on function public.cp_rol(), public.cp_is_admin(), public.cp_is_staff() from public, anon;
grant execute on function public.cp_rol(), public.cp_is_admin(), public.cp_is_staff() to authenticated;

do $$ declare t text; p record; begin
  foreach t in array array['users','clientes','trabajos','asignaciones','transacciones','notas','ajustes_ruta'] loop
    for p in select polname from pg_policy where polrelid=('public.'||t)::regclass loop
      execute format('drop policy %I on public.%I',p.polname,t);
    end loop;
  end loop;
end $$;

-- users: cada uno ve su fila; el admin ve y gestiona todo
create policy users_sel on public.users for select to authenticated using (auth_id=auth.uid() or public.cp_is_admin());
create policy users_adm on public.users for all to authenticated using (public.cp_is_admin()) with check (public.cp_is_admin());
-- clientes / asignaciones: lee todo el personal, escribe el admin
create policy cli_sel on public.clientes for select to authenticated using (public.cp_is_staff());
create policy cli_adm on public.clientes for all to authenticated using (public.cp_is_admin()) with check (public.cp_is_admin());
create policy asi_sel on public.asignaciones for select to authenticated using (public.cp_is_staff());
create policy asi_adm on public.asignaciones for all to authenticated using (public.cp_is_admin()) with check (public.cp_is_admin());
-- trabajos: lee y actualiza el personal (cerrar visitas), crea/borra el admin
create policy tra_sel on public.trabajos for select to authenticated using (public.cp_is_staff());
create policy tra_upd on public.trabajos for update to authenticated using (public.cp_is_staff()) with check (public.cp_is_staff());
create policy tra_ins on public.trabajos for insert to authenticated with check (public.cp_is_admin());
create policy tra_del on public.trabajos for delete to authenticated using (public.cp_is_admin());
-- ruta compartida: todo el personal
create policy rut_all on public.ajustes_ruta for all to authenticated using (public.cp_is_staff()) with check (public.cp_is_staff());
-- dinero y notas: solo admin
create policy trx_adm on public.transacciones for all to authenticated using (public.cp_is_admin()) with check (public.cp_is_admin());
create policy not_adm on public.notas for all to authenticated using (public.cp_is_admin()) with check (public.cp_is_admin());

-- el empleado no puede cambiar precios aunque actualice un trabajo
create or replace function public.cp_trabajo_precio_guard() returns trigger language plpgsql security definer set search_path=public as $$
begin
  if not public.cp_is_admin() and new.precio is distinct from old.precio then
    raise exception 'Solo el administrador puede cambiar precios';
  end if;
  return new;
end $$;
drop trigger if exists cp_trabajo_precio_guard on public.trabajos;
create trigger cp_trabajo_precio_guard before update on public.trabajos for each row execute function public.cp_trabajo_precio_guard();

-- sin acceso anónimo a nada
revoke all on all tables in schema public from anon;
revoke all on function public.cp_trabajo_precio_guard() from public, anon, authenticated;
