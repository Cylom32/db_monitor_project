Aquí tienes el **README** actualizado (copiar/pegar):

---

# db_monitor_project

A tool to analyze and visualize the current state of an Oracle database (XE 21c), focusing on key resource usage metrics (CPU, tablespaces/TEMP), and basic preventive checks. It provides live charts and quick summaries for health monitoring.

## Estructura del proyecto

```
DB_MONITOR_PROJECT/
├─ README.md
├─ .env                           # credenciales y ajustes (NO subir a git)
├─ requirements.txt               # oracledb, streamlit, python-dotenv, pandas, altair, streamlit-autorefresh
├─ sql/
│  ├─ grants/
│  │  └─ 00_create_role_and_grants.sql
│  ├─ monitoring/
│  │  ├─ 10_cpu_metrics.sql
│  │  ├─ 20_memory_metrics.sql
│  │  ├─ 30_storage_metrics.sql
│  │  └─ 40_compile_all_views.sql
│  └─ utils/
│     └─ 99_drop_objects.sql
└─ app/
   ├─ __init__.py
   ├─ config.py
   ├─ db.py
   ├─ streamlit_app.py            # ⬅️ punto de entrada principal
   ├─ streamlit_dashboard.py      # (opcional) wrapper que llama al anterior
   ├─ metrics/
   │  ├─ __init__.py
   │  ├─ cpu.py
   │  └─ storage.py
   └─ ui/
      ├─ __init__.py
      └─ charts.py
```

### Variables de entorno (`.env`)

```
ORACLE_DSN=localhost:1521/XEPDB1
ORACLE_USER=MONITOR_USER
ORACLE_PASSWORD=tu_password_segura
REFRESH_SECONDS=5
```

> Nota: el código busca `.env` desde la raíz del proyecto.

---

## Instalación

### 1) Crear y activar entorno virtual

**Windows (CMD/PowerShell):**

```bat
cd C:\Users\PC\Desktop\db_monitor_project
python -m venv .venv
.\.venv\Scripts\activate
pip install -r requirements.txt
```

**WSL / Linux / macOS:**

```bash
cd ~/db_monitor_project
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

**`requirements.txt`** (mínimo recomendado):

```
oracledb
streamlit
python-dotenv
pandas
altair
streamlit-autorefresh   # para refresco automático suave
```

---

## Permisos en Oracle (XE 21c)

1. Conéctate como SYS/DBA y aplica los grants:

```bash
sqlplus sys/root@localhost:1521/XEPDB1 as sysdba
```

```sql
SHOW CON_NAME;
ALTER SESSION SET CONTAINER = XEPDB1;
SHOW CON_NAME;

@sql/grants/00_create_role_and_grants.sql
```

2. Conéctate como el usuario de monitoreo y prueba (opcional):

```bash
sqlplus MONITOR_USER/"MoniLab_2025!"@//localhost:1521/XEPDB1
```

```sql
@sql/monitoring/10_cpu_metrics.sql
```

---

## Cómo ejecutar

> **Ejecuta siempre desde la raíz del proyecto** para que los imports de `app.*` funcionen.

**Windows (garantiza el venv correcto):**

```bat
.\.venv\Scripts\python -m streamlit run app\streamlit_app.py
```

**WSL / Linux / macOS:**

```bash
python -m streamlit run app/streamlit_app.py
```

### Mantener el comando antiguo (opcional)

Si prefieres seguir usando el nombre anterior:

```bat
streamlit run app\streamlit_dashboard.py
```

El archivo `app/streamlit_dashboard.py` es un **wrapper** que importa `app/streamlit_app.py`.

---

## Solución de problemas

* **`ModuleNotFoundError: No module named 'app'`**

  * Asegúrate de:

    * Ejecutar desde la **raíz** del repo.
    * Tener estos archivos vacíos: `app/__init__.py`, `app/metrics/__init__.py`, `app/ui/__init__.py`.
    * Usar el intérprete correcto:
      `.\.venv\Scripts\python -m streamlit run app\streamlit_app.py`

* **`ImportError: cannot import name 'st_autorefresh'`**

  * Instala el componente: `pip install streamlit-autorefresh`.
  * Ya está contemplado en `requirements.txt`.
    (Si no lo instalas, el código tiene un *fallback* con `st.rerun`.)

* **Entorno inconsistente entre terminales**

  * Asegúrate de activar el **mismo venv** y correr desde la misma carpeta raíz.
  * Comando a prueba de fallos (Windows):
    `.\.venv\Scripts\python -m streamlit run app\streamlit_app.py`

---

## Notas

* El dashboard calcula la **utilización de CPU** a partir de `v$osstat` usando diferencias entre muestras (`BUSY_TIME`/`IDLE_TIME`) y mantiene un histórico de 30 puntos por sesión.
* La sección de **almacenamiento** usa `DBA_TABLESPACE_USAGE_METRICS`, `DBA_TABLESPACES`, `V$TEMP_SPACE_HEADER` y `DBA_DATA_FILES`. Si faltan privilegios, verás advertencias en el UI.

---
