"""Database helpers for the Esports Data Hub web app.

Every query goes through query()/execute(), which:
  * always pass user input as parameters (the `?` placeholders), never by
    building SQL strings, so input can't change the SQL (no SQL injection)
  * record the SQL + parameters so each page can show "Queries run" in the demo
"""
import os
import sqlite3

from flask import g

from init_db import DB_PATH, build_database


def get_db():
    if "db" not in g:
        if not os.path.exists(DB_PATH):
            build_database()
        conn = sqlite3.connect(DB_PATH)
        conn.row_factory = sqlite3.Row
        # SQLite leaves foreign keys OFF by default, so turn them on for every
        # connection. Without this, ON DELETE CASCADE / SET NULL do nothing.
        conn.execute("PRAGMA foreign_keys = ON;")
        g.db = conn
        g.queries = []
    return g.db


def close_db(_exc=None):
    conn = g.pop("db", None)
    if conn is not None:
        conn.close()


def _log(sql, params, write=False):
    g.setdefault("queries", []).append({"sql": _clean(sql), "params": list(params), "write": write})


def _clean(sql):
    lines = [line.rstrip() for line in sql.strip("\n").splitlines()]
    indent = min((len(l) - len(l.lstrip()) for l in lines if l.strip()), default=0)
    return "\n".join(l[indent:] for l in lines)


def query(sql, params=(), one=False, log=True):
    """Run a SELECT and return a list of rows (or one row / None)."""
    if log:
        _log(sql, params)
    cur = get_db().execute(sql, params)
    rows = cur.fetchall()
    cur.close()
    if one:
        return rows[0] if rows else None
    return rows


def execute(sql, params=()):
    """Run an INSERT/UPDATE/DELETE. Returns the number of rows changed.
    Does NOT commit: the caller commits so several statements can form one
    transaction (see transaction())."""
    _log(sql, params, write=True)
    cur = get_db().execute(sql, params)
    changed = cur.rowcount
    cur.close()
    return changed


class transaction:
    """with transaction(): ...  -> commits if the block succeeds, rolls back if
    it raises (e.g. a foreign key or primary key violation)."""

    def __enter__(self):
        return get_db()

    def __exit__(self, exc_type, exc, tb):
        conn = get_db()
        if exc_type is None:
            conn.commit()
        else:
            conn.rollback()
        return False


# Tables use INT PRIMARY KEY (not INTEGER), so SQLite won't auto-assign ids.
# Table/column names here only ever come from the code, never from the user.
_ID_COLUMNS = {
    "Player": "player_id",
    "Team": "team_id",
    "Match": "match_id",
    "Tournament": "tournament_id",
    "Sponsor": "sponsor_id",
}


def next_id(table):
    col = _ID_COLUMNS[table]
    row = query(f"SELECT COALESCE(MAX({col}), 0) + 1 AS next_id FROM {table}", one=True)
    return row["next_id"]
