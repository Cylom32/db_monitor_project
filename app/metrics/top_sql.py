# app/metrics/top_sql.py
from ..db import read_sql
import pandas as pd

def _esc(s: str) -> str:
    return s.replace("'", "''")

_BASE_SELECT = """
SELECT
  s.sql_id,
  COALESCE(a.parsing_schema_name, u.username, '-') AS parsing_schema_name,
  NVL(a.module, '-')                               AS module,
  s.plan_hash_value,
  s.executions,
  ROUND(s.elapsed_time/1e6,2) AS elapsed_time_s,
  ROUND(s.cpu_time/1e6,2)     AS cpu_time_s,
  s.buffer_gets,
  s.disk_reads,
  s.rows_processed,
  s.last_active_time,
  SUBSTR(a.sql_text,1,1000)   AS sql_text
FROM v$sqlstats s
LEFT JOIN v$sqlarea a
  ON a.sql_id = s.sql_id
LEFT JOIN all_users u
  ON u.user_id = a.parsing_schema_id
"""

def _where(schema: str|None, module: str|None) -> str:
    conds = []
    if schema:
        conds.append(f"COALESCE(a.parsing_schema_name, u.username, '-') = '{_esc(schema)}'")
    if module:
        conds.append(f"NVL(a.module,'-') = '{_esc(module)}'")
    if not conds:
        return ""
    return "WHERE " + " AND ".join(conds) + "\n"

def _order_cpu(limit:int=5) -> str:
    return f"ORDER BY s.cpu_time DESC FETCH FIRST {limit} ROWS ONLY"

def _order_elapsed(limit:int=5) -> str:
    return f"ORDER BY s.elapsed_time DESC FETCH FIRST {limit} ROWS ONLY"

def _normalize_cols(df: pd.DataFrame) -> pd.DataFrame:
    df.columns = [c.lower() for c in df.columns]
    return df

def _post(df: pd.DataFrame) -> pd.DataFrame:
    if df is None or df.empty:
        return df
    df = _normalize_cols(df).copy()
    # Asegurar columnas esperadas
    for col in ("executions","elapsed_time_s","cpu_time_s"):
        if col not in df.columns:
            df[col] = 0
    execs = df["executions"].replace(0, pd.NA)
    df["elapsed_per_exec_s"] = (df["elapsed_time_s"]/execs).fillna(0)
    df["cpu_per_exec_s"]     = (df["cpu_time_s"]/execs).fillna(0)
    return df

def get_top5_by_cpu(schema: str|None=None, module: str|None=None) -> pd.DataFrame:
    sql = _BASE_SELECT + _where(schema, module) + _order_cpu()
    df = read_sql(sql)
    return _post(df)

def get_top5_by_elapsed(schema: str|None=None, module: str|None=None) -> pd.DataFrame:
    sql = _BASE_SELECT + _where(schema, module) + _order_elapsed()
    df = read_sql(sql)
    return _post(df)
