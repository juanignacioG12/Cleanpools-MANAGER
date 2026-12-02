-- Ruta compartida entre dispositivos (ya aplicada en el proyecto clean-pools-sj)
create table if not exists public.ajustes_ruta (
  clave text primary key,            -- 'ruta:AAAA-MM-DD' o 'ajustes'
  valor jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.ajustes_ruta enable row level security;
drop policy if exists public_access on public.ajustes_ruta;
create policy public_access on public.ajustes_ruta for all using (true) with check (true);
alter publication supabase_realtime add table public.ajustes_ruta;
