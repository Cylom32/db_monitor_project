-- ============================================================================
-- 50_backup_metrics.sql
-- Métricas de backup + salud de objetos (SIN crear vistas)
-- Requiere GRANT SELECT sobre:
--   V_$RMAN_BACKUP_JOB_DETAILS, DBA_OBJECTS, DBA_DEPENDENCIES, DBA_SYNONYMS
-- ============================================================================

-- <query:last_backup>
SELECT *
FROM (
  SELECT
    input_type,
    status,                      -- COMPLETED / FAILED
    output_device_type,
    start_time,
    end_time,
    ROUND(elapsed_seconds/60,2) AS elapsed_min,
    ROUND(input_bytes/1024/1024,2)  AS input_mb,
    ROUND(output_bytes/1024/1024,2) AS output_mb
  FROM V$RMAN_BACKUP_JOB_DETAILS
  ORDER BY start_time DESC
)
WHERE ROWNUM = 1
-- </query>

-- <query:backup_status_7d>
SELECT
  status,
  COUNT(*)                         AS "jobs",
  MIN(start_time)                  AS "first_start",
  MAX(end_time)                    AS "last_end",
  ROUND(AVG(elapsed_seconds)/60,2) AS "avg_minutes"
FROM V$RMAN_BACKUP_JOB_DETAILS
WHERE start_time >= SYSDATE - 7
GROUP BY status
ORDER BY "jobs" DESC
-- </query>

-- <query:invalid_objects>
SELECT owner, object_type, object_name, status, last_ddl_time
FROM   DBA_OBJECTS
WHERE  status <> 'VALID'
ORDER BY owner, object_type, object_name
-- </query>

-- <query:broken_dependencies>
SELECT d.owner,
       d.name           AS object_name,
       o.object_type,
       d.referenced_owner,
       d.referenced_name,
       d.referenced_type,
       'MISSING_REFERENCED_OBJECT' AS problem
FROM   dba_dependencies d
JOIN   dba_objects o
  ON   o.owner = d.owner AND o.object_name = d.name
WHERE  NOT EXISTS (
         SELECT 1
         FROM   dba_objects r
         WHERE  r.owner = d.referenced_owner
           AND  r.object_name = d.referenced_name
           AND  (r.object_type = d.referenced_type
                 OR d.referenced_type IN ('SYNONYM','PUBLIC SYNONYM'))
       )
UNION ALL
SELECT s.owner,
       s.synonym_name   AS object_name,
       'SYNONYM'        AS object_type,
       s.table_owner    AS referenced_owner,
       s.table_name     AS referenced_name,
       'SYNONYM_TARGET' AS referenced_type,
       'BROKEN_SYNONYM' AS problem
FROM   dba_synonyms s
WHERE  NOT EXISTS (
         SELECT 1
         FROM   dba_objects t
         WHERE  t.owner       = s.table_owner
           AND  t.object_name = s.table_name
       )
ORDER BY owner, object_name
-- </query>
