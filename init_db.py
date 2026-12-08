"""Build (or rebuild) the web app's database from the SQL files.

    python init_db.py

Creates esports-app.sqlite3 by running, in order:
  1. reset-database.sql   - schema + original Checkpoint 2 sample data
  2. sql/demo-data.sql    - extra teams, players, tournaments, matches, stats
  3. sql/app-objects.sql  - PlayerMatchStats + TeamMatchResults views, KDA trigger

Checkpoint2-dbase.sqlite3 is never touched.
"""
import os
import sqlite3

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DB_PATH = os.path.join(BASE_DIR, "esports-app.sqlite3")
SQL_FILES = [
    os.path.join(BASE_DIR, "reset-database.sql"),
    os.path.join(BASE_DIR, "sql", "demo-data.sql"),
    os.path.join(BASE_DIR, "sql", "app-objects.sql"),
]


def build_database(db_path=DB_PATH):
    if os.path.exists(db_path):
        os.remove(db_path)
    conn = sqlite3.connect(db_path)
    try:
        conn.execute("PRAGMA foreign_keys = ON;")
        for path in SQL_FILES:
            with open(path, encoding="utf-8") as f:
                conn.executescript(f.read())
        conn.commit()
    finally:
        conn.close()


if __name__ == "__main__":
    build_database()
    conn = sqlite3.connect(DB_PATH)
    for table in ["Game", "Tournament", "Team", "Player", "Sponsor", "Match", "Played_by"]:
        count = conn.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]
        print(f"{table:<12} {count} rows")
    conn.close()
    print(f"\nBuilt {DB_PATH}")
