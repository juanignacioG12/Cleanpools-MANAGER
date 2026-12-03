-- Vuelve al estado anterior (base abierta). Usar solo si algo falla.
do $$ declare t text; p record; begin
  foreach t in array array['users','clientes','trabajos','asignaciones','transacciones','notas','ajustes_ruta'] loop
    for p in select polname from pg_policy where polrelid=('public.'||t)::regclass loop
      execute format('drop policy %I on public.%I',p.polname,t);
    end loop;
    execute format('create policy public_access on public.%I for all to public using (true) with check (true)',t);
  end loop;
end $$;
drop trigger if exists cp_trabajo_precio_guard on public.trabajos;
grant select,insert,update,delete on all tables in schema public to anon;
revoke all on public.login_intentos from anon, authenticated;
