-- Etapa 1 de seguridad (ya aplicada en Supabase): login con Supabase Auth + PIN de 6 dígitos
-- Función servidor: supabase/functions/auth-pin/index.ts (desplegada, verify_jwt=false: valida ella misma)
alter table public.users add column if not exists auth_id uuid unique;
create table if not exists public.login_intentos(user_id uuid primary key, fallos int not null default 0, bloqueado_hasta timestamptz, ultimo timestamptz default now());
alter table public.login_intentos enable row level security;
revoke all on public.login_intentos from anon, authenticated;
-- función login_intento(): cuenta cada intento de forma atómica (5 intentos, bloqueo 15 min)
-- Para deshacer: alter table public.users drop column auth_id; drop table public.login_intentos; drop function public.login_intento(uuid,int,int);
