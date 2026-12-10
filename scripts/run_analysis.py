"""Load the raw CSV into SQLite, run the SQL files, save results and charts.

Usage:  python scripts/run_analysis.py
"""
import sqlite3
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / "data" / "hotels.csv"
SQL = ROOT / "sql"
OUT = ROOT / "results"
CHARTS = ROOT / "charts"
OUT.mkdir(exist_ok=True)
CHARTS.mkdir(exist_ok=True)

ACCENT = "#c2410c"   # one highlight colour
BASE = "#cbd5e1"     # everything else is muted
INK = "#1f2937"
MUTED = "#6b7280"

plt.rcParams.update({
    "font.family": "DejaVu Sans",
    "font.size": 11,
    "axes.edgecolor": "#d1d5db",
    "axes.labelcolor": MUTED,
    "xtick.color": MUTED,
    "ytick.color": MUTED,
})


def load(conn):
    raw = pd.read_csv(DATA, na_values=["NULL"])
    raw.to_sql("raw_bookings", conn, if_exists="replace", index=False)
    conn.executescript((SQL / "01_clean.sql").read_text())
    n_raw = len(raw)
    n_clean = conn.execute("SELECT COUNT(*) FROM bookings").fetchone()[0]
    print(f"raw rows: {n_raw:,} | clean rows: {n_clean:,} | removed: {n_raw - n_clean:,}")


def run_file(conn, filename):
    results = {}
    for block in (SQL / filename).read_text().split("-- name:")[1:]:
        name, query = block.split("\n", 1)
        name = name.strip()
        df = pd.read_sql_query(query, conn)
        df.to_csv(OUT / f"{name}.csv", index=False)
        results[name] = df
        print(f"\n== {name} ==\n{df.to_string(index=False)}")
    return results


def titled(fig, ax, title, subtitle):
    fig.text(0.03, 0.95, title, fontsize=16, fontweight="bold", color=INK, va="top")
    fig.text(0.03, 0.865, subtitle, fontsize=11, color=MUTED, va="top")
    ax.spines[["top", "right", "left"]].set_visible(False)
    ax.tick_params(left=False)


def footer(fig):
    fig.text(0.03, 0.025, "Data: Hotel Booking Demand (Antonio et al., 2019), 117,398 bookings, Jul 2015 - Aug 2017",
             fontsize=8.5, color=MUTED)


def chart_lead_time(r):
    l = r["q3_lead_time_cancellation"]
    labels = ["0-7 days", "8-30 days", "31-90 days", "91-180 days", "180+ days"]
    colors = [BASE, BASE, BASE, ACCENT, ACCENT]
    fig, ax = plt.subplots(figsize=(10, 5.6))
    fig.subplots_adjust(top=0.76, bottom=0.14, left=0.04, right=0.97)
    bars = ax.bar(labels, l.cancel_rate_pct, color=colors, width=0.62)
    for b, v, c in zip(bars, l.cancel_rate_pct, colors):
        ax.text(b.get_x() + b.get_width() / 2, v + 1.2, f"{v:.0f}%", ha="center",
                fontsize=13, fontweight="bold", color=ACCENT if c == ACCENT else MUTED)
    ax.set_yticks([])
    ax.set_ylim(0, 68)
    ax.set_xlabel("How far ahead the booking was made")
    titled(fig, ax, "The earlier guests book, the more likely they cancel",
           "Cancellation rate by booking lead time. Bookings made 90+ days out cancel 4-6x more than last-minute ones.")
    footer(fig)
    fig.savefig(CHARTS / "01_lead_time_cancellation.png", dpi=170)
    plt.close(fig)


def chart_scenario(s):
    sc = s["s2_scenarios"]
    lost = sc.revenue_lost_today.iloc[0] / 1e6
    vals = sc.revenue_protected / 1e6
    labels = ["Revenue lost today\n(90+ day bookings,\nno deposit)",
              "Deposit kept only\n(guests cancel\nas before)",
              "Deposit + 10%\nfewer cancellations",
              "Deposit + 25%\nfewer cancellations"]
    fig, ax = plt.subplots(figsize=(10, 5.6))
    fig.subplots_adjust(top=0.76, bottom=0.2, left=0.04, right=0.97)
    allv = [lost] + list(vals)
    colors = [BASE, ACCENT, ACCENT, ACCENT]
    alphas = [1, 1, 0.65, 0.4]
    for i, (v, c, a) in enumerate(zip(allv, colors, alphas)):
        ax.bar(i, v, color=c, alpha=a, width=0.6)
        ax.text(i, v + 0.12, f"€{v:.1f}m", ha="center", fontsize=14, fontweight="bold",
                color=MUTED if i == 0 else ACCENT)
    ax.set_xticks(range(4), labels, fontsize=10)
    ax.set_yticks([])
    ax.set_ylim(0, lost * 1.18)
    titled(fig, ax, "A first-night deposit on early bookings protects €1.6m-2.9m",
           "Revenue protected over 26 months if bookings made 90+ days ahead pay the first night non-refundable.")
    footer(fig)
    fig.savefig(CHARTS / "02_deposit_scenario.png", dpi=170)
    plt.close(fig)


def chart_channels(r):
    c = r["q4_channel_mix"]
    c = c[c.market_segment.isin(["Online TA", "Offline TA/TO", "Direct", "Groups", "Corporate"])]
    c = c.sort_values("cancel_rate_pct")
    fig, ax = plt.subplots(figsize=(10, 5.6))
    fig.subplots_adjust(top=0.76, bottom=0.14, left=0.16, right=0.95)
    colors = [ACCENT if s in ("Direct", "Online TA") else BASE for s in c.market_segment]
    bars = ax.barh(c.market_segment, c.cancel_rate_pct, color=colors, height=0.6)
    for b, v, adr, col in zip(bars, c.cancel_rate_pct, c.avg_adr, colors):
        ax.text(v + 1, b.get_y() + b.get_height() / 2, f"{v:.0f}% cancel  ·  €{adr:.0f} ADR",
                va="center", fontsize=11, color=INK if col == ACCENT else MUTED,
                fontweight="bold" if col == ACCENT else "normal")
    ax.set_xticks([])
    ax.set_xlim(0, 95)
    ax.spines["bottom"].set_visible(False)
    ax.tick_params(axis="y", labelsize=12)
    titled(fig, ax, "Direct bookings pay the same rate as OTAs but cancel less than half as often",
           "Cancellation rate and average daily rate (ADR) by booking channel.")
    footer(fig)
    fig.savefig(CHARTS / "03_channel_cancellation.png", dpi=170)
    plt.close(fig)


def chart_seasonality(r):
    s = r["q2_seasonality"]
    fig, ax = plt.subplots(figsize=(10, 5.6))
    fig.subplots_adjust(top=0.76, bottom=0.12, left=0.07, right=0.88)
    months = [m[:3] for m in s[s.hotel == "City Hotel"].arr_month]
    for hotel, color, lw in [("City Hotel", BASE, 2.5), ("Resort Hotel", ACCENT, 3)]:
        d = s[s.hotel == hotel]
        ax.plot(months, d.avg_adr, color=color, lw=lw)
        ax.text(11.2, d.avg_adr.iloc[-1], hotel, va="center", color=color if color == ACCENT else MUTED,
                fontweight="bold")
    res = s[s.hotel == "Resort Hotel"]
    ax.annotate("€184 in Aug", (7, res.avg_adr.iloc[7]), xytext=(8.2, 175), color=ACCENT, fontweight="bold",
                arrowprops=dict(arrowstyle="-", color=ACCENT))
    ax.annotate("€50 in Jan", (0, res.avg_adr.iloc[0]), xytext=(0.6, 38), color=ACCENT, fontweight="bold")
    ax.set_ylabel("Average daily rate (€)")
    ax.grid(axis="y", alpha=0.25)
    ax.set_ylim(30, 195)
    titled(fig, ax, "The resort's rate swings 3.7x across the year",
           "Average daily rate by arrival month. The city hotel stays in a much narrower band.")
    footer(fig)
    fig.savefig(CHARTS / "04_seasonality_adr.png", dpi=170)
    plt.close(fig)


if __name__ == "__main__":
    conn = sqlite3.connect(":memory:")
    load(conn)
    r = run_file(conn, "02_analysis.sql")
    s = run_file(conn, "03_scenario.sql")
    for old in CHARTS.glob("*.png"):
        old.unlink()
    chart_lead_time(r)
    chart_scenario(s)
    chart_channels(r)
    chart_seasonality(r)
    print("\nResults saved to results/, charts saved to charts/")
