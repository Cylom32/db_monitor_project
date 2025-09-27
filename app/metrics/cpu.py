from ..db import read_sql

def get_cpu_raw():
    """
    Devuelve una sola fila con:
    NUM_CPUS, BUSY_TIME, IDLE_TIME, SYS_TIME, USER_TIME
    Nota: Oracle devuelve los alias en MAYÚSCULAS si no están entre comillas.
    """
    sql = """
        SELECT
            MAX(CASE WHEN stat_name = 'NUM_CPUS'   THEN value END) AS num_cpus,
            MAX(CASE WHEN stat_name = 'BUSY_TIME'  THEN value END) AS busy_time,
            MAX(CASE WHEN stat_name = 'IDLE_TIME'  THEN value END) AS idle_time,
            MAX(CASE WHEN stat_name = 'SYS_TIME'   THEN value END) AS sys_time,
            MAX(CASE WHEN stat_name = 'USER_TIME'  THEN value END) AS user_time
        FROM v$osstat
    """
    return read_sql(sql)