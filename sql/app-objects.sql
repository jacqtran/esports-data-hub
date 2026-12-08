-- ============================================================================
-- APP OBJECTS: views and trigger used by the web app
-- Runs AFTER demo-data.sql (the trigger is created last so it doesn't change
-- win rates while the seed data is loading).
-- ============================================================================

-- View from Checkpoint 2 (Statement 27): each player's match stats with their
-- team, game, and tournament.
DROP VIEW IF EXISTS PlayerMatchStats;
CREATE VIEW PlayerMatchStats AS
SELECT p.gamertag, t.team_name, g.game_name, tr.tournament_name,
       pb.kills, pb.deaths, pb.assists, pb.kda
FROM Played_by pb
JOIN Player p ON pb.player_id = p.player_id
JOIN Team t ON p.team_id = t.team_id
JOIN Match m ON pb.match_id = m.match_id
JOIN Game g ON m.game_id = g.game_id
JOIN Tournament tr ON m.tournament_id = tr.tournament_id;

-- New view: one row per team per match, with the opponent and whether the
-- team won. Used for standings and team match history.
DROP VIEW IF EXISTS TeamMatchResults;
CREATE VIEW TeamMatchResults AS
SELECT ci.team_id,
       t.team_name,
       m.match_id,
       m.tournament_id,
       m.game_id,
       m.match_date,
       m.result,
       opp.team_id   AS opponent_id,
       opp.team_name AS opponent_name,
       CASE WHEN m.result = t.team_name || ' Won' THEN 1 ELSE 0 END AS won
FROM competes_in ci
JOIN Team t   ON ci.team_id = t.team_id
JOIN Match m  ON ci.match_id = m.match_id
LEFT JOIN competes_in ci2 ON ci2.match_id = ci.match_id AND ci2.team_id <> ci.team_id
LEFT JOIN Team opp ON ci2.team_id = opp.team_id;

-- Trigger from Checkpoint 2 (Statement 30): fill in a missing KDA and give a
-- small win rate bonus for 10+ kills.
DROP TRIGGER IF EXISTS calc_kda_after_insert;
CREATE TRIGGER calc_kda_after_insert
AFTER INSERT ON Played_by
BEGIN
    UPDATE Played_by
    SET kda = ROUND((NEW.kills + NEW.assists) * 1.0 / MAX(NEW.deaths, 1), 2)
    WHERE match_id = NEW.match_id AND player_id = NEW.player_id
      AND NEW.kda IS NULL;
    UPDATE Player
    SET win_rate = MIN(100, win_rate + 0.25)
    WHERE player_id = NEW.player_id AND NEW.kills >= 10;
END;
