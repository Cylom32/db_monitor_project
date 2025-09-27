-- ============================================================================
-- 00_create_role_and_grants.sql
-- Ejecutar como SYS o SYSTEM en la PDB (ej: XEPDB1)
-- Recomendado: verificar que estás en la PDB correcta:
--   SHOW CON_NAME;
--   -- Si estás en CDB$ROOT, cambiar:
--   -- ALTER SESSION SET CONTAINER = XEPDB1;
-- ============================================================================
SET SERVEROUTPUT ON
PROMPT Creando rol y usuario de monitoreo...

-- --------------------------------------------------------------------------
-- Drop & Create ROLE
-- --------------------------------------------------------------------------
BEGIN
   EXECUTE IMMEDIATE 'DROP ROLE MONITOR_ROLE';
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -1919 THEN -- ORA-01919: role does not exist
         RAISE;
      END IF;
END;
/
CREATE ROLE MONITOR_ROLE;

-- --------------------------------------------------------------------------
-- Drop & Create USER
-- --------------------------------------------------------------------------
BEGIN
   EXECUTE IMMEDIATE 'DROP USER MONITOR_USER CASCADE';
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -1918 THEN -- ORA-01918: user does not exist
         RAISE;
      END IF;
END;
/
CREATE USER MONITOR_USER IDENTIFIED BY "MoniLab_2025!"
  DEFAULT TABLESPACE USERS
  TEMPORARY TABLESPACE TEMP
  QUOTA 50M ON USERS;

-- Necesario para poder iniciar sesión
GRANT CREATE SESSION TO MONITOR_USER;

-- --------------------------------------------------------------------------
-- GRANTs al ROL (centralizamos permisos aquí)
-- Nota: para vistas V$..., el objeto real es SYS.V_$...
-- --------------------------------------------------------------------------

-- CPU / Métricas
GRANT SELECT ON SYS.V_$OSSTAT             TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$SYSMETRIC          TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$SYSMETRIC_HISTORY  TO MONITOR_ROLE;

-- Almacenamiento (tablespaces/datafiles/temp)
GRANT SELECT ON SYS.DBA_TABLESPACE_USAGE_METRICS TO MONITOR_ROLE;
GRANT SELECT ON SYS.DBA_TABLESPACES              TO MONITOR_ROLE;
GRANT SELECT ON SYS.DBA_DATA_FILES               TO MONITOR_ROLE;
GRANT SELECT ON SYS.DBA_TEMP_FILES               TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$TEMP_SPACE_HEADER         TO MONITOR_ROLE;

-- Memoria (SGA/PGA)
GRANT SELECT ON SYS.V_$MEMORY_DYNAMIC_COMPONENTS TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$SGA_DYNAMIC_COMPONENTS    TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$PGASTAT                   TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$SGAINFO                   TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$SGASTAT                   TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$MEMORY_TARGET_ADVICE      TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$PARAMETER                 TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$PARAMETER2                TO MONITOR_ROLE;

-- Sesiones / Conexiones / Límites
GRANT SELECT ON SYS.V_$SESSION        TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$PROCESS        TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$RESOURCE_LIMIT TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$INSTANCE       TO MONITOR_ROLE;

-- Top SQL (consultas costosas)
GRANT SELECT ON SYS.V_$SQL            TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$SQLAREA        TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$SQLSTATS       TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$SQLTEXT        TO MONITOR_ROLE;
-- (Opcional para histórico AWR, si lo vas a usar)
-- GRANT SELECT ON SYS.DBA_HIST_SQLSTAT TO MONITOR_ROLE;

-- Auditoría de backups (RMAN sin catálogo)
GRANT SELECT ON SYS.V_$BACKUP_SET      TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$BACKUP_PIECE    TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$BACKUP_DATAFILE TO MONITOR_ROLE;

-- Objetos inválidos
GRANT SELECT ON SYS.DBA_OBJECTS        TO MONITOR_ROLE;

-- Mantenimiento rápido
GRANT EXECUTE ON SYS.DBMS_STATS        TO MONITOR_ROLE;  -- gather_schema_stats
GRANT EXECUTE ON SYS.UTL_RECOMP        TO MONITOR_ROLE;  -- recompilar inválidos
GRANT EXECUTE ON SYS.DBMS_UTILITY      TO MONITOR_ROLE;  -- compile_schema

-- --------------------------------------------------------------------------
-- Asignar el rol al usuario
-- --------------------------------------------------------------------------
GRANT MONITOR_ROLE TO MONITOR_USER;
ALTER USER MONITOR_USER DEFAULT ROLE ALL;

PROMPT Usuario y rol creados y configurados correctamente.

-- --------------------------------------------------------------------------
-- (Opcional) Alternativa rápida: en lugar de los GRANTs granulares de arriba,
-- podrías usar:
--   GRANT SELECT_CATALOG_ROLE TO MONITOR_USER;
-- y mantener sólo los EXECUTE (DBMS_STATS/UTL_RECOMP/DBMS_UTILITY).
-- Se deja comentado para entornos donde acepten el rol global de solo lectura.
-- --------------------------------------------------------------------------
-- GRANT SELECT_CATALOG_ROLE TO MONITOR_USER;

-- --------------------------------------------------------------------------
-- Verificación rápida (ejecutar como MONITOR_USER)
-- --------------------------------------------------------------------------
-- SELECT COUNT(*) FROM dba_tablespace_usage_metrics;
-- SELECT tablespace_name, SUM(bytes_used), SUM(bytes_free) FROM v$temp_space_header GROUP BY tablespace_name;
-- SELECT COUNT(*) FROM v$sql WHERE ROWNUM <= 1;
-- SELECT COUNT(*) FROM dba_objects WHERE status = 'INVALID';