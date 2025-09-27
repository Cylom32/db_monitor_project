-- ============================================================================
-- 20_memory_metrics.sql
-- Monitoreo de memoria RAM (SGA y PGA) en Oracle XE 21c
-- ============================================================================

SELECT
    (SELECT SUM(bytes)
       FROM v$sgainfo
      WHERE name IN (
        'Fixed SGA Size',
        'Redo Buffers',
        'Buffer Cache Size',
        'Shared Pool Size',
        'Large Pool Size',
        'Java Pool Size',
        'Streams Pool Size',
        'Shared IO Pool Size'
      )
    ) AS sga_total_bytes,
    (SELECT bytes
       FROM v$sgainfo
      WHERE name = 'Free SGA Memory Available'
    ) AS sga_free_bytes,
    (SELECT value FROM v$pgastat WHERE name = 'total PGA allocated') AS pga_allocated_bytes,
    (SELECT value FROM v$pgastat WHERE name = 'total PGA inuse')     AS pga_inuse_bytes,
    SYSTIMESTAMP AS sample_time
FROM dual;
