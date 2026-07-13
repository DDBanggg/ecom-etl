import csv
import sys
from pathlib import Path
from collections import Counter

import psycopg2.extras as extras
from dotenv import load_dotenv

# ==============================
# 1. PROJECT PATH CONFIG
# ==============================

PROJECT_ROOT = Path(__file__).resolve().parent.parent
SCRIPT_DIR = Path(__file__).resolve().parent

sys.path.append(str(PROJECT_ROOT))

from db_connect import get_db_connection

DATA_DIR = PROJECT_ROOT / "data"

CHECKPOINT_DIR = PROJECT_ROOT / "checkpoints" / "simulator"
CHECKPOINT_DIR.mkdir(exist_ok=True)

load_dotenv(PROJECT_ROOT / ".env")

BATCH_SIZE = 10000
LOG_EVERY = 100000


# ==============================
# 2. CHECKPOINT FUNCTIONS
# ==============================

def get_checkpoint(file_name):
    checkpoint_file = CHECKPOINT_DIR / f"{file_name}.txt"

    if checkpoint_file.exists():
        try:
            return int(checkpoint_file.read_text().strip())
        except ValueError:
            return 0

    return 0


def save_checkpoint(file_name, line_number):
    checkpoint_file = CHECKPOINT_DIR / f"{file_name}.txt"
    checkpoint_file.write_text(str(line_number))


# ==============================
# 3. DATABASE FUNCTIONS
# ==============================

def load_events(cur, events_batch):
    query = """
        INSERT INTO user_events (
            event_time,
            event_type,
            product_id,
            category_id,
            category_code,
            brand,
            price,
            user_id,
            user_session
        )
        VALUES %s
    """
    extras.execute_values(cur, query, events_batch)


def init_inventory(cur, unique_products):
    if not unique_products:
        return

    query = """
        INSERT INTO products_inventory (product_id, stock_quantity)
        VALUES %s
        ON CONFLICT (product_id) DO NOTHING
    """

    values = [(pid, 10000) for pid in unique_products]
    extras.execute_values(cur, query, values)


def deduct_inventory(cur, purchase_counts):
    if not purchase_counts:
        return

    query = """
        UPDATE products_inventory AS p
        SET stock_quantity = p.stock_quantity - nv.sold_qty,
            last_updated = CURRENT_TIMESTAMP
        FROM (VALUES %s) AS nv(product_id, sold_qty)
        WHERE p.product_id = nv.product_id::bigint
    """

    values = list(purchase_counts.items())
    extras.execute_values(cur, query, values)


# ==============================
# 4. PROCESS CSV FILE
# ==============================

def process_file(conn, file_path):
    file_path = Path(file_path)
    file_name = file_path.name

    start_line = get_checkpoint(file_name)

    print(f"Processing file: {file_name}")
    print(f"CSV path: {file_path}")
    print(f"Checkpoint starts at line: {start_line}")

    cur = conn.cursor()

    try:
        with file_path.open("r", encoding="utf-8") as f:
            reader = csv.DictReader(f)

            for _ in range(start_line):
                next(reader, None)

            current_line = start_line
            last_log_line = start_line

            batch_events = []
            batch_products = set()
            batch_purchases = Counter()

            for row in reader:
                current_line += 1

                event_time = row["event_time"]
                event_type = row["event_type"]
                pid = row["product_id"] or None
                category_id = row["category_id"] or None
                category_code = row["category_code"] or None
                brand = row["brand"] or None
                price = row["price"] or 0
                user_id = row["user_id"] or None
                user_session = row["user_session"] or None

                batch_events.append((
                    event_time,
                    event_type,
                    pid,
                    category_id,
                    category_code,
                    brand,
                    price,
                    user_id,
                    user_session
                ))

                if pid:
                    batch_products.add(pid)

                    if event_type == "purchase":
                        batch_purchases[pid] += 1

                if len(batch_events) >= BATCH_SIZE:
                    try:
                        load_events(cur, batch_events)
                        init_inventory(cur, batch_products)
                        deduct_inventory(cur, batch_purchases)

                        conn.commit()
                        save_checkpoint(file_name, current_line)

                        if current_line - last_log_line >= LOG_EVERY:
                            print(f"Processed {current_line:,} lines")
                            last_log_line = current_line

                        batch_events.clear()
                        batch_products.clear()
                        batch_purchases.clear()

                    except Exception as e:
                        conn.rollback()
                        print(f"Error at line {current_line}: {e}")
                        return

            if batch_events:
                try:
                    load_events(cur, batch_events)
                    init_inventory(cur, batch_products)
                    deduct_inventory(cur, batch_purchases)

                    conn.commit()
                    save_checkpoint(file_name, current_line)

                    print(f"Completed file: {file_name}")
                    print(f"Total processed lines: {current_line:,}")

                except Exception as e:
                    conn.rollback()
                    print(f"Error at final batch: {e}")

    finally:
        cur.close()


# ==============================
# 5. MAIN RUNNER
# ==============================

def run():
    if len(sys.argv) < 2:
        print("Usage: python scripts/data_simulator.py <csv_file>")
        print("Example: python scripts/data_simulator.py 2019-Oct.csv")
        return

    csv_name = sys.argv[1]
    file_path = DATA_DIR / csv_name

    print("Config")
    print(f"Project root: {PROJECT_ROOT}")
    print(f"Data dir: {DATA_DIR}")
    print(f"Checkpoint dir: {CHECKPOINT_DIR}")
    print(f"Selected CSV: {file_path}")

    if not file_path.exists():
        print(f"CSV file not found: {file_path}")
        return

    conn = None

    try:
        print("Connecting to database...")
        conn = get_db_connection()
        print("Database connected")

        process_file(conn, file_path)

    except Exception as e:
        print(f"System error: {e}")

    finally:
        if conn:
            conn.close()
            print("Database connection closed")


if __name__ == "__main__":
    run()
