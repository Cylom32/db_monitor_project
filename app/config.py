import os
from dotenv import load_dotenv

load_dotenv()

ORACLE_DSN = os.getenv("ORACLE_DSN")
ORACLE_USER = os.getenv("ORACLE_USER")
ORACLE_PASSWORD = os.getenv("ORACLE_PASSWORD")

ORACLE_USER_CDB = os.getenv("ORACLE_USER_CDB", "C##MONITOR_USER")
ORACLE_PASSWORD_CDB = os.getenv("ORACLE_PASSWORD_CDB", "MoniLab_2025!")
ORACLE_DSN_CDB = os.getenv("ORACLE_DSN_CDB", "localhost:1521/XE")

REFRESH_SECONDS = int(os.getenv("REFRESH_SECONDS", "5"))
