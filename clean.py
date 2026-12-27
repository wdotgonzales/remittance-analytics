"""Clean the raw payments CSVs in ./data/raw and write them to ./data/clean.

Run from the project root, because the paths are relative.
"""

from pathlib import Path

import pandas as pd

RAW_DIR = Path("./data/raw")
CLEAN_DIR = Path("./data/clean")


def load_raw(name):
    """Read one raw CSV by table name."""
    return pd.read_csv(RAW_DIR / f"{name}.csv")


def save_clean(df, name):
    """Write a cleaned table, creating the output folder if needed."""
    CLEAN_DIR.mkdir(parents=True, exist_ok=True)
    df.to_csv(CLEAN_DIR / f"{name}.csv", index=False)


def normalize_text(series):
    """Trim, collapse repeated whitespace and lowercase. Missing stays missing."""
    return series.str.strip().str.replace(r"\s+", " ", regex=True).str.lower()


def fill_unknown(series):
    """Normalize text, then label blank or missing values 'unknown'."""
    return normalize_text(series).replace("", "unknown").fillna("unknown")


def parse_mixed_dates(series):
    """Parse 'YYYY-MM-DD HH:MM:SS' or day-first 'DD/MM/YYYY HH:MM'.

    Values matching neither format become NaT.
    """
    text = series.astype(str).str.strip()
    iso = pd.to_datetime(text, format="%Y-%m-%d %H:%M:%S", errors="coerce")
    day_first = pd.to_datetime(text, format="%d/%m/%Y %H:%M", errors="coerce")
    return iso.combine_first(day_first)


def clean_transactions():
    """Cleaning rules for transactions:

    1. Drop rows that are exact duplicates (every column matches).
    2. created_at: parse both date formats into one datetime column.
    3. amount_usd: remove '$' and convert to a number.
    4. status: trim, collapse whitespace, lowercase.
    5. payout_method: same as status; blank or missing becomes 'unknown'.
    """
    print("------------- CLEANING TRANSACTIONS -------------")
    df = load_raw("transactions").drop_duplicates().copy()
    print(f"Rows: {len(df):,}")
    print(f"Repeated transaction_id left: {df['transaction_id'].duplicated().sum():,}")

    df["created_at"] = parse_mixed_dates(df["created_at"])
    print(f"Missing created_at: {df['created_at'].isna().sum()}")
    print(f"Earliest Date: {df['created_at'].min()}, Latest Date: {df['created_at'].max()}")

    df["amount_usd"] = pd.to_numeric(df["amount_usd"].str.replace("$", "", regex=False))
    print(f"Total amount_usd: {df['amount_usd'].sum():,.2f}")

    df["status"] = normalize_text(df["status"])
    counts = df["status"].value_counts()
    print(
        f"completed: {counts.get('completed', 0):,}, "
        f"failed: {counts.get('failed', 0):,}, "
        f"pending: {counts.get('pending', 0):,}"
    )

    df["payout_method"] = fill_unknown(df["payout_method"])
    print(f"payout_method = unknown: {(df['payout_method'] == 'unknown').sum()}")

    save_clean(df, "transactions")


def clean_customers():
    """Cleaning rules for customers:

    1. kyc_status: trim, collapse whitespace, lowercase.
    2. channel: same; blank or missing becomes 'unknown'.
    3. email: missing values are counted and left as they are.
    4. signup_date: convert to datetime (an unreadable value raises an error).
    """
    print("------------- CLEANING CUSTOMERS -------------")
    df = load_raw("customers")
    print(f"Customers Rows: {len(df):,}")

    df["kyc_status"] = normalize_text(df["kyc_status"])
    counts = df["kyc_status"].value_counts()
    print(
        f"Verified: {counts.get('verified', 0):,}, "
        f"Pending: {counts.get('pending', 0):,}, "
        f"Rejected: {counts.get('rejected', 0):,}"
    )

    df["channel"] = fill_unknown(df["channel"])
    print(f"Unknown Channel: {(df['channel'] == 'unknown').sum()}")
    print(f"Missing email: {df['email'].isna().sum()}")

    df["signup_date"] = pd.to_datetime(df["signup_date"])
    print(f"Missing Sign Up Date: {df['signup_date'].isna().sum()}")

    save_clean(df, "customers")


def clean_corridors():
    """Cleaning rules for corridors: none, the data is copied as is."""
    print("------------- CLEANING CORRIDORS -------------")
    df = load_raw("corridors")
    print(f"Rows: {len(df):,}")
    save_clean(df, "corridors")


def clean_fx_rates():
    """Cleaning rules for FX rates: convert rate_date to datetime."""
    print("------------- CLEANING FX RATES -------------")
    df = load_raw("fx_rates")
    df["rate_date"] = pd.to_datetime(df["rate_date"])
    print(f"Rows: {len(df):,}")
    print(f"Missing Rate Date: {df['rate_date'].isna().sum()}")
    save_clean(df, "fx_rates")


def clean_support_tickets():
    """Cleaning rules for support tickets: convert created_at to datetime."""
    print("------------- CLEANING SUPPORT TICKETS -------------")
    df = load_raw("support_tickets")
    df["created_at"] = pd.to_datetime(df["created_at"])
    print(f"Rows: {len(df):,}")
    print(f"Missing Created At: {df['created_at'].isna().sum()}")
    save_clean(df, "support_tickets")


def main():
    clean_transactions()
    clean_customers()
    clean_corridors()
    clean_fx_rates()
    clean_support_tickets()


if __name__ == "__main__":
    main()