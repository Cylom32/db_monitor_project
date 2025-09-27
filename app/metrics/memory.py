from ..db import read_sql
import pandas as pd  # 👈 asegúrate de importar pandas aquí también

def get_memory_overview():
    sql = """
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
        FROM dual
    """
    df = read_sql(sql)

    # 🔧 conversión segura a numérico
    for col in ["SGA_TOTAL_BYTES", "SGA_FREE_BYTES", "PGA_ALLOCATED_BYTES", "PGA_INUSE_BYTES"]:
        df[col] = pd.to_numeric(df[col], errors="coerce").fillna(0)

    return df
