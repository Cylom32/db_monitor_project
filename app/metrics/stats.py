from ..db import read_sql
from ..db import get_connection

def gather_schema_stats(schema: str, cascade: bool = True):
    plsql = f"""
    BEGIN
      DBMS_STATS.GATHER_SCHEMA_STATS(
        ownname => '{schema.upper()}',
        estimate_percent => DBMS_STATS.AUTO_SAMPLE_SIZE,
        method_opt       => 'FOR ALL COLUMNS SIZE AUTO',
        degree           => DBMS_STATS.AUTO_DEGREE,
        cascade          => {'TRUE' if cascade else 'FALSE'},
        no_invalidate    => FALSE
      );
    END;"""
    with get_connection() as conn:
        with conn.cursor() as cur:
            cur.execute(plsql)
        conn.commit()


def _esc(s: str) -> str:
    return s.replace("'", "''") if isinstance(s, str) else s

def get_schema_stats_status(schema_name: str):
    owner = _esc(schema_name).upper()
    sql = f"""
        SELECT
            table_name,
            TO_CHAR(last_analyzed, 'YYYY-MM-DD HH24:MI:SS') AS last_analyzed,
            num_rows,
            blocks,
            sample_size
        FROM all_tables
        WHERE owner = '{owner}'
        ORDER BY last_analyzed DESC NULLS LAST, table_name
    """
    return read_sql(sql)
