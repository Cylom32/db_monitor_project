import pandas as pd
import oracledb
from .config import ORACLE_DSN, ORACLE_USER, ORACLE_PASSWORD

def get_connection():
    """
    Retorna una conexión nueva por llamada (context-managed por quien la use).
    """
    return oracledb.connect(user=ORACLE_USER, password=ORACLE_PASSWORD, dsn=ORACLE_DSN)

def read_sql(sql: str):
    """
    Ejecuta un SQL y retorna un DataFrame.
    """
    with get_connection() as conn:
        return pd.read_sql(sql, conn)