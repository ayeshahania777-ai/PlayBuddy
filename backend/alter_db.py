import sqlite3

def upgrade_db():
    conn = sqlite3.connect("playbuddy.db")
    cursor = conn.cursor()
    
    # Try adding columns to users table
    columns = [
        ("last_name", "VARCHAR(100)"),
        ("age", "INTEGER"),
        ("gender", "VARCHAR(20)"),
        ("address_area", "VARCHAR(100)"),
        ("address_street", "VARCHAR(100)"),
        ("address_state", "VARCHAR(100)"),
        ("address_country", "VARCHAR(100)"),
        ("availability", "VARCHAR(500)"),
        ("last_active", "DATETIME")
    ]
    
    for col_name, col_type in columns:
        try:
            cursor.execute(f"ALTER TABLE users ADD COLUMN {col_name} {col_type}")
            print(f"Added column {col_name}")
        except sqlite3.OperationalError as e:
            if "duplicate column name" in str(e):
                print(f"Column {col_name} already exists")
            else:
                print(f"Error adding {col_name}: {e}")
                
    conn.commit()
    conn.close()
    
if __name__ == "__main__":
    upgrade_db()
