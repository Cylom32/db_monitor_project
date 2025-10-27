import altair as alt
import pandas as pd

def cpu_line_chart(history_df):
    return (
        alt.Chart(history_df)
        .mark_line(color="red")
        .encode(
            x="time:T",
            y=alt.Y("cpu_utilization_pct:Q", scale=alt.Scale(domain=[0, 100])),
            tooltip=["time:T", "cpu_utilization_pct:Q"]
        )
        .properties(height=300)
    )

def ts_bar_chart(ts_df):
    return (
        alt.Chart(ts_df)
        .mark_bar()
        .encode(
            x=alt.X("used_pct:Q", title="% usado", scale=alt.Scale(domain=[0, 100])),
            y=alt.Y("tablespace_name:N", title="Tablespace", sort="-x"),
            color=alt.condition(
                alt.datum.used_pct >= 85, alt.value("#d93025"), alt.value("#1a73e8")
            ),
            tooltip=[
                alt.Tooltip("tablespace_name:N", title="Tablespace"),
                alt.Tooltip("used_mb:Q", title="Usado (MB)", format=".2f"),
                alt.Tooltip("size_mb:Q", title="Tamaño (MB)", format=".2f"),
                alt.Tooltip("free_mb:Q", title="Libre (MB)", format=".2f"),
                alt.Tooltip("used_pct:Q", title="% usado", format=".2f"),
            ],
        )
        .properties(height=300)
    )

def temp_bar_chart(temp_df):
    return (
        alt.Chart(temp_df)
        .mark_bar()
        .encode(
            x=alt.X("used_pct:Q", title="% usado", scale=alt.Scale(domain=[0, 100])),
            y=alt.Y("tablespace_name:N", title="TEMP Tablespace", sort="-x"),
            color=alt.condition(
                alt.datum.used_pct >= 85, alt.value("#d93025"), alt.value("#34a853")
            ),
            tooltip=[
                alt.Tooltip("tablespace_name:N", title="Tablespace"),
                alt.Tooltip("used_mb:Q", title="Usado (MB)", format=".2f"),
                alt.Tooltip("free_mb:Q", title="Libre (MB)", format=".2f"),
                alt.Tooltip("used_pct:Q", title="% usado", format=".2f"),
            ],
        )
        .properties(height=160)
    )




def memory_donut_chart(mem_df):
    """
    Donut chart para distribución de memoria SGA/PGA
    """
    sga_total = mem_df["SGA_TOTAL_BYTES"].iloc[0]
    sga_free = mem_df["SGA_FREE_BYTES"].iloc[0]
    pga_alloc = mem_df["PGA_ALLOCATED_BYTES"].iloc[0]
    pga_inuse = mem_df["PGA_INUSE_BYTES"].iloc[0]

    # Calculamos memoria usada
    sga_used = max(sga_total - sga_free, 0)
    pga_free = max(pga_alloc - pga_inuse, 0)

    data = pd.DataFrame({
        "category": ["SGA Usada", "SGA Libre", "PGA InUse", "PGA Libre"],
        "value_mb": [
            sga_used / 1024 / 1024,
            sga_free / 1024 / 1024,
            pga_inuse / 1024 / 1024,
            pga_free / 1024 / 1024
        ]
    })

    return (
        alt.Chart(data)
        .mark_arc(innerRadius=70)
        .encode(
            theta="value_mb:Q",
            color=alt.Color(
                "category:N",
                scale=alt.Scale(
                    domain=["SGA Usada", "SGA Libre", "PGA InUse", "PGA Libre"],
                    range=["#a142f4", "#9aa0a6", "#34a853", "#fbbc04"]
                )
            ),
            tooltip=["category:N", alt.Tooltip("value_mb:Q", title="MB", format=".2f")]
        )
        .properties(height=300, width=300)
    )

def backup_status_bar(summary_df):
    import altair as alt
    return (
        alt.Chart(summary_df)
        .mark_bar()
        .encode(
            x=alt.X("jobs:Q", title="Jobs (7 días)"),
            y=alt.Y("status:N", sort="-x", title="Estado"),
            tooltip=["status:N", "jobs:Q", "avg_minutes:Q"]
        )
        .properties(height=160)
    )

def topsql_bar_chart(df: pd.DataFrame, metric_col: str):
    if df is None or df.empty or metric_col not in df.columns:
        return None
    base = alt.Chart(df).mark_bar().encode(
        x=alt.X(f"{metric_col}:Q", title=metric_col),
        y=alt.Y("sql_id:N", sort="-x", title="SQL_ID"),
        tooltip=[
            "sql_id:N","parsing_schema_name:N","module:N",
            "executions:Q","cpu_time_s:Q","elapsed_time_s:Q",
            "elapsed_per_exec_s:Q","cpu_per_exec_s:Q",
            "buffer_gets:Q","disk_reads:Q","rows_processed:Q","last_active_time:T"
        ]
    )
    text = base.mark_text(align="left", dx=3).encode(
        text=alt.Text(f"{metric_col}:Q", format=".2f")
    )
    return (base + text).properties(height=220)