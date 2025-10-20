# app/db.py
import warnings
warnings.filterwarnings(
    "ignore",
    message="pandas only supports SQLAlchemy connectable",
)

import pandas as pd
import oracledb
from .config import (
    ORACLE_DSN, ORACLE_USER, ORACLE_PASSWORD,
    ORACLE_DSN_CDB, ORACLE_USER_CDB, ORACLE_PASSWORD_CDB,
)

def get_connection():
    return oracledb.connect(user=ORACLE_USER, password=ORACLE_PASSWORD, dsn=ORACLE_DSN)

def get_connection_cdb():
    return oracledb.connect(user=ORACLE_USER_CDB, password=ORACLE_PASSWORD_CDB, dsn=ORACLE_DSN_CDB)

def read_sql(sql: str):
    with get_connection() as conn:
        return pd.read_sql_query(sql, conn)

def read_sql_cdb(sql: str):
    with get_connection_cdb() as conn:
        return pd.read_sql_query(sql, conn)
