"""Synthetic remittance data (senders abroad -> Philippines). All values are invented.
Run: pip install numpy pandas faker && python generate_data.py
Writes messy CSVs to data/raw/ and a PostgreSQL loader, load_raw.sql."""
from pathlib import Path
import numpy as np
import pandas as pd
from faker import Faker

SEED, N_CUST = 42, 6000
rng = np.random.default_rng(SEED)
fake = Faker(); Faker.seed(SEED)
START, END = pd.Timestamp("2025-01-01"), pd.Timestamp("2026-11-30")

# corridor, currency, PHP per unit, customer share, flat fee (USD), FX margin, partner cost %
C = pd.DataFrame([
 ("US-PH","USD",57.0,.28,3.99,.012,.006), ("SG-PH","SGD",43.0,.14,3.00,.009,.005),
 ("AE-PH","AED",15.5,.16,4.50,.015,.009), ("SA-PH","SAR",15.2,.12,4.50,.016,.010),
 ("HK-PH","HKD",7.3,.10,2.50,.008,.004), ("JP-PH","JPY",0.38,.07,5.00,.018,.011),
 ("GB-PH","GBP",74.0,.05,2.99,.011,.006), ("CA-PH","CAD",41.0,.05,3.99,.013,.007),
 ("AU-PH","AUD",37.0,.03,3.99,.014,.008)],
 columns=["corridor_id","currency","base_rate","share","flat_fee_usd","fx_margin_pct","partner_cost_pct"])

days = pd.date_range(START, END)
fx = pd.concat([pd.DataFrame({"rate_date": days, "currency": r.currency,
     "mid_rate_php": (r.base_rate*np.exp(np.cumsum(rng.normal(0,.003,len(days))))).round(4)})
     for r in C.itertuples()], ignore_index=True)

# customers
signup = START + pd.to_timedelta(rng.integers(0, len(days)-30, N_CUST), unit="D")
cust = pd.DataFrame({
 "customer_id": np.arange(1, N_CUST+1),
 "full_name": [fake.name() for _ in range(N_CUST)],
 "email": [fake.email() for _ in range(N_CUST)],
 "corridor_id": rng.choice(C.corridor_id, N_CUST, p=C.share),
 "signup_date": signup,
 "channel": rng.choice(["organic","referral","paid_social","agent"], N_CUST, p=[.35,.25,.25,.15]),
 "kyc_status": rng.choice(["verified","pending","rejected"], N_CUST, p=[.90,.07,.03])})

# transactions: churn by channel, payday and holiday seasonality
season = np.where(days.month==12, 1.5, np.where(days.month>=9, 1.2, 1.0))
payday = np.where(days.day.isin([1,14,15,16,29,30,31]), 1.8, 1.0)
weight = season*payday
monthly_churn = {"organic":.07,"referral":.05,"paid_social":.14,"agent":.09}
rows = []
for c in cust.itertuples():
    if c.kyc_status == "rejected": continue
    first = (c.signup_date - START).days
    life = int(rng.geometric(monthly_churn[c.channel])*30)
    last = min(first+life, len(days))
    n = 1 + rng.poisson(1.3*(last-first)/30)
    w = weight[first:last]
    for i in rng.choice(np.arange(first,last), size=n, p=w/w.sum()):
        rows.append((c.customer_id, c.corridor_id, days[i], c.kyc_status))
t = pd.DataFrame(rows, columns=["customer_id","corridor_id","day","kyc"])
t = t.merge(C.drop(columns="share"), on="corridor_id").merge(
    fx, left_on=["day","currency"], right_on=["rate_date","currency"])
n = len(t)
t["created_at"] = t.day + pd.to_timedelta(rng.integers(0, 86400, n), unit="s")
t["payout_method"] = rng.choice(["bank","ewallet","cash_pickup"], n, p=[.45,.40,.15])
t["amount_usd"] = rng.lognormal(np.log(220), .7, n).clip(10, 5000).round(2)

# fraud patterns: structuring bursts just under 1,000 USD
burst = []
for cid in rng.choice(t.customer_id.unique(), 40, replace=False):
    base = t[t.customer_id==cid].iloc[0]
    for k in range(int(rng.integers(5,10))):
        r = base.copy()
        r["amount_usd"] = round(float(rng.uniform(940,999)),2)
        r["created_at"] = base.day + pd.Timedelta(minutes=int(600+k*7))
        burst.append(r)
t = pd.concat([t, pd.DataFrame(burst)], ignore_index=True).sort_values("created_at").reset_index(drop=True)
n = len(t)
amt = t.amount_usd.astype(float)

# status: failure depends on KYC, payout method, corridor, and an outage window
p_fail = (.035 + .03*(t.payout_method=="bank") + .25*(t.kyc=="pending")
          + .02*t.corridor_id.isin(["SA-PH","AE-PH"])
          + .20*((t.payout_method=="ewallet") & t.day.between("2026-08-10","2026-08-16")))
u = rng.random(n)
t["status"] = np.where(u < p_fail, "failed", np.where(u < p_fail+.015, "pending", "completed"))
reasons = rng.choice(["invalid_account","insufficient_funds","partner_timeout","compliance_hold"], n, p=[.35,.25,.25,.15])
reasons = np.where(t.kyc=="pending", "kyc_incomplete", reasons)
reasons = np.where((t.payout_method=="ewallet") & t.day.between("2026-08-10","2026-08-16"), "partner_timeout", reasons)
t["failure_reason"] = np.where(t.status=="failed", reasons, None)

usd_php = fx[fx.currency=="USD"].set_index("rate_date").mid_rate_php
t["send_amount"] = (amt*t.day.map(usd_php)/t.mid_rate_php).round(2)
t["fee_usd"] = t.flat_fee_usd + np.where(amt>500, (amt*.002).round(2), 0)
t["applied_rate_php"] = (t.mid_rate_php*(1-t.fx_margin_pct)).round(4)
t["partner_cost_usd"] = (amt*t.partner_cost_pct + .80).round(2)
t.insert(0, "transaction_id", np.arange(1, n+1))
tx = t[["transaction_id","customer_id","corridor_id","created_at","payout_method","amount_usd",
        "send_amount","currency","applied_rate_php","fee_usd","partner_cost_usd","status","failure_reason"]].copy()

# support tickets, mostly from failed or pending transfers
p_tk = np.where(tx.status=="failed", .35, np.where(tx.status=="pending", .25, .01))
tk = tx.loc[rng.random(n)<p_tk, ["transaction_id","customer_id","created_at"]].copy()
tk["created_at"] += pd.to_timedelta(rng.exponential(12, len(tk)), unit="h")
tk["created_at"] = tk.created_at.dt.floor("s")
tk["category"] = rng.choice(["where_is_my_money","refund","kyc","fx_rate","other"], len(tk), p=[.45,.2,.15,.1,.1])
tk.insert(0, "ticket_id", np.arange(1, len(tk)+1))

# deliberate mess
def pick(df, frac): return df.sample(frac=frac, random_state=int(rng.integers(1e6))).index
tx["created_at"] = tx.created_at.dt.strftime("%Y-%m-%d %H:%M:%S").astype(object)
i = pick(tx, .08); tx.loc[i,"created_at"] = pd.to_datetime(tx.loc[i,"created_at"]).dt.strftime("%d/%m/%Y %H:%M")
tx["amount_usd"] = tx.amount_usd.astype(float).map(lambda v: f"{v:.2f}").astype(object)
i = pick(tx, .03); tx.loc[i,"amount_usd"] = "$" + tx.loc[i,"amount_usd"]
tx.loc[pick(tx,.05),"status"] = tx.status.str.upper()
tx.loc[pick(tx,.02),"status"] = " " + tx.status + " "
tx.loc[pick(tx,.01),"payout_method"] = None
tx = pd.concat([tx, tx.sample(frac=.015, random_state=1)], ignore_index=True)
cust.loc[pick(cust,.04),"email"] = None
cust.loc[pick(cust,.10),"kyc_status"] = cust.kyc_status.str.title()
cust.loc[pick(cust,.06),"channel"] = None

out = Path("data/raw"); out.mkdir(parents=True, exist_ok=True)
tables = {"customers":cust, "corridors":C.drop(columns=["share","base_rate"]),
          "fx_rates":fx, "transactions":tx, "support_tickets":tk}
sql = ["CREATE SCHEMA IF NOT EXISTS raw;"]
for name, df in tables.items():
    df.to_csv(out/f"{name}.csv", index=False)
    cols = ", ".join(f"{c} TEXT" for c in df.columns)
    sql += [f"DROP TABLE IF EXISTS raw.{name};", f"CREATE TABLE raw.{name} ({cols});",
            f"\\copy raw.{name} FROM 'data/raw/{name}.csv' WITH (FORMAT csv, HEADER true)"]
    print(f"{name}: {len(df):,} rows")
Path("load_raw.sql").write_text("\n".join(sql)+"\n")
