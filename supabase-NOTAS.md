# Cambios en Supabase (aplicados como migraciones, ver historial del proyecto)
- auth_pin_etapa1 / auth_pin_intento_atomico: cuentas Auth + bloqueo de intentos
- seguridad_etapa3_rls_por_rol: permisos por rol (revertir: supabase-seguridad-etapa3-REVERTIR.sql)
- db_auditoria_backups_indices: auditoría de cambios, respaldo diario (pg_cron 06:00 UTC), índices, restricciones
- errores_app: registro de errores de la app
- Función Edge `auth-pin` (login, verify_pin, change_pin, set_pin, sync_rol): se edita desde el panel de Supabase > Edge Functions
