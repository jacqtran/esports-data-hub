"""Esports Data Hub - interactive web app (CSE 111 final phase).

Run:
    pip install -r requirements.txt
    python app.py          # then open http://127.0.0.1:5000
"""
import sqlite3

from flask import Flask, abort, flash, g, redirect, render_template, request, session, url_for

from db import close_db, execute, get_db, next_id, query, transaction
from init_db import build_database

app = Flask(__name__)
app.secret_key = "esports-data-hub-dev"  # only used for flash messages
app.teardown_appcontext(close_db)


# ---------------------------------------------------------------------------
# Input helpers
# ---------------------------------------------------------------------------
def int_arg(name, default=None, source=None):
    """Read an integer from the query string / form. Bad input -> default."""
    source = source if source is not None else request.args
    value = source.get(name, "")
    try:
        return int(value)
    except (TypeError, ValueError):
        return default


def float_arg(name, default=None, source=None):
    source = source if source is not None else request.args
    try:
        return float(source.get(name, ""))
    except (TypeError, ValueError):
        return default


def text_arg(name, source=None):
    source = source if source is not None else request.args
    return (source.get(name) or "").strip()


def back_or(default):
    """Redirect target from a hidden 'next' field, only if it's a local path."""
    target = request.form.get("next", "")
    if target.startswith("/") and not target.startswith("//"):
        return target
    return default


def nonneg(value):
    return value is not None and value >= 0


@app.before_request
def open_db():
    get_db()


@app.after_request
def remember_writes(response):
    """Write actions redirect to another page, so keep their SQL in the session
    and show it on the next page under "SQL run"."""
    if 300 <= response.status_code < 400:
        writes = []
        for q in g.get("queries", []):
            if not q["write"]:
                continue
            # same statement run several times (e.g. one INSERT per player):
            # show it once with every parameter set
            if writes and writes[-1]["sql"] == q["sql"]:
                writes[-1]["param_sets"].append(q["params"])
            else:
                writes.append({"sql": q["sql"], "param_sets": [q["params"]]})
        if writes:
            session["last_writes"] = writes
    return response


@app.context_processor
def inject_lists():
    """Dropdown options used on many pages."""
    def lists():
        return {
            "games": query("SELECT game_id, game_name FROM Game ORDER BY game_name", log=False),
            "teams": query("SELECT team_id, team_name FROM Team ORDER BY team_name", log=False),
            "tournaments": query(
                """SELECT t.tournament_id, t.tournament_name, g.game_name
                   FROM Tournament t JOIN Game g ON t.game_id = g.game_id
                   ORDER BY t.start_date DESC""", log=False),
            "sponsors": query("SELECT sponsor_id, name FROM Sponsor ORDER BY name", log=False),
        }
    return {"lists": lists, "last_writes": session.pop("last_writes", [])}


# ---------------------------------------------------------------------------
# Home / menu
# ---------------------------------------------------------------------------
@app.route("/")
def home():
    counts = query(
        """SELECT (SELECT COUNT(*) FROM Game)       AS games,
                  (SELECT COUNT(*) FROM Tournament) AS tournaments,
                  (SELECT COUNT(*) FROM Team)       AS teams,
                  (SELECT COUNT(*) FROM Player)     AS players,
                  (SELECT COUNT(*) FROM Match)      AS matches,
                  (SELECT COUNT(*) FROM Sponsor)    AS sponsors""",
        one=True)
    recent = query(
        """SELECT m.match_id, m.match_date, m.result, t.tournament_name, g.game_name
           FROM Match m
           JOIN Tournament t ON m.tournament_id = t.tournament_id
           JOIN Game g ON m.game_id = g.game_id
           ORDER BY m.match_date DESC, m.match_id DESC
           LIMIT 5""")
    return render_template("home.html", counts=counts, recent=recent)


# ---------------------------------------------------------------------------
# 1. Tournament standings  (join + view + GROUP BY aggregation)
# ---------------------------------------------------------------------------
@app.route("/standings")
def standings():
    tournament_id = int_arg("tournament_id")
    tournament, rows, matches = None, [], []
    if tournament_id is not None:
        tournament = query(
            """SELECT t.*, g.game_name
               FROM Tournament t JOIN Game g ON t.game_id = g.game_id
               WHERE t.tournament_id = ?""",
            (tournament_id,), one=True)
        if tournament:
            rows = query(
                """SELECT tm.team_id, tm.team_name, tm.region,
                          COUNT(r.match_id)          AS played,
                          COALESCE(SUM(r.won), 0)    AS wins,
                          COUNT(r.match_id) - COALESCE(SUM(r.won), 0) AS losses,
                          ROUND(100.0 * COALESCE(SUM(r.won), 0) / MAX(COUNT(r.match_id), 1), 1) AS win_pct
                   FROM participated_in pi
                   JOIN Team tm ON pi.team_id = tm.team_id
                   LEFT JOIN TeamMatchResults r
                          ON r.team_id = pi.team_id AND r.tournament_id = pi.tournament_id
                   WHERE pi.tournament_id = ?
                   GROUP BY tm.team_id, tm.team_name, tm.region
                   ORDER BY wins DESC, win_pct DESC, tm.team_name""",
                (tournament_id,))
            matches = query(
                """SELECT m.match_id, m.match_date, m.result,
                          GROUP_CONCAT(tm.team_name, ' vs ') AS teams
                   FROM Match m
                   LEFT JOIN competes_in ci ON m.match_id = ci.match_id
                   LEFT JOIN Team tm ON ci.team_id = tm.team_id
                   WHERE m.tournament_id = ?
                   GROUP BY m.match_id
                   ORDER BY m.match_date, m.match_id""",
                (tournament_id,))
    return render_template("standings.html", tournament=tournament, rows=rows,
                           matches=matches, tournament_id=tournament_id)


# ---------------------------------------------------------------------------
# 2. Player leaderboard  (aggregation + HAVING + window function)
# ---------------------------------------------------------------------------
# Column names can't be passed as ? parameters, so the sort choice is mapped
# through an allowlist instead of being pasted into the SQL.
LEADERBOARD_SORTS = {
    "kda": ("avg_kda", "Average KDA"),
    "kills": ("total_kills", "Total kills"),
    "avg_kills": ("avg_kills", "Kills per match"),
    "assists": ("total_assists", "Total assists"),
    "matches": ("matches", "Matches played"),
}


@app.route("/leaderboard")
def leaderboard():
    game_id = int_arg("game_id")
    min_matches = int_arg("min_matches", 1)
    if min_matches is None or min_matches < 0:
        min_matches = 1
    sort_key = request.args.get("sort", "kda")
    if sort_key not in LEADERBOARD_SORTS:
        sort_key = "kda"
    sort_col = LEADERBOARD_SORTS[sort_key][0]

    rows = query(
        f"""WITH totals AS (
                SELECT p.player_id, p.gamertag, tm.team_name, g.game_name,
                       COUNT(*)                AS matches,
                       SUM(pb.kills)           AS total_kills,
                       SUM(pb.deaths)          AS total_deaths,
                       SUM(pb.assists)         AS total_assists,
                       ROUND(AVG(pb.kills), 1) AS avg_kills,
                       ROUND(AVG(pb.kda), 2)   AS avg_kda
                FROM Played_by pb
                JOIN Player p ON pb.player_id = p.player_id
                LEFT JOIN Team tm ON p.team_id = tm.team_id
                JOIN Match m ON pb.match_id = m.match_id
                JOIN Game g ON m.game_id = g.game_id
                WHERE (? IS NULL OR m.game_id = ?)
                GROUP BY p.player_id, g.game_id
                HAVING COUNT(*) >= ?
            )
            SELECT *, DENSE_RANK() OVER (ORDER BY {sort_col} DESC) AS rank
            FROM totals
            ORDER BY rank, gamertag
            LIMIT 25""",
        (game_id, game_id, min_matches))
    return render_template("leaderboard.html", rows=rows, game_id=game_id,
                           min_matches=min_matches, sort_key=sort_key,
                           sorts=LEADERBOARD_SORTS)


# ---------------------------------------------------------------------------
# 3. Players: search, profile, add, edit/transfer, delete
# ---------------------------------------------------------------------------
@app.route("/players")
def players():
    q = text_arg("q")
    country = text_arg("country")
    role = text_arg("role")
    team_id = int_arg("team_id")
    free_agents = request.args.get("free_agents") == "1"

    rows = query(
        """SELECT p.player_id, p.gamertag, p.player_name, p.role, p.country, p.win_rate,
                  tm.team_id, tm.team_name,
                  COUNT(pb.match_id) AS matches
           FROM Player p
           LEFT JOIN Team tm ON p.team_id = tm.team_id
           LEFT JOIN Played_by pb ON pb.player_id = p.player_id
           WHERE (p.gamertag LIKE ? OR p.player_name LIKE ?)
             AND (? = '' OR p.country = ?)
             AND (? = '' OR p.role = ?)
             AND (? IS NULL OR p.team_id = ?)
             AND (? = 0 OR p.team_id IS NULL)
           GROUP BY p.player_id
           ORDER BY p.gamertag COLLATE NOCASE""",
        (f"%{q}%", f"%{q}%", country, country, role, role, team_id, team_id,
         1 if free_agents else 0))
    countries = query("SELECT DISTINCT country FROM Player WHERE country IS NOT NULL ORDER BY country")
    roles = query("SELECT DISTINCT role FROM Player WHERE role IS NOT NULL ORDER BY role")
    return render_template("players.html", rows=rows, q=q, country=country, role=role,
                           team_id=team_id, free_agents=free_agents,
                           countries=countries, roles=roles)


@app.route("/players/<int:player_id>")
def player_detail(player_id):
    player = query(
        """SELECT p.*, tm.team_name, tm.region
           FROM Player p LEFT JOIN Team tm ON p.team_id = tm.team_id
           WHERE p.player_id = ?""",
        (player_id,), one=True)
    if not player:
        abort(404)
    totals = query(
        """SELECT COUNT(*) AS matches,
                  COALESCE(SUM(kills), 0)   AS kills,
                  COALESCE(SUM(deaths), 0)  AS deaths,
                  COALESCE(SUM(assists), 0) AS assists,
                  ROUND(AVG(kda), 2)        AS avg_kda,
                  MAX(kills)                AS best_kills
           FROM Played_by WHERE player_id = ?""",
        (player_id,), one=True)
    log = query(
        """SELECT m.match_id, m.match_date, tr.tournament_name, g.game_name, m.result,
                  pb.kills, pb.deaths, pb.assists, pb.kda,
                  CASE
                      WHEN pb.kda >= 5.00 THEN 'MVP Performance'
                      WHEN pb.kda >= 2.00 THEN 'Strong Performance'
                      ELSE 'Standard Performance'
                  END AS performance_rating
           FROM Played_by pb
           JOIN Match m ON pb.match_id = m.match_id
           JOIN Tournament tr ON m.tournament_id = tr.tournament_id
           JOIN Game g ON m.game_id = g.game_id
           WHERE pb.player_id = ?
           ORDER BY m.match_date DESC, m.match_id DESC""",
        (player_id,))
    return render_template("player_detail.html", player=player, totals=totals, log=log)


def _player_form_values(form):
    return {
        "player_name": text_arg("player_name", form),
        "gamertag": text_arg("gamertag", form),
        "role": text_arg("role", form),
        "country": text_arg("country", form),
        "team_id": int_arg("team_id", None, form),
        "win_rate": float_arg("win_rate", None, form),
    }


def _validate_player(v):
    errors = []
    if not v["gamertag"]:
        errors.append("Gamertag is required.")
    if v["win_rate"] is None or not (0 <= v["win_rate"] <= 100):
        errors.append("Win rate must be a number from 0 to 100.")
    return errors


@app.route("/players/new", methods=["GET", "POST"])
def player_new():
    values = {"team_id": int_arg("team_id")}
    if request.method == "POST":
        values = _player_form_values(request.form)
        errors = _validate_player(values)
        if not errors:
            try:
                with transaction():
                    new_id = next_id("Player")
                    execute(
                        """INSERT INTO Player (player_id, team_id, player_name, gamertag, role, country, win_rate)
                           VALUES (?, ?, ?, ?, ?, ?, ?)""",
                        (new_id, values["team_id"], values["player_name"] or None, values["gamertag"],
                         values["role"] or None, values["country"] or None, values["win_rate"]))
                flash(f"Added player {values['gamertag']}.", "success")
                return redirect(url_for("player_detail", player_id=new_id))
            except sqlite3.IntegrityError as e:
                errors.append(f"Database rejected the insert: {e}")
        for e in errors:
            flash(e, "error")
    return render_template("player_form.html", values=values, player=None)


@app.route("/players/<int:player_id>/edit", methods=["GET", "POST"])
def player_edit(player_id):
    player = query("SELECT * FROM Player WHERE player_id = ?", (player_id,), one=True)
    if not player:
        abort(404)
    values = dict(player)
    if request.method == "POST":
        values = _player_form_values(request.form)
        errors = _validate_player(values)
        if not errors:
            try:
                with transaction():
                    execute(
                        """UPDATE Player
                           SET team_id = ?, player_name = ?, gamertag = ?, role = ?, country = ?, win_rate = ?
                           WHERE player_id = ?""",
                        (values["team_id"], values["player_name"] or None, values["gamertag"],
                         values["role"] or None, values["country"] or None, values["win_rate"], player_id))
                if values["team_id"] != player["team_id"]:
                    flash(f"{values['gamertag']} was transferred.", "success")
                else:
                    flash(f"Updated {values['gamertag']}.", "success")
                return redirect(url_for("player_detail", player_id=player_id))
            except sqlite3.IntegrityError as e:
                errors.append(f"Database rejected the update: {e}")
        for e in errors:
            flash(e, "error")
    return render_template("player_form.html", values=values, player=player)


@app.route("/players/<int:player_id>/delete", methods=["POST"])
def player_delete(player_id):
    player = query("SELECT gamertag FROM Player WHERE player_id = ?", (player_id,), one=True)
    if not player:
        abort(404)
    stats = query("SELECT COUNT(*) AS n FROM Played_by WHERE player_id = ?", (player_id,), one=True)["n"]
    with transaction():
        execute("DELETE FROM Player WHERE player_id = ?", (player_id,))
    flash(f"Deleted {player['gamertag']}. ON DELETE CASCADE also removed "
          f"{stats} match stat row(s) from Played_by.", "success")
    return redirect(url_for("players"))


# ---------------------------------------------------------------------------
# 4. Teams: list, profile, add, delete
# ---------------------------------------------------------------------------
@app.route("/teams")
def teams():
    region = text_arg("region")
    rows = query(
        """SELECT tm.team_id, tm.team_name, tm.region,
                  (SELECT COUNT(*) FROM Player p WHERE p.team_id = tm.team_id)            AS roster_size,
                  (SELECT COUNT(*) FROM sponsored_by sb WHERE sb.team_id = tm.team_id)    AS sponsors,
                  COUNT(r.match_id)       AS played,
                  COALESCE(SUM(r.won), 0) AS wins
           FROM Team tm
           LEFT JOIN TeamMatchResults r ON r.team_id = tm.team_id
           WHERE (? = '' OR tm.region = ?)
           GROUP BY tm.team_id
           ORDER BY wins DESC, tm.team_name""",
        (region, region))
    regions = query("SELECT DISTINCT region FROM Team WHERE region IS NOT NULL ORDER BY region")
    return render_template("teams.html", rows=rows, region=region, regions=regions)


@app.route("/teams/<int:team_id>")
def team_detail(team_id):
    team = query("SELECT * FROM Team WHERE team_id = ?", (team_id,), one=True)
    if not team:
        abort(404)
    roster = query(
        """SELECT p.player_id, p.gamertag, p.player_name, p.role, p.country, p.win_rate,
                  ROUND(AVG(pb.kda), 2) AS avg_kda, COUNT(pb.match_id) AS matches
           FROM Player p
           LEFT JOIN Played_by pb ON pb.player_id = p.player_id
           WHERE p.team_id = ?
           GROUP BY p.player_id
           ORDER BY p.gamertag COLLATE NOCASE""",
        (team_id,))
    sponsors = query(
        """SELECT s.sponsor_id, s.name, s.type
           FROM sponsored_by sb JOIN Sponsor s ON sb.sponsor_id = s.sponsor_id
           WHERE sb.team_id = ? ORDER BY s.name""",
        (team_id,))
    history = query(
        """SELECT r.match_id, r.match_date, r.opponent_id, r.opponent_name, r.won,
                  tr.tournament_name, g.game_name
           FROM TeamMatchResults r
           JOIN Tournament tr ON r.tournament_id = tr.tournament_id
           JOIN Game g ON r.game_id = g.game_id
           WHERE r.team_id = ?
           ORDER BY r.match_date DESC, r.match_id DESC""",
        (team_id,))
    wins = sum(h["won"] for h in history)
    return render_template("team_detail.html", team=team, roster=roster, sponsors=sponsors,
                           history=history, wins=wins, losses=len(history) - wins)


@app.route("/teams/new", methods=["POST"])
def team_new():
    name = text_arg("team_name", request.form)
    region = text_arg("region", request.form)
    if not name:
        flash("Team name is required.", "error")
        return redirect(url_for("teams"))
    with transaction():
        new_id = next_id("Team")
        execute("INSERT INTO Team (team_id, team_name, region) VALUES (?, ?, ?)",
                (new_id, name, region or None))
    flash(f"Added team {name}.", "success")
    return redirect(url_for("team_detail", team_id=new_id))


@app.route("/teams/<int:team_id>/delete", methods=["POST"])
def team_delete(team_id):
    team = query("SELECT team_name FROM Team WHERE team_id = ?", (team_id,), one=True)
    if not team:
        abort(404)
    players_left = query("SELECT COUNT(*) AS n FROM Player WHERE team_id = ?", (team_id,), one=True)["n"]
    with transaction():
        execute("DELETE FROM Team WHERE team_id = ?", (team_id,))
    flash(f"Deleted {team['team_name']}. {players_left} player(s) became free agents "
          f"(ON DELETE SET NULL) and its sponsorships/match entries were cascaded.", "success")
    return redirect(url_for("teams"))


# ---------------------------------------------------------------------------
# 5. Matches: list, box score, record new (multi-table transaction), delete
# ---------------------------------------------------------------------------
@app.route("/matches")
def matches():
    tournament_id = int_arg("tournament_id")
    team_id = int_arg("team_id")
    rows = query(
        """SELECT m.match_id, m.match_date, m.result, tr.tournament_name, g.game_name,
                  GROUP_CONCAT(tm.team_name, ' vs ') AS teams
           FROM Match m
           JOIN Tournament tr ON m.tournament_id = tr.tournament_id
           JOIN Game g ON m.game_id = g.game_id
           LEFT JOIN competes_in ci ON ci.match_id = m.match_id
           LEFT JOIN Team tm ON ci.team_id = tm.team_id
           WHERE (? IS NULL OR m.tournament_id = ?)
             AND (? IS NULL OR m.match_id IN (SELECT match_id FROM competes_in WHERE team_id = ?))
           GROUP BY m.match_id
           ORDER BY m.match_date DESC, m.match_id DESC""",
        (tournament_id, tournament_id, team_id, team_id))
    return render_template("matches.html", rows=rows, tournament_id=tournament_id, team_id=team_id)


@app.route("/matches/<int:match_id>")
def match_detail(match_id):
    match = query(
        """SELECT m.*, tr.tournament_name, g.game_name
           FROM Match m
           JOIN Tournament tr ON m.tournament_id = tr.tournament_id
           JOIN Game g ON m.game_id = g.game_id
           WHERE m.match_id = ?""",
        (match_id,), one=True)
    if not match:
        abort(404)
    lines = query(
        """SELECT p.player_id, p.gamertag, COALESCE(tm.team_name, 'Free agent') AS team_name,
                  pb.kills, pb.deaths, pb.assists, pb.kda,
                  RANK() OVER (ORDER BY pb.kda DESC) AS kda_rank
           FROM Played_by pb
           JOIN Player p ON pb.player_id = p.player_id
           LEFT JOIN Team tm ON p.team_id = tm.team_id
           WHERE pb.match_id = ?
           ORDER BY team_name, pb.kda DESC""",
        (match_id,))
    eligible = query(
        """SELECT p.player_id, p.gamertag, tm.team_name
           FROM Player p
           JOIN competes_in ci ON ci.team_id = p.team_id
           JOIN Team tm ON tm.team_id = p.team_id
           WHERE ci.match_id = ?
             AND p.player_id NOT IN (SELECT player_id FROM Played_by WHERE match_id = ?)
           ORDER BY tm.team_name, p.gamertag""",
        (match_id, match_id))
    return render_template("match_detail.html", match=match, lines=lines, eligible=eligible)


@app.route("/matches/<int:match_id>/stats", methods=["POST"])
def stat_add(match_id):
    player_id = int_arg("player_id", None, request.form)
    kills = int_arg("kills", None, request.form)
    deaths = int_arg("deaths", None, request.form)
    assists = int_arg("assists", None, request.form)
    if player_id is None or not (nonneg(kills) and nonneg(deaths) and nonneg(assists)):
        flash("Pick a player and enter kills, deaths and assists as whole numbers >= 0.", "error")
        return redirect(url_for("match_detail", match_id=match_id))
    try:
        with transaction():
            # kda left NULL so calc_kda_after_insert fills it in
            execute(
                """INSERT INTO Played_by (match_id, player_id, kills, deaths, assists, kda)
                   VALUES (?, ?, ?, ?, ?, NULL)""",
                (match_id, player_id, kills, deaths, assists))
        flash("Stats logged. KDA was calculated by the trigger.", "success")
    except sqlite3.IntegrityError:
        flash("That player already has stats for this match.", "error")
    return redirect(url_for("match_detail", match_id=match_id))


@app.route("/matches/new", methods=["GET", "POST"])
def match_new():
    form = request.form if request.method == "POST" else request.args
    tournament_id = int_arg("tournament_id", None, form)
    team_a = int_arg("team_a", None, form)
    team_b = int_arg("team_b", None, form)

    tournament, entrants, rosters = None, [], {}
    if tournament_id is not None:
        tournament = query(
            """SELECT t.tournament_id, t.tournament_name, t.game_id, g.game_name, t.start_date
               FROM Tournament t JOIN Game g ON t.game_id = g.game_id
               WHERE t.tournament_id = ?""",
            (tournament_id,), one=True)
    if tournament:
        entrants = query(
            """SELECT tm.team_id, tm.team_name
               FROM participated_in pi JOIN Team tm ON pi.team_id = tm.team_id
               WHERE pi.tournament_id = ? ORDER BY tm.team_name""",
            (tournament_id,))
    ready = tournament and team_a is not None and team_b is not None and team_a != team_b
    if tournament and team_a is not None and team_a == team_b:
        flash("Pick two different teams.", "error")
    if ready:
        for t in (team_a, team_b):
            rosters[t] = query(
                """SELECT p.player_id, p.gamertag, tm.team_name
                   FROM Player p JOIN Team tm ON p.team_id = tm.team_id
                   WHERE p.team_id = ? ORDER BY p.gamertag COLLATE NOCASE""",
                (t,))

    if request.method == "POST" and ready:
        match_date = text_arg("match_date", form)
        winner = int_arg("winner", None, form)
        errors = []
        if not match_date:
            errors.append("Match date is required.")
        if winner not in (team_a, team_b):
            errors.append("Pick the winning team.")
        stat_rows = []
        for t, plist in rosters.items():
            for p in plist:
                k = int_arg(f"kills_{p['player_id']}", None, form)
                d = int_arg(f"deaths_{p['player_id']}", None, form)
                a = int_arg(f"assists_{p['player_id']}", None, form)
                if k is None and d is None and a is None:
                    continue  # player didn't play: leave blank to skip
                if not (nonneg(k) and nonneg(d) and nonneg(a)):
                    errors.append(f"{p['gamertag']}: kills, deaths and assists must all be whole numbers >= 0.")
                    continue
                stat_rows.append((p["player_id"], k, d, a))
        if not stat_rows:
            errors.append("Enter stats for at least one player.")
        if not errors:
            winner_name = query("SELECT team_name FROM Team WHERE team_id = ?", (winner,), one=True)["team_name"]
            try:
                # One transaction: either every row below is saved, or none are.
                with transaction():
                    new_id = next_id("Match")
                    execute(
                        """INSERT INTO Match (match_id, tournament_id, game_id, match_date, result)
                           VALUES (?, ?, ?, ?, ?)""",
                        (new_id, tournament_id, tournament["game_id"], match_date, f"{winner_name} Won"))
                    for t in (team_a, team_b):
                        execute("INSERT INTO competes_in (team_id, match_id) VALUES (?, ?)", (t, new_id))
                    for player_id, k, d, a in stat_rows:
                        # kda is left NULL on purpose: the calc_kda_after_insert
                        # trigger fills it in (and gives a win rate bonus for 10+ kills)
                        execute(
                            """INSERT INTO Played_by (match_id, player_id, kills, deaths, assists, kda)
                               VALUES (?, ?, ?, ?, ?, NULL)""",
                            (new_id, player_id, k, d, a))
                flash(f"Recorded match #{new_id} ({winner_name} won) with {len(stat_rows)} stat lines. "
                      f"KDA was calculated by the trigger.", "success")
                return redirect(url_for("match_detail", match_id=new_id))
            except sqlite3.IntegrityError as e:
                errors.append(f"Database rejected the match: {e}")
        for e in errors:
            flash(e, "error")

    return render_template("match_form.html", tournament=tournament, entrants=entrants,
                           team_a=team_a, team_b=team_b, rosters=rosters, ready=ready,
                           form=form, tournament_id=tournament_id)


@app.route("/matches/<int:match_id>/delete", methods=["POST"])
def match_delete(match_id):
    match = query("SELECT match_id, result FROM Match WHERE match_id = ?", (match_id,), one=True)
    if not match:
        abort(404)
    stats = query("SELECT COUNT(*) AS n FROM Played_by WHERE match_id = ?", (match_id,), one=True)["n"]
    with transaction():
        execute("DELETE FROM Match WHERE match_id = ?", (match_id,))
    flash(f"Deleted match #{match_id}. ON DELETE CASCADE removed {stats} stat row(s) "
          f"and the competes_in entries.", "success")
    return redirect(url_for("matches"))


# ---------------------------------------------------------------------------
# 6. Tournaments: list, add, update prize pool, enter a team
# ---------------------------------------------------------------------------
@app.route("/tournaments")
def tournaments():
    game_id = int_arg("game_id")
    rows = query(
        """SELECT t.tournament_id, t.tournament_name, g.game_name, t.start_date, t.end_date,
                  t.location, t.prize_pool,
                  (SELECT COUNT(*) FROM participated_in pi WHERE pi.tournament_id = t.tournament_id) AS teams,
                  (SELECT COUNT(*) FROM Match m WHERE m.tournament_id = t.tournament_id)            AS matches,
                  CASE WHEN t.prize_pool > (SELECT AVG(prize_pool) FROM Tournament)
                       THEN 1 ELSE 0 END AS above_avg
           FROM Tournament t
           JOIN Game g ON t.game_id = g.game_id
           WHERE (? IS NULL OR t.game_id = ?)
           ORDER BY t.prize_pool DESC""",
        (game_id, game_id))
    summary = query(
        """SELECT g.game_name, COUNT(t.tournament_id) AS tournaments,
                  SUM(t.prize_pool) AS total_prize, MAX(t.prize_pool) AS largest
           FROM Game g LEFT JOIN Tournament t ON t.game_id = g.game_id
           GROUP BY g.game_id ORDER BY total_prize DESC""")
    return render_template("tournaments.html", rows=rows, summary=summary, game_id=game_id)


@app.route("/tournaments/new", methods=["POST"])
def tournament_new():
    f = request.form
    name = text_arg("tournament_name", f)
    game_id = int_arg("game_id", None, f)
    prize = float_arg("prize_pool", None, f)
    start, end = text_arg("start_date", f), text_arg("end_date", f)
    if not name or game_id is None or prize is None or prize < 0:
        flash("Name, game and a non-negative prize pool are required.", "error")
        return redirect(url_for("tournaments"))
    if start and end and end < start:
        flash("End date can't be before the start date.", "error")
        return redirect(url_for("tournaments"))
    try:
        with transaction():
            new_id = next_id("Tournament")
            execute(
                """INSERT INTO Tournament (tournament_id, tournament_name, game_id, start_date, end_date, location, prize_pool)
                   VALUES (?, ?, ?, ?, ?, ?, ?)""",
                (new_id, name, game_id, start or None, end or None, text_arg("location", f) or None, prize))
        flash(f"Added tournament {name}.", "success")
    except sqlite3.IntegrityError as e:
        flash(f"Database rejected the tournament: {e}", "error")
    return redirect(url_for("tournaments"))


@app.route("/tournaments/<int:tournament_id>/prize", methods=["POST"])
def tournament_prize(tournament_id):
    mode = request.form.get("mode", "set")
    amount = float_arg("amount", None, request.form)
    if amount is None:
        flash("Enter an amount.", "error")
        return redirect(url_for("tournaments"))
    with transaction():
        if mode == "add":
            changed = execute("UPDATE Tournament SET prize_pool = prize_pool + ? WHERE tournament_id = ?",
                              (amount, tournament_id))
        else:
            changed = execute("UPDATE Tournament SET prize_pool = ? WHERE tournament_id = ?",
                              (amount, tournament_id))
    flash("Prize pool updated." if changed else "Tournament not found.", "success" if changed else "error")
    return redirect(url_for("tournaments"))


@app.route("/tournaments/<int:tournament_id>/enter", methods=["POST"])
def tournament_enter(tournament_id):
    team_id = int_arg("team_id", None, request.form)
    try:
        with transaction():
            execute("INSERT INTO participated_in (team_id, tournament_id) VALUES (?, ?)",
                    (team_id, tournament_id))
        flash("Team entered into the tournament.", "success")
    except sqlite3.IntegrityError:
        flash("That team is already entered (primary key violation was caught).", "error")
    return redirect(url_for("standings", tournament_id=tournament_id))


# ---------------------------------------------------------------------------
# 7. Game insights  (queries the PlayerMatchStats view + ROW_NUMBER)
# ---------------------------------------------------------------------------
@app.route("/games")
def games():
    per_game = query(
        """SELECT game_name,
                  COUNT(*)                 AS stat_lines,
                  ROUND(AVG(kills), 2)     AS avg_kills,
                  ROUND(AVG(deaths), 2)    AS avg_deaths,
                  ROUND(AVG(kda), 2)       AS avg_kda
           FROM PlayerMatchStats
           GROUP BY game_name
           ORDER BY game_name""")
    top_n = int_arg("top_n", 3)
    if top_n is None or not (1 <= top_n <= 10):
        top_n = 3
    best = query(
        """WITH ranked AS (
               SELECT game_name, gamertag, team_name, tournament_name, kills, kda,
                      ROW_NUMBER() OVER (PARTITION BY game_name ORDER BY kda DESC, kills DESC) AS rn
               FROM PlayerMatchStats
           )
           SELECT * FROM ranked WHERE rn <= ? ORDER BY game_name, rn""",
        (top_n,))
    return render_template("games.html", per_game=per_game, best=best, top_n=top_n)


# ---------------------------------------------------------------------------
# 8. Sponsors: overview, add, link/unlink a team
# ---------------------------------------------------------------------------
@app.route("/sponsors")
def sponsors():
    rows = query(
        """SELECT s.sponsor_id, s.name, s.type,
                  COUNT(sb.team_id) AS team_count,
                  GROUP_CONCAT(tm.team_name, ', ') AS team_names
           FROM Sponsor s
           LEFT JOIN sponsored_by sb ON s.sponsor_id = sb.sponsor_id
           LEFT JOIN Team tm ON sb.team_id = tm.team_id
           GROUP BY s.sponsor_id
           ORDER BY team_count DESC, s.name""")
    unsponsored = query(
        """SELECT tm.team_id, tm.team_name FROM Team tm
           WHERE NOT EXISTS (SELECT 1 FROM sponsored_by sb WHERE sb.team_id = tm.team_id)
           ORDER BY tm.team_name""")
    return render_template("sponsors.html", rows=rows, unsponsored=unsponsored)


@app.route("/sponsors/new", methods=["POST"])
def sponsor_new():
    name = text_arg("name", request.form)
    if not name:
        flash("Sponsor name is required.", "error")
        return redirect(url_for("sponsors"))
    with transaction():
        new_id = next_id("Sponsor")
        execute("INSERT INTO Sponsor (sponsor_id, name, type) VALUES (?, ?, ?)",
                (new_id, name, text_arg("type", request.form) or None))
    flash(f"Added sponsor {name}.", "success")
    return redirect(url_for("sponsors"))


@app.route("/sponsors/link", methods=["POST"])
def sponsor_link():
    team_id = int_arg("team_id", None, request.form)
    sponsor_id = int_arg("sponsor_id", None, request.form)
    try:
        with transaction():
            execute("INSERT INTO sponsored_by (team_id, sponsor_id) VALUES (?, ?)", (team_id, sponsor_id))
        flash("Sponsorship added.", "success")
    except sqlite3.IntegrityError:
        flash("That team already has that sponsor (or the team/sponsor doesn't exist).", "error")
    return redirect(back_or(url_for("sponsors")))


@app.route("/sponsors/unlink", methods=["POST"])
def sponsor_unlink():
    team_id = int_arg("team_id", None, request.form)
    sponsor_id = int_arg("sponsor_id", None, request.form)
    with transaction():
        execute("DELETE FROM sponsored_by WHERE team_id = ? AND sponsor_id = ?", (team_id, sponsor_id))
    flash("Sponsorship removed.", "success")
    return redirect(back_or(url_for("sponsors")))


@app.route("/sponsors/<int:sponsor_id>/delete", methods=["POST"])
def sponsor_delete(sponsor_id):
    with transaction():
        execute("DELETE FROM Sponsor WHERE sponsor_id = ?", (sponsor_id,))
    flash("Sponsor deleted (its sponsorship links were cascaded).", "success")
    return redirect(url_for("sponsors"))


# ---------------------------------------------------------------------------
# Reset demo data
# ---------------------------------------------------------------------------
@app.route("/reset", methods=["POST"])
def reset():
    close_db()
    build_database()
    flash("Database reset to the demo data.", "success")
    return redirect(url_for("home"))


@app.errorhandler(404)
def not_found(_e):
    return render_template("404.html"), 404


if __name__ == "__main__":
    app.run(debug=True)
