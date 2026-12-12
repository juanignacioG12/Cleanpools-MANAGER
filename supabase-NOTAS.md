# Cambios en Supabase (aplicados como migraciones, ver historial del proyecto)
- auth_pin_etapa1 / auth_pin_intento_atomico: cuentas Auth + bloqueo de intentos
- seguridad_etapa3_rls_por_rol: permisos por rol (revertir: supabase-seguridad-etapa3-REVERTIR.sql)
- db_auditoria_backups_indices: auditoría de cambios, respaldo diario (pg_cron 06:00 UTC), índices, restricciones
- errores_app: registro de errores de la app
- Función Edge `auth-pin` (login, verify_pin, change_pin, set_pin, sync_rol): se edita desde el panel de Supabase > Edge Functions

## Precios solo admin (2026-12-04)
- `clientes.precio` y `trabajos.precio` quedan siempre en NULL. Los valores viven en `precios_clientes` / `precios_trabajos` (RLS: solo admin).
- Trigger `cp_a_precio_divert` (BEFORE INSERT/UPDATE): lo que la app escribe en `precio` se guarda en la tabla aparte; un no-admin que intente cambiarlo recibe error.
- La app (admin) vuelve a juntar los precios al leer (`cpPx`). El empleado nunca los recibe.
- Respaldo diario incluye las dos tablas. Para revertir: `supabase-precios-admin-REVERTIR.sql`.

## Stock (2026-12-04)
- Tabla `stock` (nombre, unidad, cantidad, minimo). Staff lee y ajusta la cantidad; solo admin crea, cambia nombre/unidad/mínimo y elimina (trigger `cp_stock_guard`). Va en el respaldo diario.
- `stock.consumo_plus`: lo que se descuenta solo en cada mantenimiento Plus. RPC `stock_mover(id, delta)` (staff) suma/resta sin bajar de 0. La app guarda lo usado en `trabajos.cierre.quimicos` (+ `qdesc`) para poder devolverlo si la visita se deshace.

## Optimización de permisos (2026-12-04)
- Las políticas de todas las tablas ahora usan `(select cp_is_admin())` / `(select auth.uid())`: se evalúan una vez por consulta, no por fila. Mismo resultado de permisos (verificado con admin, empleado y anónimo).

## Días reservados (2026-12-12)
Tabla `dias_reservados(fecha date pk, nota, created_by, created_at)`. RLS: select para cualquier usuario activo; insert/update/delete para roles distintos de `empleado`. La app la lee cada 45 s y guarda copia local (`cpx_dres_v1`). Para revertir: `drop table public.dias_reservados;`
