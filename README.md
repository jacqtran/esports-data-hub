# Esports Data Hub – Checkpoint 2

SQLite3 database and SQL script for the esports data hub project.

## Files

- `Checkpoint2-dbase.sqlite3` – SQLite3 database populated with sample esports data.
- `Checkpoint2-script.sql` – Creates and seeds the tables, then runs all queries and data modification statements in order.

## Schema

Game, Tournament, Team, Sponsor, Player, Match, Played_by, participated_in, sponsored_by, competes_in.

## How to run

```bash
sqlite3 Checkpoint2-dbase.sqlite3
```

Then, at the `sqlite>` prompt:

```
.read Checkpoint2-script.sql
```

The script drops and recreates all tables, the view, and the trigger before reseeding, so it can be re-run any number of times and always starts from the same data.
