import pandas as pd
import mysql.connector
from pathlib import Path
from datetime import datetime
import numpy as np

BASE_DIR = Path(__file__).resolve().parent.parent
CSV_PATH = BASE_DIR / "data" / "processed" / "olist_master_mysql.csv"

df = pd.read_csv(CSV_PATH)

date_columns = [
    "order_purchase_timestamp",
    "order_approved_at",
    "order_delivered_carrier_date",
    "order_delivered_customer_date",
    "order_estimated_delivery_date",
    "shipping_limit_date"
]

for col in date_columns:
    df[col] = pd.to_datetime(df[col], errors="coerce")

df = df.replace({np.nan: None, pd.NaT: None})

flag_columns = [
    "carrier_before_approval_flag",
    "carrier_before_purchase_flag",
    "carrier_after_delivery_flag",
    "zero_freight_flag",
    "zero_weight_flag",
    "missing_category_flag"
]

for col in flag_columns:
    df[col] = df[col].map(
        {True: 1, False: 0, "True": 1, "False": 0, 1: 1, 0: 0}
    )

# Connect to MySQL
conn = mysql.connector.connect(
    host="localhost",
    user="root",
    password="root",
    database="olist_ecommerce"
)

cursor = conn.cursor()

# Get exact table column order
cursor.execute("DESCRIBE olist_master")
columns = [row[0] for row in cursor.fetchall()]

# Prepare INSERT query
column_names = ", ".join(f"`{col}`" for col in columns)
placeholders = ", ".join(["%s"] * len(columns))

insert_query = f"""
INSERT INTO olist_master ({column_names})
VALUES ({placeholders})
"""

# Prepare rows in table column order
df = df[columns]

def clean_value(value):
    if pd.isna(value):
        return None
    if isinstance(value, np.generic):
        value = value.item()
    if isinstance(value, pd.Timestamp):
        return value.to_pydatetime()
    if isinstance(value, str) and value.strip() == "":
        return None
    return value

rows = [
    tuple(clean_value(value) for value in row)
    for row in df.itertuples(index=False, name=None)
]

# Insert in batches
batch_size = 5000
total_rows = len(rows)

try:
    for start in range(0, total_rows, batch_size):
        batch = rows[start:start + batch_size]

        cursor.executemany(insert_query, batch)
        conn.commit()

        inserted = min(start + len(batch), total_rows)
        print(f"Inserted: {inserted}/{total_rows}")

    print("\nImport completed successfully!")

    cursor.execute("SELECT COUNT(*) FROM olist_master")
    print("MySQL Total Rows:", cursor.fetchone()[0])

except Exception as e:
    conn.rollback()
    print("Import failed:", e)

finally:
    cursor.close()
    conn.close()
