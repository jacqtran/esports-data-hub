"""Build (or rebuild) the web app's database from Checkpoint3-script.sql.

    python init_db.py

Creates Checkpoint3-dbase.sqlite3 by running Checkpoint3-script.sql: the schema,
the sample data, and Statements 1-33 (which also create the PlayerMatchStats
and TeamMatchResults views and the calc_kda_after_insert trigger).

Checkpoint2-dbase.sqlite3 is never touched.
"""
import os
import sqlite3

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DB_PATH = os.path.join(BASE_DIR, "Checkpoint3-dbase.sqlite3")
SCRIPT_PATH = os.path.join(BASE_DIR, "Checkpoint3-script.sql")


def build_database(db_path=DB_PATH):
    if os.path.exists(db_path):
        os.remove(db_path)
    with open(SCRIPT_PATH, encoding="utf-8") as f:
        # Lines like ".headers on" / ".mode column" are sqlite3 shell commands,
        # not SQL, so skip them when running the script from Python.
        script = "\n".join(line for line in f.read().splitlines()
                           if not line.lstrip().startswith("."))
    conn = sqlite3.connect(db_path)
    try:
        conn.execute("PRAGMA foreign_keys = ON;")
        conn.executescript(script)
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
