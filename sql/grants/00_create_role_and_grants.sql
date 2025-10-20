-- ============================================================================
-- 00_create_role_and_grants.sql
-- Crea:
--   1) Usuario COMÚN C##MONITOR_USER en CDB$ROOT (para métricas de RMAN/backup)
--   2) Rol + usuario local MONITOR_USER en la PDB (ej. XEPDB1) para el resto
-- Ejecutar como SYS AS SYSDBA (da igual si entras por XEPDB1 o por XE).
-- ============================================================================

SET SERVEROUTPUT ON
PROMPT Iniciando provision de usuarios/roles de monitoreo...

-- Guardamos el contenedor actual (PDB o ROOT) para volver luego
COLUMN ORIG_PDB NEW_VALUE ORIG_PDB;
SELECT sys_context('USERENV','CON_NAME') AS ORIG_PDB FROM dual;

PROMPT Contenedor actual: &ORIG_PDB

-- ============================================================================
-- [A] Crear usuario COMÚN en el ROOT: C##MONITOR_USER
-- ============================================================================
PROMPT Cambiando a CDB$ROOT para crear C##MONITOR_USER...
ALTER SESSION SET CONTAINER = CDB$ROOT;

BEGIN
   EXECUTE IMMEDIATE 'DROP USER C##MONITOR_USER CASCADE';
EXCEPTION
   WHEN OTHERS THEN
      IF SQLCODE != -1918 THEN -- ORA-01918: user does not exist
         RAISE;
      END IF;
END;
/
CREATE USER C##MONITOR_USER IDENTIFIED BY "MoniLab_2025!" CONTAINER=ALL;

-- Sesión + permisos de solo lectura a diccionario/catálogos
GRANT CREATE SESSION TO C##MONITOR_USER CONTAINER=ALL;
GRANT SELECT_CATALOG_ROLE TO C##MONITOR_USER CONTAINER=ALL;

-- Explícito para RMAN backup jobs (por si XE limita el rol)
GRANT SELECT ON SYS.V_$RMAN_BACKUP_JOB_DETAILS TO C##MONITOR_USER CONTAINER=ALL;

PROMPT Usuario comun C##MONITOR_USER creado en ROOT.

-- ============================================================================
-- [B] Volver al contenedor original y crear ROL + USUARIO local
-- ============================================================================
PROMPT Volviendo a contenedor original: &ORIG_PDB
ALTER SESSION SET CONTAINER = &ORIG_PDB;

PROMPT Creando rol y usuario local de monitoreo...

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
-- Drop & Create USER (local)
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

GRANT CREATE SESSION TO MONITOR_USER;

-- --------------------------------------------------------------------------
-- GRANTs al ROL (granulares)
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

-- Top SQL
GRANT SELECT ON SYS.V_$SQL            TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$SQLAREA        TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$SQLSTATS       TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$SQLTEXT        TO MONITOR_ROLE;
-- GRANT SELECT ON SYS.DBA_HIST_SQLSTAT TO MONITOR_ROLE; -- opcional

-- Auditoría de backups (si deseas consultar desde la PDB también)
GRANT SELECT ON SYS.V_$BACKUP_SET      TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$BACKUP_PIECE    TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$BACKUP_DATAFILE TO MONITOR_ROLE;
GRANT SELECT ON SYS.V_$RMAN_BACKUP_JOB_DETAILS TO MONITOR_ROLE;

-- Objetos inválidos / dependencias
GRANT SELECT ON SYS.DBA_OBJECTS         TO MONITOR_ROLE;
GRANT SELECT ON SYS.DBA_INVALID_OBJECTS TO MONITOR_ROLE;
GRANT SELECT ON SYS.DBA_DEPENDENCIES    TO MONITOR_ROLE;
GRANT SELECT ON SYS.DBA_ERRORS          TO MONITOR_ROLE;
GRANT SELECT ON SYS.DBA_SYNONYMS        TO MONITOR_ROLE;

-- Mantenimiento rápido
GRANT EXECUTE ON SYS.DBMS_STATS   TO MONITOR_ROLE;
GRANT EXECUTE ON SYS.UTL_RECOMP   TO MONITOR_ROLE;
GRANT EXECUTE ON SYS.DBMS_UTILITY TO MONITOR_ROLE;

-- --------------------------------------------------------------------------
-- Asignar el rol al usuario local
-- --------------------------------------------------------------------------
GRANT MONITOR_ROLE TO MONITOR_USER;
ALTER USER MONITOR_USER DEFAULT ROLE ALL;

PROMPT Usuario local MONITOR_USER y rol MONITOR_ROLE creados en &ORIG_PDB.
PROMPT Provision completada.

-- --------------------------------------------------------------------------
-- (Opcional) Alternativa: SELECT_CATALOG_ROLE para MONITOR_USER
-- --------------------------------------------------------------------------
-- GRANT SELECT_CATALOG_ROLE TO MONITOR_USER;

-- --------------------------------------------------------------------------
-- Verificación rápida
-- --------------------------------------------------------------------------
-- SELECT sys_context('USERENV','CON_NAME') FROM dual;
-- SELECT COUNT(*) FROM dba_tablespace_usage_metrics;
-- SELECT COUNT(*) FROM dba_objects WHERE status = 'INVALID';

EXIT;
