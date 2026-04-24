import sqlite3
import os

def fix_database():
    db_path = "backend/playbuddy.db"
    if not os.path.exists(db_path):
        print(f"Database not found at {db_path}")
        return

    conn = sqlite3.connect(db_path)
    cursor = conn.cursor()
    
    column_name = "successful_meetup_count"
    column_type = "INTEGER DEFAULT 0"
    
    try:
        print(f"Attempting to add column '{column_name}' to 'users' table...")
        cursor.execute(f"ALTER TABLE users ADD COLUMN {column_name} {column_type}")
        conn.commit()
        print("Successfully added column.")
    except sqlite3.OperationalError as e:
        if "duplicate column name" in str(e):
            print(f"Column '{column_name}' already exists.")
        else:
            print(f"Error: {e}")
    finally:
        conn.close()

def verify_schema():
    db_path = "backend/playbuddy.db"
    conn = sqlite3.connect(db_path)
    cursor = conn.cursor()
    cursor.execute("PRAGMA table_info(users)")
    columns = [row[1] for row in cursor.fetchall()]
    conn.close()
    
    print("\nCurrent 'users' table columns:")
    for col in columns:
        print(f"- {col}")
    
    if "successful_meetup_count" in columns:
        print("\n✅ Verification SUCCESS: 'successful_meetup_count' exists in database.")
    else:
        print("\n❌ Verification FAILED: 'successful_meetup_count' is still missing.")

if __name__ == "__main__":
    fix_database()
    verify_schema()
