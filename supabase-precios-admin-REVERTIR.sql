-- Devuelve los precios a clientes/trabajos y quita el desvío
alter table public.clientes disable trigger cp_aud; alter table public.trabajos disable trigger cp_aud;
drop trigger if exists cp_a_precio_divert on public.clientes; drop trigger if exists cp_a_precio_divert on public.trabajos;
update public.clientes c set precio=p.precio from public.precios_clientes p where p.cliente_id=c.id;
update public.trabajos t set precio=p.precio from public.precios_trabajos p where p.trabajo_id=t.id;
alter table public.clientes enable trigger cp_aud; alter table public.trabajos enable trigger cp_aud;
drop trigger if exists cp_precio_limpiar on public.clientes; drop trigger if exists cp_precio_limpiar on public.trabajos;
