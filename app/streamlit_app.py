import pandas as pd
import streamlit as st
from streamlit_autorefresh import st_autorefresh

from app.metrics.memory import get_memory_overview
from app.metrics.cpu import get_cpu_raw
from app.metrics.storage import (
    get_ts_usage_overview,
    get_temp_usage,
    get_datafiles_detail,
)
from app.ui.charts import (
    cpu_line_chart,
    ts_bar_chart,
    temp_bar_chart,
    memory_donut_chart
)
from app.metrics.backup import (
    get_last_backup,
    get_backup_summary_7d,
    get_invalid_objects,
    get_broken_dependencies,
)
from app.ui.charts import backup_status_bar

from app.config import REFRESH_SECONDS

from app.metrics.top_sql import get_top5_by_cpu, get_top5_by_elapsed

from app.ui.charts import topsql_bar_chart

from app.metrics.stats import (
    gather_schema_stats,
    get_schema_stats_status
)

# ========================
# UI base
# ========================
st.set_page_config(page_title="DB Monitor - CPU y Almacenamiento", layout="wide")
st.title("📊 Oracle Monitor (CPU + Tablespaces)")

# ========================
# Estado inicial
# ========================
if "history" not in st.session_state:
    st.session_state.history = pd.DataFrame(columns=["time", "cpu_utilization_pct"])

if "prev_busy" not in st.session_state:
    st.session_state.prev_busy = None
    st.session_state.prev_idle = None

# ========================
# CPU con refresco parcial
# ========================
cpu_refresh = st_autorefresh(interval=REFRESH_SECONDS * 1000, key="cpu_autorefresh")

df_cpu = get_cpu_raw()
busy = df_cpu["BUSY_TIME"][0]
idle = df_cpu["IDLE_TIME"][0]

cpu_pct = 0.0
if st.session_state.prev_busy is not None and st.session_state.prev_idle is not None:
    delta_busy = busy - st.session_state.prev_busy
    delta_idle = idle - st.session_state.prev_idle
    total = delta_busy + delta_idle
    if total > 0:
        cpu_pct = round((delta_busy / total) * 100, 2)

st.session_state.prev_busy = busy
st.session_state.prev_idle = idle

new_row = {"time": pd.Timestamp.now(), "cpu_utilization_pct": cpu_pct}
st.session_state.history = pd.concat(
    [st.session_state.history, pd.DataFrame([new_row])],
    ignore_index=True
).tail(30)

st.metric(label="CPU Utilization (%)", value=f"{cpu_pct} %")
col1, col2 = st.columns([2, 1])
with col1:
    st.subheader("Uso de CPU (%) en tiempo real")
    st.altair_chart(cpu_line_chart(st.session_state.history), use_container_width=True)
with col2:
    st.subheader("Contadores brutos (última muestra)")
    st.dataframe(df_cpu.style.format("{:,.0f}"))

# ========================
# Memory (SGA/PGA)
# ========================
try:
    mem_df = get_memory_overview()
    mem_error = None
except Exception as e:
    mem_df = pd.DataFrame()
    mem_error = f"No fue posible leer vistas de memoria: {e}"

st.divider()
st.header("🧠 Uso de Memoria (SGA/PGA)")

if mem_error:
    st.warning(mem_error)

if not mem_df.empty:
    col1, col2 = st.columns([2, 1])
    with col1:
        st.subheader("Distribución de memoria")
        st.altair_chart(memory_donut_chart(mem_df), use_container_width=True)
    with col2:
        st.subheader("Valores actuales")
        st.metric("SGA Total (MB)", f"{mem_df['SGA_TOTAL_BYTES'][0]/1024/1024:.2f}")
        st.metric("SGA Libre (MB)", f"{mem_df['SGA_FREE_BYTES'][0]/1024/1024:.2f}")
        st.metric("PGA Alloc (MB)", f"{mem_df['PGA_ALLOCATED_BYTES'][0]/1024/1024:.2f}")
        st.metric("PGA InUse (MB)", f"{mem_df['PGA_INUSE_BYTES'][0]/1024/1024:.2f}")

    st.subheader("Detalle crudo de memoria")
    st.dataframe(
        mem_df.style.format({
            "SGA_TOTAL_BYTES": "{:,.0f}",
            "SGA_FREE_BYTES": "{:,.0f}",
            "PGA_ALLOCATED_BYTES": "{:,.0f}",
            "PGA_INUSE_BYTES": "{:,.0f}"
        }),
        use_container_width=True,
        height=200
    )
else:
    st.info("No hay datos de memoria (o faltan privilegios).")

# ========================
# Storage
# ========================
try:
    ts_df = get_ts_usage_overview()
    storage_error_1 = None
except Exception as e:
    ts_df = pd.DataFrame()
    storage_error_1 = f"No fue posible leer DBA_TABLESPACE_USAGE_METRICS: {e}"

try:
    temp_df = get_temp_usage()
    storage_error_2 = None
except Exception as e:
    temp_df = pd.DataFrame()
    storage_error_2 = f"No fue posible leer V$TEMP_SPACE_HEADER: {e}"

def _normalize_storage_frames(ts_df, temp_df):
    if not ts_df.empty:
        ts_df.columns = [c.lower() for c in ts_df.columns]
        if "used_pct" not in ts_df.columns and {"used_mb", "size_mb"}.issubset(ts_df.columns):
            ts_df["used_pct"] = (ts_df["used_mb"] / ts_df["size_mb"]).where(ts_df["size_mb"] > 0, 0) * 100
        if "used_pct" in ts_df.columns:
            ts_df["used_pct"] = pd.to_numeric(ts_df["used_pct"], errors="coerce").fillna(0.0)

    if not temp_df.empty:
        temp_df.columns = [c.lower() for c in temp_df.columns]
        if "used_pct" not in temp_df.columns and {"used_mb", "free_mb"}.issubset(temp_df.columns):
            denom = temp_df["used_mb"] + temp_df["free_mb"]
            temp_df["used_pct"] = (temp_df["used_mb"] / denom).where(denom > 0, 0) * 100
        if "used_pct" in temp_df.columns:
            temp_df["used_pct"] = pd.to_numeric(temp_df["used_pct"], errors="coerce").fillna(0.0)

    return ts_df, temp_df

ts_df, temp_df = _normalize_storage_frames(ts_df, temp_df)

st.divider()
st.header("💾 Uso de almacenamiento por Tablespace")

if storage_error_1:
    st.warning(storage_error_1)
if storage_error_2:
    st.warning(storage_error_2)

if not ts_df.empty:
    colA, colB = st.columns([2, 1])
    with colA:
        st.subheader("Ocupación por tablespace (%)")
        st.altair_chart(ts_bar_chart(ts_df), use_container_width=True)
    with colB:
        st.subheader("Top críticos")
        top_crit = ts_df.sort_values("used_pct", ascending=False).head(3)
        for _, r in top_crit.iterrows():
            st.metric(
                label=f"{r['tablespace_name']}",
                value=f"{r['used_pct']:.2f} %",
                delta=f"Libre {r['free_mb']:.2f} MB"
            )

    st.subheader("Detalle por tablespace")
    st.dataframe(
        ts_df.style.format({
            "size_mb": "{:,.2f}",
            "used_mb": "{:,.2f}",
            "free_mb": "{:,.2f}",
            "used_pct": "{:,.2f}"
        }),
        use_container_width=True,
        height=260
    )
else:
    st.info("No hay datos de tablespaces (o faltan privilegios).")

st.subheader("Uso de TEMP")
if not temp_df.empty:
    st.altair_chart(temp_bar_chart(temp_df), use_container_width=True)
    st.dataframe(
        temp_df.style.format({
            "used_mb": "{:,.2f}",
            "free_mb": "{:,.2f}",
            "used_pct": "{:,.2f}"
        }),
        use_container_width=True,
        height=160
    )
else:
    st.info("No hay datos de TEMP (o faltan privilegios).")

with st.expander("📂 Ver detalle por datafile"):
    try:
        df_files = get_datafiles_detail()
        st.dataframe(
            df_files.style.format({
                "size_mb": "{:,.2f}",
                "max_mb": "{:,.2f}"
            }),
            use_container_width=True,
            height=220
        )
    except Exception as e:
        st.warning(f"No fue posible leer DBA_DATA_FILES: {e}")

st.divider()
st.header("🛡️ Backups & Salud del Esquema")

# ---- Backups
try:
    last_bk = get_last_backup()
    sum_bk  = get_backup_summary_7d()
except Exception as e:
    last_bk, sum_bk = pd.DataFrame(), pd.DataFrame()
    st.warning(f"No fue posible consultar métricas de backup: {e}")

colA, colB = st.columns([1, 2])

with colA:
    st.subheader("Último backup")
    if not last_bk.empty:
        r = last_bk.iloc[0]
        st.metric("Status", r.get("status", "N/A"))
        st.metric("Tipo", r.get("input_type", "N/A"))
        st.metric("Duración (min)", f'{r.get("elapsed_min", 0):.2f}')
        st.metric("Tamaño (MB)", f'{r.get("output_mb", 0):.2f}')
        with st.expander("Detalle"):
            st.dataframe(last_bk, use_container_width=True, height=180)
    else:
        st.info("Sin registros en V$RMAN_BACKUP_JOB_DETAILS.")

with colB:
    st.subheader("Jobs últimos 7 días")
    if not sum_bk.empty:
        st.altair_chart(backup_status_bar(sum_bk), use_container_width=True)
        st.dataframe(sum_bk, use_container_width=True, height=180)
    else:
        st.info("No hay jobs en los últimos 7 días.")

# ---- Objetos inválidos / dependencias rotas
try:
    inv_df = get_invalid_objects()
    brk_df = get_broken_dependencies()
except Exception as e:
    inv_df, brk_df = pd.DataFrame(), pd.DataFrame()
    st.warning(f"No fue posible consultar objetos inválidos/dependencias: {e}")

col1, col2 = st.columns(2)
with col1:
    st.subheader("Objetos inválidos")
    st.metric("Total", len(inv_df))
    if not inv_df.empty:
        st.dataframe(inv_df, use_container_width=True, height=220)
    else:
        st.success("No se encontraron objetos inválidos 🎉")

with col2:
    st.subheader("Dependencias/sinónimos rotos")
    st.metric("Total", len(brk_df))
    if not brk_df.empty:
        st.dataframe(brk_df, use_container_width=True, height=220)
    else:
        st.success("No se encontraron dependencias rotas 🎉")

# ---- Consultas mas costosas

with st.expander("Top consultas costosas (CPU / Tiempo)", expanded=True):
    colf1, colf2, colf3 = st.columns([1,1,1])
    metric = colf1.radio("Métrica", ["CPU", "Tiempo (elapsed)"], horizontal=True)
    schema = colf2.text_input("Filtrar por Schema (opcional)", value="")
    module = colf3.text_input("Filtrar por Module (opcional)", value="")
    schema = schema or None
    module = module or None

try:
    if metric.startswith("CPU"):
        df = get_top5_by_cpu(schema, module)
        mcol = "cpu_time_s"
    else:
        df = get_top5_by_elapsed(schema, module)
        mcol = "elapsed_time_s"

    # Indicadores
    left, mid, right = st.columns(3)
    total_top5 = float(df[mcol].sum()) if not df.empty else 0.0
    top1 = df.iloc[0] if not df.empty else None
    left.metric("Suma Top 5 (s)", f"{total_top5:,.2f}")
    if top1 is not None:
        mid.metric("SQL_ID más costoso", f"{top1['sql_id']}")
        right.metric("Execs (Top 1)", f"{int(top1['executions'])}")

    # Tabla
    st.dataframe(
        df[["sql_id","parsing_schema_name","module","executions",
            "cpu_time_s","elapsed_time_s","elapsed_per_exec_s",
            "cpu_per_exec_s","last_active_time","sql_text"]],
        use_container_width=True
    )

    chart = topsql_bar_chart(df, mcol)
    if chart is not None:
        st.altair_chart(chart, use_container_width=True)

except Exception as e:
    st.warning(f"No se pudo cargar el Top 5: {e}")


# --- Mantenimiento: Recalcular estadísticas (DBMS_STATS) ---
with st.expander("Mantenimiento: Recalcular estadísticas (DBMS_STATS)", expanded=False):
    st.subheader("Por schema")

    # Entradas
    st.text_input("Schema", key="stats_schema")
    st.checkbox("CASCADE (incluir índices)", value=True, key="stats_schema_cascade")

    # Mensaje persistente previo (si existe)
    if st.session_state.get("schema_success_msg"):
        st.success(st.session_state.schema_success_msg)
        if st.button("Ocultar mensaje de éxito", key="btn_hide_schema_msg"):
            st.session_state.schema_success_msg = ""
            st.session_state.schema_last_df = None
            st.experimental_rerun()

    # Botón principal
    if st.button("Recalcular estadísticas del schema", key="btn_schema_stats"):
        schema_name = (st.session_state.get("stats_schema") or "").strip()
        cascade = bool(st.session_state.get("stats_schema_cascade", True))

        if not schema_name:
            st.warning("⚠️ Debes ingresar el nombre del schema.")
        else:
            try:
                gather_schema_stats(schema_name, cascade)
                st.session_state.schema_success_msg = (
                    f"✅ Estadísticas recalculadas correctamente para el esquema {schema_name}."
                )
                st.balloons()
                st.session_state.schema_last_df = get_schema_stats_status(schema_name)
            except Exception as e:
                st.error(f"❌ Error al recalcular estadísticas: {e}")

    # Tabla de verificación persistente
    df_status = st.session_state.get("schema_last_df")
    if df_status is not None:
        if not df_status.empty:
            st.caption("📊 Tablas del esquema y su última fecha de análisis (LAST_ANALYZED):")
            st.dataframe(df_status, use_container_width=True)
        else:
            st.info("No se encontraron tablas o no hay estadísticas registradas (LAST_ANALYZED NULL).")



