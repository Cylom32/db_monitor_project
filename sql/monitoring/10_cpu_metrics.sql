-- ============================================================================
-- 10_cpu_metrics.sql
-- Consulta de uso de CPU en Oracle (porcentaje ocupado)
-- ============================================================================
-- Vista: v$sysmetric (refresca cada minuto por defecto)
-- Métrica: Host CPU Utilization (%)




-- SELECT
--     TO_CHAR(end_time, 'YYYY-MM-DD HH24:MI:SS') AS sample_time,
--     value AS cpu_utilization_pct
-- FROM v$sysmetric
-- WHERE metric_name = 'Host CPU Utilization (%)'
--   AND group_id = 2   -- intervalo de 1 minuto
-- ORDER BY end_time DESC
-- FETCH FIRST 10 ROWS ONLY;





-- ============================================================================
-- 10_cpu_metrics.sql
-- Monitoreo de CPU en Oracle XE usando v$osstat
-- ============================================================================

-- ============================================================================
-- 10_cpu_metrics.sql
-- Monitoreo de CPU en Oracle XE usando v$osstat
-- ============================================================================
SELECT
    ROUND((busy_time / (busy_time + idle_time)) * 100, 2) AS cpu_utilization_pct,
    num_cpus,
    busy_time,
    idle_time,
    sys_time,
    user_time
FROM (
    SELECT
        MAX(CASE WHEN stat_name = 'NUM_CPUS'   THEN value END) AS num_cpus,
        MAX(CASE WHEN stat_name = 'BUSY_TIME'  THEN value END) AS busy_time,
        MAX(CASE WHEN stat_name = 'IDLE_TIME'  THEN value END) AS idle_time,
        MAX(CASE WHEN stat_name = 'SYS_TIME'   THEN value END) AS sys_time,
        MAX(CASE WHEN stat_name = 'USER_TIME'  THEN value END) AS user_time
    FROM v$osstat
);
