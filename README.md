# Esports Data Hub

CSE 111 Fall 2026 · Jacqueline Tran, Jared Gonzales

A database of esports tournaments, teams, players, matches and player stats,
with an interactive Flask web app on top of SQLite.

## Run the web app

```bash
python3 -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
python init_db.py                # builds Checkpoint3-dbase.sqlite3
python app.py                    # open http://127.0.0.1:5000
```

`app.py` also builds the database on first run if it's missing. The
**Reset demo data** button in the sidebar rebuilds it at any time.

## Files

| File | What it is |
| --- | --- |
| `Checkpoint3-script.sql` | Schema, sample data, and Statements 1–33 (including the `PlayerMatchStats` and `TeamMatchResults` views and the `calc_kda_after_insert` trigger). The app builds its database from this file. |
| `Checkpoint2-script.sql`, `Checkpoint2-dbase.sqlite3` | Checkpoint 2 submission (not used by the app) |
| `init_db.py` | Builds `Checkpoint3-dbase.sqlite3` by running `Checkpoint3-script.sql` |
| `db.py` | Connection, parameterized query helpers, transactions |
| `app.py` | Flask routes (one per menu operation) |
| `templates/`, `static/` | HTML pages and CSS |

To build the same database with the sqlite3 shell instead:
`sqlite3 Checkpoint3-dbase.sqlite3 < Checkpoint3-script.sql`

The app saves its changes into `Checkpoint3-dbase.sqlite3`, so click **Reset demo data** (or run `python init_db.py`) before committing it.

## Menu operations

**Retrieval**
- Tournament standings: join + `TeamMatchResults` view + `GROUP BY` (wins, losses, win %)
- Player leaderboard: CTE + `HAVING` + `DENSE_RANK()`, filter by game, min matches, sort column
- Player search: `LIKE` search plus country / role / team / free-agent filters
- Player profile: career totals + match log with a `CASE` performance rating
- Team profile: roster, sponsors, match history with opponents (view)
- Match box score: `RANK()` by KDA
- Tournaments: prize money by game, above-average prize pools (subquery)
- Game insights: averages and top-N performances per game from `PlayerMatchStats` (`ROW_NUMBER()`)
- Sponsors: teams per sponsor, teams without a sponsor (`NOT EXISTS`)

**Modification**
- Record a match: INSERT into `Match`, `competes_in` and `Played_by` in one transaction; the trigger fills in KDA
- Add / edit / transfer / delete player (`ON DELETE CASCADE` removes their stats)
- Add / delete team (players become free agents through `ON DELETE SET NULL`)
- Add tournament, update prize pool, enter a team into a tournament
- Add / delete sponsor, link / unlink a sponsorship
- Delete a match

## How user input is kept safe

- Every value from the user goes through a `?` placeholder
  (`cur.execute("... WHERE team_id = ?", (team_id,))`). SQL text is never built from input.
- The leaderboard sort column can't be a parameter, so it is picked from an allowlist.
- IDs and numbers are converted with `int()` / `float()`. Bad values are rejected or ignored.
- `PRAGMA foreign_keys = ON` is run on every connection (SQLite has it off by default).
- Multi-row writes run in a transaction. A constraint error rolls everything back and shows a message.
- Each page has a **SQL run for this page** panel that shows the exact SQL and parameters used.
