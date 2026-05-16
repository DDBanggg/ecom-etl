# db-connect.py
import os
import psycopg2
from dotenv import load_dotenv

# Kích hoạt đọc file .env
load_dotenv()

# --- CẤU HÌNH DATABASE TỪ .ENV ---
DB_CONFIG = {
    "host": os.getenv("POSTGRES_HOST", "localhost"),
    "port": os.getenv("POSTGRES_PORT", "5432"),
    "database": os.getenv("POSTGRES_DB"),
    "user": os.getenv("POSTGRES_USER"),
    "password": os.getenv("POSTGRES_PASSWORD")
}

def get_db_connection():
    """Tạo và trả về đối tượng kết nối database."""
    if not DB_CONFIG["database"] or not DB_CONFIG["user"]:
        raise ValueError("❌ LỖI: Không đọc được file .env hoặc thiếu thông tin Database!")

    try:
        conn = psycopg2.connect(**DB_CONFIG)
        # Tắt autocommit để tự quản lý transaction (commit/rollback) bằng tay
        conn.autocommit = False 
        return conn
    except Exception as e:
        print(f"❌ Lỗi kết nối Database: {e}")
        raise

# Đoạn code này chỉ chạy khi bạn chạy trực tiếp file database.py để test
if __name__ == "__main__":
    try:
        test_conn = get_db_connection()
        print("✅ Kết nối Database thành công! Cấu hình hoàn toàn chính xác.")
        test_conn.close()
    except Exception as e:
        print("⚠️ Vui lòng kiểm tra lại Docker hoặc file .env của bạn.")