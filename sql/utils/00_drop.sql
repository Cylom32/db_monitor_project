-- PROMPT Limpiando usuario y rol de monitoreo...

-- -- Revocar y borrar usuario (si existe)
-- DECLARE
--   n NUMBER;
-- BEGIN
--   SELECT COUNT(*) INTO n FROM dba_users WHERE username = 'MONITOR_USER';
--   IF n > 0 THEN
--     -- Revocar rol si estaba asignado (por si acaso)
--     BEGIN
--       EXECUTE IMMEDIATE 'REVOKE MONITOR_READONLY FROM MONITOR_USER';
--     EXCEPTION WHEN OTHERS THEN NULL; END;

--     EXECUTE IMMEDIATE 'DROP USER MONITOR_USER CASCADE';
--   END IF;
-- END;
-- /
-- PROMPT Usuario limpiado (si existía).

-- -- Borrar rol (si existe)
-- DECLARE
--   n NUMBER;
-- BEGIN
--   SELECT COUNT(*) INTO n FROM dba_roles WHERE role = 'MONITOR_READONLY';
--   IF n > 0 THEN
--     EXECUTE IMMEDIATE 'DROP ROLE MONITOR_READONLY';
--   END IF;
-- END;
-- /
-- PROMPT Rol limpiado (si existía).


-- DROP USER MONITOR_USER CASCADE;


-- PROMPT ========= FIN CLEANUP =========
