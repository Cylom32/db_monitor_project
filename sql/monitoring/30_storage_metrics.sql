-- ============================================================================
-- 30_storage_metrics.sql
-- Consultas de almacenamiento (Oracle)
-- Requiere: SELECT sobre DBA_TABLESPACE_USAGE_METRICS, DBA_TABLESPACES,
--           DBA_DATA_FILES, V_$TEMP_SPACE_HEADER, DBA_TEMP_FILES
-- ============================================================================

-- <query:ts_usage_overview>
WITH u AS (
  SELECT tablespace_name, used_space, tablespace_size
  FROM dba_tablespace_usage_metrics
)
SELECT
  u.tablespace_name                                   AS "tablespace_name",
  ROUND(u.tablespace_size * ts.block_size / 1024 / 1024, 2) AS "size_mb",
  ROUND(u.used_space      * ts.block_size / 1024 / 1024, 2) AS "used_mb",
  ROUND((u.tablespace_size - u.used_space) * ts.block_size / 1024 / 1024, 2) AS "free_mb",
  ROUND((u.used_space / NULLIF(u.tablespace_size, 0)) * 100, 2) AS "used_pct"
FROM u
JOIN dba_tablespaces ts ON ts.tablespace_name = u.tablespace_name
ORDER BY "used_pct" DESC
-- </query>

-- <query:temp_usage>
SELECT
  h.tablespace_name AS "tablespace_name",
  ROUND(SUM(h.bytes_used) / 1024 / 1024, 2) AS "used_mb",
  ROUND(SUM(h.bytes_free) / 1024 / 1024, 2) AS "free_mb",
  ROUND(
    (SUM(h.bytes_used) / NULLIF(SUM(h.bytes_used) + SUM(h.bytes_free), 0)) * 100,
    2
  ) AS "used_pct"
FROM v$temp_space_header h
GROUP BY h.tablespace_name
ORDER BY "used_pct" DESC
-- </query>

-- <query:datafiles_detail>
SELECT
  df.tablespace_name    AS "tablespace_name",
  df.file_name          AS "file_name",
  ROUND(df.bytes/1024/1024, 2)     AS "size_mb",
  CASE WHEN df.autoextensible = 'YES'
       THEN ROUND(df.maxbytes/1024/1024, 2)
  END                    AS "max_mb",
  df.autoextensible     AS "autoextensible"
FROM dba_data_files df
ORDER BY df.tablespace_name, df.file_name
-- </query>