from ..db import read_sql

def get_ts_usage_overview():
    """
    Ocupación por tablespace usando DBA_TABLESPACE_USAGE_METRICS + DBA_TABLESPACES.
    """
    sql = """
        WITH u AS (
            SELECT tablespace_name, used_space, tablespace_size
            FROM dba_tablespace_usage_metrics
        )
        SELECT
            u.tablespace_name,
            ROUND(u.tablespace_size * ts.block_size / 1024 / 1024, 2) AS size_mb,
            ROUND(u.used_space      * ts.block_size / 1024 / 1024, 2) AS used_mb,
            ROUND((u.tablespace_size - u.used_space) * ts.block_size / 1024 / 1024, 2) AS free_mb,
            ROUND((u.used_space / NULLIF(u.tablespace_size,0)) * 100, 2) AS used_pct
        FROM u
        JOIN dba_tablespaces ts ON ts.tablespace_name = u.tablespace_name
        ORDER BY used_pct DESC
    """
    return read_sql(sql)

def get_temp_usage():
    """
    Uso de TEMP desde V$TEMP_SPACE_HEADER.
    """
    sql = """
        SELECT
            tablespace_name,
            ROUND(SUM(bytes_used)/1024/1024, 2) AS used_mb,
            ROUND(SUM(bytes_free)/1024/1024, 2) AS free_mb,
            ROUND(
                (SUM(bytes_used) / NULLIF(SUM(bytes_used) + SUM(bytes_free), 0)) * 100,
                2
            ) AS used_pct
        FROM v$temp_space_header
        GROUP BY tablespace_name
        ORDER BY used_pct DESC
    """
    return read_sql(sql)

def get_datafiles_detail():
    """
    Detalle de datafiles desde DBA_DATA_FILES.
    """
    sql = """
        SELECT
            tablespace_name,
            file_name,
            ROUND(bytes/1024/1024, 2) AS size_mb,
            CASE WHEN autoextensible = 'YES' THEN ROUND(maxbytes/1024/1024, 2) END AS max_mb,
            autoextensible
        FROM dba_data_files
        ORDER BY tablespace_name, file_name
    """
    return read_sql(sql)