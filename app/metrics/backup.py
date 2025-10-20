from __future__ import annotations
import re
from pathlib import Path
from ..db import read_sql_cdb as read_sql

# Ruta al archivo de queries
QUERY_FILE = Path(__file__).resolve().parents[2] / "sql" / "monitoring" / "50_backup_metrics.sql"
_cache: dict[str, str] = {}

def _get_query(name: str) -> str:
    """
    Extrae el bloque SQL entre -- <query:name> ... -- </query>
    """
    if name in _cache:
        return _cache[name]

    text = QUERY_FILE.read_text(encoding="utf-8")
    # patrón tolerante con espacios
    pattern = rf"--\s*<query:{re.escape(name)}>\s*(.*?)\s*--\s*</query>"
    m = re.search(pattern, text, flags=re.S | re.I)
    if not m:
        raise ValueError(f"Query '{name}' no encontrada en {QUERY_FILE}")
    sql = m.group(1).strip()
    _cache[name] = sql
    return sql

def get_last_backup():
    df = read_sql(_get_query("last_backup"))
    df.columns = [c.lower() for c in df.columns]
    return df

def get_backup_summary_7d():
    df = read_sql(_get_query("backup_status_7d"))
    df.columns = [c.lower() for c in df.columns]
    return df

def get_invalid_objects():
    df = read_sql(_get_query("invalid_objects"))
    df.columns = [c.lower() for c in df.columns]
    return df

def get_broken_dependencies():
    df = read_sql(_get_query("broken_dependencies"))
    df.columns = [c.lower() for c in df.columns]
    return df
