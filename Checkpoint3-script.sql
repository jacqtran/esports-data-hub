-- ============================================================================
-- CSE 111 Fall 2026: Project Checkpoint 3 Script
-- Project Title: Esports Data Hub
-- Team Members: Jacqueline Tran, Jared Gonzales
-- File: Checkpoint3-script.sql
-- ============================================================================
--
-- ============================================================================
-- SCHEMA MODIFICATIONS SINCE CHECKPOINT 2
-- ============================================================================
-- 1. Tables: No changes. All 10 tables are the same as Checkpoint 2.
-- 2. New View: Added the TeamMatchResults view (Statement 33). It gives one
--    row per team per match with the opponent and whether the team won. The
--    application uses it for tournament standings and team match history.
-- ============================================================================
--
-- ============================================================================
-- MEMBER CONTRIBUTIONS SUMMARY (GROUPED AT THE TOP)
-- ============================================================================
-- SECTION 1: SIMPLE STATEMENTS
-- Statement 01: Jacqueline Tran: 100%, Jared Gonzales: 0%
-- Statement 02: Jacqueline Tran: 100%, Jared Gonzales: 0%
-- Statement 03: Jacqueline Tran: 100%, Jared Gonzales: 0%
-- Statement 04: Jacqueline Tran: 100%, Jared Gonzales: 0%
-- Statement 05: Jacqueline Tran: 100%, Jared Gonzales: 0%
-- Statement 06: Jacqueline Tran: 0%, Jared Gonzales: 100%
-- Statement 07: Jacqueline Tran: 0%, Jared Gonzales: 100%
-- Statement 08: Jacqueline Tran: 0%, Jared Gonzales: 100%
-- Statement 09: Jacqueline Tran: 0%, Jared Gonzales: 100%
-- Statement 10: Jacqueline Tran: 0%, Jared Gonzales: 100%
-- Statement 11: Jacqueline Tran: 0%, Jared Gonzales: 100%
--
-- SECTION 2: INTERMEDIATE STATEMENTS
-- Statement 12: Jacqueline Tran: 100%, Jared Gonzales: 0%
-- Statement 13: Jacqueline Tran: 100%, Jared Gonzales: 0%
-- Statement 14: Jacqueline Tran: 100%, Jared Gonzales: 0%
-- Statement 15: Jacqueline Tran: 100%, Jared Gonzales: 0%
-- Statement 16: Jacqueline Tran: 100%, Jared Gonzales: 0%
-- Statement 17: Jacqueline Tran: 0%, Jared Gonzales: 100%
-- Statement 18: Jacqueline Tran: 0%, Jared Gonzales: 100%
-- Statement 19: Jacqueline Tran: 0%, Jared Gonzales: 100%
-- Statement 20: Jacqueline Tran: 0%, Jared Gonzales: 100%
-- Statement 21: Jacqueline Tran: 0%, Jared Gonzales: 100%
--
-- SECTION 3: COMPLEX STATEMENTS
-- Statement 22: Jacqueline Tran: 100%, Jared Gonzales: 0%
-- Statement 23: Jacqueline Tran: 100%, Jared Gonzales: 0%
-- Statement 24: Jacqueline Tran: 100%, Jared Gonzales: 0%
-- Statement 25: Jacqueline Tran: 100%, Jared Gonzales: 0%
-- Statement 26: Jacqueline Tran: 100%, Jared Gonzales: 0%
-- Statement 27: Jacqueline Tran: 0%, Jared Gonzales: 100%
-- Statement 28: Jacqueline Tran: 0%, Jared Gonzales: 100%
-- Statement 29: Jacqueline Tran: 0%, Jared Gonzales: 100%
-- Statement 30: Jacqueline Tran: 0%, Jared Gonzales: 100%
-- Statement 31: Jacqueline Tran: 0%, Jared Gonzales: 100%
-- Statement 32: Jacqueline Tran: 100%, Jared Gonzales: 0%
-- Statement 33: Jacqueline Tran: 0%, Jared Gonzales: 100%
-- ============================================================================

PRAGMA foreign_keys = ON;
.headers on
.mode column

DROP VIEW IF EXISTS TeamMatchResults;
DROP VIEW IF EXISTS PlayerMatchStats;
DROP TRIGGER IF EXISTS calc_kda_after_insert;

DROP TABLE IF EXISTS competes_in;
DROP TABLE IF EXISTS sponsored_by;
DROP TABLE IF EXISTS participated_in;
DROP TABLE IF EXISTS Played_by;
DROP TABLE IF EXISTS Match;
DROP TABLE IF EXISTS Player;
DROP TABLE IF EXISTS Sponsor;
DROP TABLE IF EXISTS Team;
DROP TABLE IF EXISTS Tournament;
DROP TABLE IF EXISTS Game;


CREATE TABLE Game(
    game_id INT PRIMARY KEY,
    game_name VARCHAR(100) NOT NULL,
    genre VARCHAR(50),
    developer VARCHAR(100)
);


CREATE TABLE Tournament(
    tournament_id INT PRIMARY KEY,
    tournament_name VARCHAR(150),
    game_id INT NOT NULL,
    start_date DATE,
    end_date DATE,
    location VARCHAR(100),
    prize_pool DECIMAL(12,2),
    FOREIGN KEY (game_id) REFERENCES Game(game_id) ON DELETE CASCADE
);


CREATE TABLE Team(
    team_id INT PRIMARY KEY,
    team_name VARCHAR(100) NOT NULL,
    region VARCHAR(50)
);


CREATE TABLE Sponsor(
    sponsor_id INT PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    type VARCHAR(100)
);


CREATE TABLE Player(
    player_id INT PRIMARY KEY,
    team_id INT,
    player_name VARCHAR(100),
    gamertag VARCHAR(50) NOT NULL,
    role VARCHAR(50),
    country VARCHAR(50),
    win_rate DECIMAL(5,2),
    FOREIGN KEY (team_id) REFERENCES Team(team_id) ON DELETE SET NULL
);


CREATE TABLE Match(
    match_id INT PRIMARY KEY,
    tournament_id INT NOT NULL,
    game_id INT NOT NULL,
    match_date DATE,
    result VARCHAR(50),
    FOREIGN KEY (tournament_id) REFERENCES Tournament(tournament_id) ON DELETE CASCADE,
    FOREIGN KEY (game_id) REFERENCES Game(game_id) ON DELETE CASCADE
);


CREATE TABLE Played_by(
    match_id INTEGER,
    player_id INTEGER,
    kills INTEGER,
    deaths INTEGER,
    assists INTEGER,
    kda DECIMAL(4,2),
    PRIMARY KEY(match_id, player_id),
    FOREIGN KEY (match_id) REFERENCES Match(match_id) ON DELETE CASCADE,
    FOREIGN KEY (player_id) REFERENCES Player(player_id) ON DELETE CASCADE
);


CREATE TABLE participated_in(
    team_id INT,
    tournament_id INT,
    PRIMARY KEY (team_id, tournament_id),
    FOREIGN KEY (team_id) REFERENCES Team(team_id) ON DELETE CASCADE,
    FOREIGN KEY (tournament_id) REFERENCES Tournament(tournament_id) ON DELETE CASCADE
);


CREATE TABLE sponsored_by(
    team_id INT,
    sponsor_id INT,
    PRIMARY KEY (team_id, sponsor_id),
    FOREIGN KEY (team_id) REFERENCES Team(team_id) ON DELETE CASCADE,
    FOREIGN KEY (sponsor_id) REFERENCES Sponsor(sponsor_id) ON DELETE CASCADE
);


CREATE TABLE competes_in(
    team_id INT,
    match_id INT,
    PRIMARY KEY (team_id, match_id),
    FOREIGN KEY (team_id) REFERENCES Team(team_id) ON DELETE CASCADE,
    FOREIGN KEY (match_id) REFERENCES Match(match_id) ON DELETE CASCADE
);

--Games
INSERT INTO Game VALUES (1, 'Valorant', 'First-person shooter', 'Riot Games');
INSERT INTO Game VALUES (2, 'League of Legends', 'Multiplayer Online Battle Arena', 'Riot Games');
INSERT INTO Game VALUES (3, 'Fortnite', 'Battle Royale', 'Epic Games');

--Tournaments
INSERT INTO Tournament VALUES (1, 'VCT Masters Tokyo', 1, '2026-06-06', '2026-06-21', 'Tokyo, Japan', 1000000.00);
INSERT INTO Tournament VALUES (2, 'Worlds 2026', 2, '2026-10-15', '2026-11-14', 'Los Angeles, USA', 5000000.00);
INSERT INTO Tournament VALUES (3, 'FNCS Global Championship', 3, '2026-09-26', '2026-09-27', 'Antwerp, Belgium', 2000000.00);

--Sponsors
INSERT INTO Sponsor VALUES (1, 'Logitech G', 'Hardware');
INSERT INTO Sponsor VALUES (2, 'Red Bull', 'Beverage');
INSERT INTO Sponsor VALUES (3, 'Secretlab', 'Furniture');
INSERT INTO Sponsor VALUES (4, 'HyperX', 'Peripherals');
INSERT INTO Sponsor VALUES (6, 'Intel', 'Hardware');
INSERT INTO Sponsor VALUES (8, 'Mastercard', 'Financial Services');

--Matches
--Valorant
INSERT INTO Match VALUES (1, 1, 1, '2026-06-12', 'Sentinels Won');
INSERT INTO Match VALUES (4, 1, 1, '2026-06-13', 'Paper Rex Won');
INSERT INTO Match VALUES (5, 1, 1, '2026-06-14', 'Paper Rex Won');
--League of Legends
INSERT INTO Match VALUES (2, 2, 2, '2026-10-22', 'T1 Won');
INSERT INTO Match VALUES (6, 2, 2, '2026-10-23', 'T1 Won');
INSERT INTO Match VALUES (7, 2, 2, '2026-10-24', 'Gen.G Won');
--Fortnite
INSERT INTO Match VALUES (3, 3, 3, '2026-09-26', 'Team Falcons Won');
INSERT INTO Match VALUES (8, 3, 3, '2026-09-26', 'Team Falcons Won');
INSERT INTO Match VALUES (9, 3, 3, '2026-09-27', 'Dignitas Won');

--List of Teams
--Valorant
INSERT INTO Team VALUES (1, 'Sentinels', 'North America');
INSERT INTO Team VALUES (2, 'Fnatic', 'EMEA');
INSERT INTO Team VALUES (8, 'Paper Rex', 'Pacific');
--League of Legends
INSERT INTO Team VALUES (3, 'T1', 'Pacific');
INSERT INTO Team VALUES (4, 'G2 Esports', 'EMEA');
INSERT INTO Team VALUES (9, 'Gen.G', 'Pacific');
--Fortnite
INSERT INTO Team VALUES (5, 'Team Falcons', 'Middle East');
INSERT INTO Team VALUES (6, 'Dignitas', 'North America');
INSERT INTO Team VALUES (10, 'XSET', 'North America');

--List of Players
--Valorant
INSERT INTO Player VALUES (1, 1, 'Tyson Ngo', 'TenZ', 'Duelist', 'Canada', 68.50);
INSERT INTO Player VALUES (7, 1, 'Zachary Patrone', 'zekken', 'Duelist', 'USA', 71.85);
INSERT INTO Player VALUES (8, 1, 'Gustavo Rossi', 'Sacy', 'Initiator', 'Brazil', 57.11);
INSERT INTO Player VALUES (2, 2, 'Jake Howlett', 'Boaster', 'Controller', 'UK', 59.10);
INSERT INTO Player VALUES (9, 2, 'Nikita Sirmitev', 'Derke', 'Duelist', 'Finland', 74.62);
INSERT INTO Player VALUES (10, 2, 'Emir Ali Beder', 'Alfajer', 'Sentinel', 'Turkey', 63.85);
INSERT INTO Player VALUES (11, 8, 'Jason Susanto', 'f0rsakeN', 'Flex', 'Indonesia', 61.54);
INSERT INTO Player VALUES (12, 8, 'Ilya Petrov', 'something', 'Duelist', 'Russia', 66.81);
INSERT INTO Player VALUES (13, 8, 'Wang Jing Jie', 'Jinggg', 'Duelist', 'Singapore', 56.07);
--League of Legends
INSERT INTO Player VALUES (3, 3, 'Lee Sang-hyeok', 'Faker', 'Mid', 'South Korea', 75.40);
INSERT INTO Player VALUES (14, 3, 'Choi Woo-je', 'Zeus', 'Top', 'South Korea', 56.65);
INSERT INTO Player VALUES (15, 3, 'Ryu Min-seok', 'Keria', 'Support', 'South Korea', 62.12);
INSERT INTO Player VALUES (4, 4, 'Rasmus Winther', 'Caps', 'Mid', 'Denmark', 67.80);
INSERT INTO Player VALUES (16, 4, 'Sergen Celik', 'BrokenBlade', 'Top', 'Germany', 57.51);
INSERT INTO Player VALUES (17, 4, 'Mihael Mehle', 'Mikyx', 'Support', 'Slovenia', 68.09);
INSERT INTO Player VALUES (18, 9, 'Jeong Ji-hoon', 'Chovy', 'Mid', 'South Korea', 61.99);
INSERT INTO Player VALUES (19, 9, 'Kim Geon-bu', 'Canyon', 'Jungle', 'South Korea', 61.20);
INSERT INTO Player VALUES (20, 9, 'Park Jae-hyuk', 'Ruler', 'ADC', 'South Korea', 58.67);
--Fortnite
INSERT INTO Player VALUES (5, 5, 'Kyle Giersdorf', 'Bugha', 'IGL', 'USA', 72.00);
INSERT INTO Player VALUES (21, 5, 'Kyle Jackson', 'Mongraal', 'Fragger', 'UK', 57.30);
INSERT INTO Player VALUES (6, 6, 'Peter Kata', 'Peterbot', 'Fragger', 'USA', 78.20);
INSERT INTO Player VALUES (22, 6, 'Miguel Moreno', 'Pollo', 'IGL', 'USA', 69.19);
INSERT INTO Player VALUES (23, 10, 'Cody Conrod', 'Clix', 'Fragger', 'USA', 73.66);
INSERT INTO Player VALUES (24, 10, 'Ryan Lammers', 'Ritual', 'IGL', 'USA', 60.41);
--Free Agents
INSERT INTO Player VALUES (25, NULL, 'Free Agent One', 'shroudling', 'Duelist', 'Canada', 55.00);

--Played_by Values
--Valorant
INSERT INTO Played_by VALUES (1, 1, 24, 14, 5, 2.07);
INSERT INTO Played_by VALUES (1, 2, 16, 18, 9, 1.39);
INSERT INTO Played_by VALUES (1, 7, 11, 13, 12, 1.77);
INSERT INTO Played_by VALUES (1, 8, 18, 16, 9, 1.69);
INSERT INTO Played_by VALUES (1, 9, 19, 12, 8, 2.25);
INSERT INTO Played_by VALUES (1, 10, 22, 12, 6, 2.33);
INSERT INTO Played_by VALUES (4, 1, 23, 12, 12, 2.92);
INSERT INTO Played_by VALUES (4, 7, 11, 11, 4, 1.36);
INSERT INTO Played_by VALUES (4, 8, 21, 22, 9, 1.36);
INSERT INTO Played_by VALUES (4, 11, 29, 16, 2, 1.94);
INSERT INTO Played_by VALUES (4, 12, 23, 11, 9, 2.91);
INSERT INTO Played_by VALUES (4, 13, 14, 10, 11, 2.50);
INSERT INTO Played_by VALUES (5, 2, 18, 21, 12, 1.43);
INSERT INTO Played_by VALUES (5, 9, 21, 11, 11, 2.91);
INSERT INTO Played_by VALUES (5, 10, 13, 13, 4, 1.31);
INSERT INTO Played_by VALUES (5, 11, 29, 16, 6, 2.19);
INSERT INTO Played_by VALUES (5, 12, 23, 8, 9, 4.00);
INSERT INTO Played_by VALUES (5, 13, 11, 13, 12, 1.77);
--League of Legends
INSERT INTO Played_by VALUES (2, 3, 12, 3, 11, 7.67);
INSERT INTO Played_by VALUES (2, 4, 7, 6, 8, 2.50);
INSERT INTO Played_by VALUES (2, 14, 1, 2, 11, 6.00);
INSERT INTO Played_by VALUES (2, 15, 3, 2, 6, 4.50);
INSERT INTO Played_by VALUES (2, 16, 7, 7, 2, 1.29);
INSERT INTO Played_by VALUES (2, 17, 0, 4, 11, 2.75);
INSERT INTO Played_by VALUES (6, 3, 10, 0, 10, 20.00);
INSERT INTO Played_by VALUES (6, 14, 5, 1, 16, 21.00);
INSERT INTO Played_by VALUES (6, 15, 3, 4, 13, 4.00);
INSERT INTO Played_by VALUES (6, 18, 6, 1, 9, 15.00);
INSERT INTO Played_by VALUES (6, 19, 5, 4, 5, 2.50);
INSERT INTO Played_by VALUES (6, 20, 0, 3, 6, 2.00);
INSERT INTO Played_by VALUES (7, 4, 5, 2, 5, 5.00);
INSERT INTO Played_by VALUES (7, 16, 0, 7, 9, 1.29);
INSERT INTO Played_by VALUES (7, 17, 6, 3, 2, 2.67);
INSERT INTO Played_by VALUES (7, 18, 0, 1, 6, 6.00);
INSERT INTO Played_by VALUES (7, 19, 6, 5, 17, 4.60);
INSERT INTO Played_by VALUES (7, 20, 10, 0, 3, 13.00);
--Fortnite
INSERT INTO Played_by VALUES (3, 5, 18, 4, 6, 6.00);
INSERT INTO Played_by VALUES (3, 6, 14, 5, 4, 3.60);
INSERT INTO Played_by VALUES (3, 21, 12, 2, 5, 8.50);
INSERT INTO Played_by VALUES (3, 22, 9, 3, 6, 5.00);
INSERT INTO Played_by VALUES (8, 5, 9, 2, 2, 5.50);
INSERT INTO Played_by VALUES (8, 21, 6, 2, 2, 4.00);
INSERT INTO Played_by VALUES (8, 23, 4, 3, 2, 2.00);
INSERT INTO Played_by VALUES (8, 24, 6, 1, 3, 9.00);
INSERT INTO Played_by VALUES (9, 6, 13, 2, 6, 9.50);
INSERT INTO Played_by VALUES (9, 22, 13, 3, 0, 4.33);
INSERT INTO Played_by VALUES (9, 23, 8, 1, 4, 12.00);
INSERT INTO Played_by VALUES (9, 24, 9, 2, 0, 4.50);

--Participated_in
INSERT INTO participated_in VALUES (1, 1);
INSERT INTO participated_in VALUES (2, 1);
INSERT INTO participated_in VALUES (8, 1);
INSERT INTO participated_in VALUES (3, 2);
INSERT INTO participated_in VALUES (4, 2);
INSERT INTO participated_in VALUES (9, 2);
INSERT INTO participated_in VALUES (5, 3);
INSERT INTO participated_in VALUES (6, 3);
INSERT INTO participated_in VALUES (10, 3);

--Sponsored_by
INSERT INTO sponsored_by VALUES (1, 1);
INSERT INTO sponsored_by VALUES (1, 6);
INSERT INTO sponsored_by VALUES (2, 3);
INSERT INTO sponsored_by VALUES (3, 2);
INSERT INTO sponsored_by VALUES (4, 1);
INSERT INTO sponsored_by VALUES (5, 2);
INSERT INTO sponsored_by VALUES (6, 4);
INSERT INTO sponsored_by VALUES (8, 4);
INSERT INTO sponsored_by VALUES (9, 6);
INSERT INTO sponsored_by VALUES (10, 8);

--Competes_in
INSERT INTO competes_in VALUES (1, 1);
INSERT INTO competes_in VALUES (2, 1);
INSERT INTO competes_in VALUES (3, 2);
INSERT INTO competes_in VALUES (4, 2);
INSERT INTO competes_in VALUES (5, 3);
INSERT INTO competes_in VALUES (6, 3);
INSERT INTO competes_in VALUES (1, 4);
INSERT INTO competes_in VALUES (8, 4);
INSERT INTO competes_in VALUES (2, 5);
INSERT INTO competes_in VALUES (8, 5);
INSERT INTO competes_in VALUES (3, 6);
INSERT INTO competes_in VALUES (9, 6);
INSERT INTO competes_in VALUES (4, 7);
INSERT INTO competes_in VALUES (9, 7);
INSERT INTO competes_in VALUES (5, 8);
INSERT INTO competes_in VALUES (10, 8);
INSERT INTO competes_in VALUES (6, 9);
INSERT INTO competes_in VALUES (10, 9);


-- ============================================================================
-- SECTION 1: SIMPLE STATEMENTS (Statements 1 to 11)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Statement 01: Shooter and Battle Royale Games
-- Explanation: Get the name and developer of every game whose genre is
-- a shooter or a battle royale.
-- ----------------------------------------------------------------------------
SELECT game_name, developer
FROM Game
WHERE genre LIKE '%shooter%' OR genre LIKE '%Battle Royale%';

-- ----------------------------------------------------------------------------
-- Statement 02: Tournaments by Prize Pool
-- Explanation: List every tournament with its location and prize pool, sorted
-- from the biggest prize pool to the smallest.
-- ----------------------------------------------------------------------------
SELECT tournament_name, location, prize_pool
FROM Tournament
ORDER BY prize_pool DESC;

-- ----------------------------------------------------------------------------
-- Statement 03: Average Player Win Rate
-- Explanation: Compute the average win rate across all players.
-- ----------------------------------------------------------------------------
SELECT AVG(win_rate) AS avg_player_win_rate
FROM Player;

-- ----------------------------------------------------------------------------
-- Statement 04: Add Monster Energy Sponsor
-- Explanation: Insert Monster Energy as a new sponsor, then display that
-- sponsor row to confirm it was added.
-- ----------------------------------------------------------------------------
INSERT INTO Sponsor
VALUES (5, 'Monster Energy', 'Beverage');

SELECT *
FROM Sponsor
WHERE sponsor_id = 5;

-- ----------------------------------------------------------------------------
-- Statement 05: Update Monster Energy Sponsor Type
-- Explanation: Change the sponsor type of Monster Energy to Energy Drink, then
-- display that sponsor row to confirm the change.
-- ----------------------------------------------------------------------------
UPDATE Sponsor
SET type = 'Energy Drink'
WHERE sponsor_id = 5;

SELECT *
FROM Sponsor
WHERE sponsor_id = 5;

-- ----------------------------------------------------------------------------
-- Statement 06: North America Teams
-- Explanation: List every team in North America, ordered alphabetically by
-- team name.
-- ----------------------------------------------------------------------------
SELECT team_name, region
FROM Team
WHERE region LIKE '%North America%'
ORDER BY team_name;

-- ----------------------------------------------------------------------------
-- Statement 07: Aggregate Prize Pool Metrics
-- Explanation: Find the largest prize pool, the total prize money, and the
-- number of tournaments.
-- ----------------------------------------------------------------------------
SELECT MAX(prize_pool) AS largest_prize_pool,
       SUM(prize_pool) AS total_prize_money,
       COUNT(*) AS total_tournaments
FROM Tournament;

-- ----------------------------------------------------------------------------
-- Statement 08: Add Cloud9 Team
-- Explanation: Insert Cloud9 as a new team that has not played any matches,
-- then display the team table to confirm it was added.
-- ----------------------------------------------------------------------------
INSERT INTO Team VALUES (7, 'Cloud9', 'North America');

SELECT * FROM Team;

-- ----------------------------------------------------------------------------
-- Statement 09: USA Players by Win Rate
-- Explanation: List every player from the USA with their role and win rate,
-- sorted from the highest win rate to the lowest.
-- ----------------------------------------------------------------------------
SELECT gamertag, role, win_rate
FROM Player
WHERE country = 'USA'
ORDER BY win_rate DESC;

-- ----------------------------------------------------------------------------
-- Statement 10: Add Nike Sponsor
-- Explanation: Insert Nike as a new sponsor that has no teams attached, then
-- display the sponsor table to confirm Nike was added.
-- ----------------------------------------------------------------------------
INSERT INTO Sponsor VALUES (7, 'Nike', 'Apparel');

SELECT * FROM Sponsor;

-- ----------------------------------------------------------------------------
-- Statement 11: Remove Nike Sponsor
-- Explanation: Delete the sponsor Nike since it has no teams attached, then
-- display the sponsor table to confirm it was removed.
-- ----------------------------------------------------------------------------
DELETE FROM Sponsor WHERE sponsor_id = 7;

SELECT * FROM Sponsor;


-- ============================================================================
-- SECTION 2: INTERMEDIATE STATEMENTS (Statements 12 to 21)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Statement 12: Match Details
-- Explanation: Show each match with its game, tournament, date, and result by
-- joining Match with Tournament and Game.
-- ----------------------------------------------------------------------------
SELECT m.match_id, g.game_name, t.tournament_name, m.match_date, m.result
FROM Match m
JOIN Tournament t ON m.tournament_id = t.tournament_id
JOIN Game g ON m.game_id = g.game_id;

-- ----------------------------------------------------------------------------
-- Statement 13: Teams and Their Sponsors
-- Explanation: Show each team with its sponsor using left joins, so teams
-- without a sponsor are still included.
-- ----------------------------------------------------------------------------
SELECT tm.team_name, s.name AS sponsor_name
FROM Team tm
LEFT JOIN sponsored_by sb ON tm.team_id = sb.team_id
LEFT JOIN Sponsor s ON sb.sponsor_id = s.sponsor_id;

-- ----------------------------------------------------------------------------
-- Statement 14: High-Kill Matches
-- Explanation: Add up the kills for each match and only show matches with
-- more than 20 total kills.
-- ----------------------------------------------------------------------------
SELECT match_id, SUM(kills) AS total_match_kills
FROM Played_by
GROUP BY match_id
HAVING SUM(kills) > 20;

-- ----------------------------------------------------------------------------
-- Statement 15: Above-Average Win Rate Players
-- Explanation: Show players whose win rate is higher than the overall average
-- win rate, using a scalar subquery.
-- ----------------------------------------------------------------------------
SELECT gamertag, win_rate
FROM Player
WHERE win_rate > (SELECT AVG(win_rate) FROM Player);

-- ----------------------------------------------------------------------------
-- Statement 16: USA Win Rate Bonus
-- Explanation: Give USA players with a win rate over 70% an extra 0.50%, then
-- display the USA players to confirm the new win rates.
-- ----------------------------------------------------------------------------
UPDATE Player
SET win_rate = win_rate + 0.50
WHERE country = 'USA' AND win_rate > 70.00;

SELECT gamertag, country, win_rate
FROM Player
WHERE country = 'USA';

-- ----------------------------------------------------------------------------
-- Statement 17: Players With Their Teams
-- Explanation: Show each player with their team name and region that's ordered
-- by team name.
-- ----------------------------------------------------------------------------
SELECT p.gamertag, p.role, t.team_name, t.region
FROM Player p
JOIN Team t ON p.team_id = t.team_id
ORDER BY t.team_name;

-- ----------------------------------------------------------------------------
-- Statement 18: Matches Played Per Team
-- Explanation: Count how many matches each team has played using a left join
-- so teams with zero matches are still included.
-- ----------------------------------------------------------------------------
SELECT t.team_name, COUNT(ci.match_id) AS matches_played
FROM Team t
LEFT JOIN competes_in ci ON t.team_id = ci.team_id
GROUP BY t.team_id, t.team_name;

-- ----------------------------------------------------------------------------
-- Statement 19: Average Win Rate by Region
-- Explanation: Show the average player win rate for each team region and only
-- include regions that average above 65%.
-- ----------------------------------------------------------------------------
SELECT t.region, ROUND(AVG(p.win_rate), 2) AS avg_win_rate
FROM Team t
JOIN Player p ON t.team_id = p.team_id
GROUP BY t.region
HAVING AVG(p.win_rate) > 65;

-- ----------------------------------------------------------------------------
-- Statement 20: Above-Average Prize Pool Tournaments
-- Explanation: Show tournaments whose prize pool is larger than the average
-- prize pool, using a scalar subquery.
-- ----------------------------------------------------------------------------
SELECT tournament_name, prize_pool
FROM Tournament
WHERE prize_pool > (SELECT AVG(prize_pool) FROM Tournament);

-- ----------------------------------------------------------------------------
-- Statement 21: Valorant Prize Pool Increase
-- Explanation: Add 250000 to the prize pool of every Valorant tournament, then
-- display the tournament table to confirm the change.
-- ----------------------------------------------------------------------------
UPDATE Tournament
SET prize_pool = prize_pool + 250000
WHERE game_id = (SELECT game_id FROM Game WHERE game_name = 'Valorant');

SELECT tournament_name, prize_pool FROM Tournament;


-- ============================================================================
-- SECTION 3: COMPLEX STATEMENTS (Statements 22 to 33)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- Statement 22: Player Totals (CTE)
-- Explanation: Use a CTE to total each player's kills and assists across all
-- matches, then show them with their gamertag.
-- ----------------------------------------------------------------------------
WITH PlayerTotals AS (
    SELECT player_id, SUM(kills) AS total_kills, SUM(assists) AS total_assists
    FROM Played_by
    GROUP BY player_id
)
SELECT p.gamertag, pt.total_kills, pt.total_assists
FROM PlayerTotals pt
JOIN Player p ON pt.player_id = p.player_id;

-- ----------------------------------------------------------------------------
-- Statement 23: KDA Ranking (Window Function)
-- Explanation: Rank every player match performance by KDA using DENSE_RANK,
-- with the highest KDA ranked first.
-- ----------------------------------------------------------------------------
SELECT p.gamertag, g.game_name, pb.kda,
       DENSE_RANK() OVER (ORDER BY pb.kda DESC) AS overall_kda_rank
FROM Played_by pb
JOIN Player p ON pb.player_id = p.player_id
JOIN Match m ON pb.match_id = m.match_id
JOIN Game g ON m.game_id = g.game_id;

-- ----------------------------------------------------------------------------
-- Statement 24: Teams That Have Played (EXISTS)
-- Explanation: Show teams that have played in at least one match, using a
-- correlated EXISTS subquery.
-- ----------------------------------------------------------------------------
SELECT t.team_name, t.region
FROM Team t
WHERE EXISTS (
    SELECT 1
    FROM competes_in ci
    WHERE ci.team_id = t.team_id
);

-- ----------------------------------------------------------------------------
-- Statement 25: Teams and Sponsors Combined (UNION)
-- Explanation: Combine team names and sponsor names into a single list,
-- labeling each entry by type.
-- ----------------------------------------------------------------------------
SELECT team_name AS organization_name, 'Esports Team' AS organization_type FROM Team
UNION
SELECT name AS organization_name, 'Corporate Sponsor' AS organization_type FROM Sponsor;

-- ----------------------------------------------------------------------------
-- Statement 26: Performance Rating (CASE)
-- Explanation: Label each player's match performance as MVP, Strong, or
-- Standard based on their KDA, using a CASE expression.
-- ----------------------------------------------------------------------------
SELECT p.gamertag, pb.match_id, pb.kda,
       CASE
           WHEN pb.kda >= 5.00 THEN 'MVP Performance'
           WHEN pb.kda >= 2.00 THEN 'Strong Performance'
           ELSE 'Standard Performance'
       END AS performance_rating
FROM Played_by pb
JOIN Player p ON pb.player_id = p.player_id;

-- ----------------------------------------------------------------------------
-- Statement 27: Player Match Stats View (CREATE VIEW)
-- Explanation: Create a view combining each player's match stats with
-- their team, game, and tournament. Then, query it to show each game's average
-- kills per player.
-- ----------------------------------------------------------------------------
CREATE VIEW PlayerMatchStats AS
SELECT p.gamertag, t.team_name, g.game_name, tr.tournament_name,
       pb.kills, pb.deaths, pb.assists, pb.kda
FROM Played_by pb
JOIN Player p ON pb.player_id = p.player_id
JOIN Team t ON p.team_id = t.team_id
JOIN Match m ON pb.match_id = m.match_id
JOIN Game g ON m.game_id = g.game_id
JOIN Tournament tr ON m.tournament_id = tr.tournament_id;

SELECT game_name, ROUND(AVG(kills), 2) AS avg_kills
FROM PlayerMatchStats
GROUP BY game_name;

-- ----------------------------------------------------------------------------
-- Statement 28: Sponsored Teams Excluding Red Bull (EXCEPT)
-- Explanation: Find teams that have a sponsor, but not by Red Bull,
-- using EXCEPT set operation.
-- ----------------------------------------------------------------------------
SELECT t.team_name
FROM Team t
JOIN sponsored_by sb ON t.team_id = sb.team_id
EXCEPT
SELECT t.team_name
FROM Team t
JOIN sponsored_by sb ON t.team_id = sb.team_id
JOIN Sponsor s ON sb.sponsor_id = s.sponsor_id
WHERE s.name = 'Red Bull';

-- ----------------------------------------------------------------------------
-- Statement 29: Top KDA Player Per Game (CTE + ROW_NUMBER)
-- Explanation: Use a CTE and ROW_NUMBER partitioned by game to find the
-- highest-KDA player in each game.
-- ----------------------------------------------------------------------------
WITH RankedPlayers AS (
    SELECT g.game_name, p.gamertag, pb.kda,
           ROW_NUMBER() OVER (PARTITION BY g.game_name ORDER BY pb.kda DESC) AS rn
    FROM Played_by pb
    JOIN Player p ON pb.player_id = p.player_id
    JOIN Match m ON pb.match_id = m.match_id
    JOIN Game g ON m.game_id = g.game_id
)
SELECT game_name, gamertag, kda
FROM RankedPlayers
WHERE rn = 1;

-- ----------------------------------------------------------------------------
-- Statement 30: Multi-Action Stat Trigger (CREATE TRIGGER)
-- Explanation: Create a trigger that runs two actions after each insert on
-- Played_by. The first calculates any missing KDA value and the second gives
-- a win rate bonus to players with 10+ kills.
-- ----------------------------------------------------------------------------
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

-- ----------------------------------------------------------------------------
-- Statement 31: Fire the Trigger and Rate the Result (CTE + CASE)
-- Explanation: Insert a stat row with no KDA so the trigger fires, then show
-- the new row with its calculated KDA and win rate bonus. A CTE retrieves that
-- specific row from Played_by, and a CASE expression rates the performance as
-- MVP, Strong, or Standard based on KDA. Played_by row is displayed to 
-- confirm that the KDA was added. 
-- ----------------------------------------------------------------------------
INSERT INTO Played_by (match_id, player_id, kills, deaths, assists)
VALUES (1, 3, 10, 5, 5);

WITH NewRow AS (
    SELECT match_id, player_id, kills, kda
    FROM Played_by
    WHERE match_id = 1 AND player_id = 3
)
SELECT p.gamertag, nr.kills, nr.kda, p.win_rate,
       CASE
           WHEN nr.kda >= 5.00 THEN 'MVP Performance'
           WHEN nr.kda >= 2.00 THEN 'Strong Performance'
           ELSE 'Standard Performance'
       END AS performance_rating
FROM NewRow nr
JOIN Player p ON nr.player_id = p.player_id;

SELECT * FROM Played_by WHERE match_id = 1 AND player_id = 3;

-- ----------------------------------------------------------------------------
-- Statement 32: Teams Without Matches
-- Explanation: Show teams that have not played in any matches, using a
-- NOT EXISTS subquery.
-- ----------------------------------------------------------------------------
SELECT t.team_name, t.region
FROM Team t
WHERE NOT EXISTS (
    SELECT 1
    FROM competes_in ci
    WHERE ci.team_id = t.team_id
);

-- ----------------------------------------------------------------------------
-- Statement 33: Team Match Results View and Tournament Standings (CREATE VIEW)
-- Explanation: Create a view with one row per team per match, showing the
-- opponent and whether the team won (the result is stored as
-- '<team name> Won'). Then, query it to build the standings for a tournament:
-- matches played, wins, losses, and win percentage for each registered team.
-- ----------------------------------------------------------------------------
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

SELECT tm.team_name, tm.region,
       COUNT(r.match_id)       AS played,
       COALESCE(SUM(r.won), 0) AS wins,
       COUNT(r.match_id) - COALESCE(SUM(r.won), 0) AS losses,
       ROUND(100.0 * COALESCE(SUM(r.won), 0) / MAX(COUNT(r.match_id), 1), 1) AS win_pct
FROM participated_in pi
JOIN Team tm ON pi.team_id = tm.team_id
LEFT JOIN TeamMatchResults r
       ON r.team_id = pi.team_id AND r.tournament_id = pi.tournament_id
WHERE pi.tournament_id = 1
GROUP BY tm.team_id, tm.team_name, tm.region
ORDER BY wins DESC, win_pct DESC, tm.team_name;
