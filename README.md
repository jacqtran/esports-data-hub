# Esports Data Hub

CSE 111 Fall 2026 · Jacqueline Tran, Jared Gonzales

A database of esports tournaments, teams, players, matches and player stats,
with an interactive Flask web app on top of SQLite.

## Run the web app

```bash
python3 -m venv .venv
source .venv/bin/activate        # Windows: .venv\Scripts\activate
pip install -r requirements.txt
python init_db.py                # builds esports-app.sqlite3
python app.py                    # open http://127.0.0.1:5000
```

`app.py` also builds the database on first run if it's missing. The
**Reset demo data** button in the sidebar rebuilds it at any time.

## Files

| File | What it is |
| --- | --- |
| `Checkpoint2-script.sql`, `Checkpoint2-dbase.sqlite3` | Checkpoint 2 submission (left unchanged) |
| `reset-database.sql` | Schema + original sample data |
| `sql/demo-data.sql` | Extra teams, players, tournaments, matches and stats for the demo |
| `sql/app-objects.sql` | `PlayerMatchStats` and `TeamMatchResults` views, `calc_kda_after_insert` trigger |
| `init_db.py` | Builds `esports-app.sqlite3` from the three SQL files above |
| `db.py` | Connection, parameterized query helpers, transactions |
| `app.py` | Flask routes (one per menu operation) |
| `templates/`, `static/` | HTML pages and CSS |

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
