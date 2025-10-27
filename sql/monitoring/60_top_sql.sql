-- <query:top5_cpu>
SELECT
  s.sql_id,
  s.parsing_schema_name,
  s.module,
  s.plan_hash_value,
  s.executions,
  ROUND(s.elapsed_time/1e6,2) AS elapsed_time_s,
  ROUND(s.cpu_time/1e6,2)      AS cpu_time_s,
  s.buffer_gets,
  s.disk_reads,
  s.rows_processed,
  s.last_active_time,
  SUBSTR(q.sql_text,1,1000)    AS sql_text
FROM v$sqlstats s
JOIN v$sql q ON q.sql_id = s.sql_id AND q.child_number = s.child_number
WHERE (:schema_name IS NULL OR s.parsing_schema_name = :schema_name)
  AND (:module_name IS NULL OR s.module = :module_name)
ORDER BY s.cpu_time DESC
FETCH FIRST 5 ROWS ONLY;

-- <query:top5_elapsed>
SELECT
  s.sql_id,
  s.parsing_schema_name,
  s.module,
  s.plan_hash_value,
  s.executions,
  ROUND(s.elapsed_time/1e6,2) AS elapsed_time_s,
  ROUND(s.cpu_time/1e6,2)      AS cpu_time_s,
  s.buffer_gets,
  s.disk_reads,
  s.rows_processed,
  s.last_active_time,
  SUBSTR(q.sql_text,1,1000)    AS sql_text
FROM v$sqlstats s
JOIN v$sql q ON q.sql_id = s.sql_id AND q.child_number = s.child_number
WHERE (:schema_name IS NULL OR s.parsing_schema_name = :schema_name)
  AND (:module_name IS NULL OR s.module = :module_name)
ORDER BY s.elapsed_time DESC
FETCH FIRST 5 ROWS ONLY;
