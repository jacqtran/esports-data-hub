PRAGMA foreign_keys = ON;

-- Drop tables in reverse order of dependencies to allow clean re-execution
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

INSERT INTO Game VALUES (1, 'Valorant', 'First-person shooter', 'Riot Games');
INSERT INTO Game VALUES (2, 'League of Legends', 'Multiplayer Online Battle Arena', 'Riot Games');
INSERT INTO Game VALUES (3, 'Fortnite', 'Battle Royale', 'Epic Games');

INSERT INTO Tournament VALUES (1, 'VCT Masters Tokyo', 1, '06-6-2026', '06-21-2026', 'Tokyo, Japan', 1000000.00);
INSERT INTO Tournament VALUES (2, 'Worlds 2026', 2, '10-15-2026', '11-14-2026', 'Los Angeles, USA', 5000000.00);
INSERT INTO Tournament VALUES (3, 'FNCS Global Championship', 3, '09-26-2026', '09-27-2026', 'Antwerp, Belgium', 2000000.00);

--val
INSERT INTO Team VALUES (1, 'Sentinels', 'North America');
INSERT INTO Team VALUES (2, 'Fnatic', 'EMEA');
--league
INSERT INTO Team VALUES (3, 'T1', 'Pacific');
INSERT INTO Team VALUES (4, 'G2 Esports', 'EMEA');
--fortnite
INSERT INTO Team VALUES (5, 'Team Falcons', 'Middle East');
INSERT INTO Team VALUES (6, 'Dignitas', 'North America');

INSERT INTO Sponsor VALUES (1, 'Logitech G', 'Hardware');
INSERT INTO Sponsor VALUES (2, 'Red Bull', 'Beverage');
INSERT INTO Sponsor VALUES (3, 'Secretlab', 'Furniture');
INSERT INTO Sponsor VALUES (4, 'HyperX', 'Peripherals');

--val
INSERT INTO Player VALUES (1, 1, 'Tyson Ngo', 'TenZ', 'Duelist', 'Canada', 68.50);
INSERT INTO Player VALUES (2, 2, 'Jake Howlett', 'Boaster', 'Controller', 'UK', 59.10);
--league
INSERT INTO Player VALUES (3, 3, 'Lee Sang-hyeok', 'Faker', 'Mid', 'South Korea', 75.40);
INSERT INTO Player VALUES (4, 4, 'Rasmus Winther', 'Caps', 'Mid', 'Denmark', 67.80);
--fortnite
INSERT INTO Player VALUES (5, 5, 'Kyle Giersdorf', 'Bugha', 'IGL', 'USA', 72.00);
INSERT INTO Player VALUES (6, 6, 'Peter Kata', 'Peterbot', 'Fragger', 'USA', 78.20);

INSERT INTO Match VALUES (1, 1, 1, '06-12-2026', 'Sentinels Won');
INSERT INTO Match VALUES (2, 2, 2, '10-22-2026', 'T1 Won');
INSERT INTO Match VALUES (3, 3, 3, '09-26-2026', 'Team Falcons Won');

--val
INSERT INTO Played_by VALUES (1, 1, 24, 14, 5, 2.07);
INSERT INTO Played_by VALUES (1, 2, 16, 18, 9, 1.39);
--league
INSERT INTO Played_by VALUES (2, 3, 12, 3, 11, 7.67);
INSERT INTO Played_by VALUES (2, 4, 7, 6, 8, 2.50);
--  fortnite
INSERT INTO Played_by VALUES (3, 5, 18, 4, 6, 6.00);
INSERT INTO Played_by VALUES (3, 6, 14, 5, 4, 3.60);

INSERT INTO participated_in VALUES (1, 1);
INSERT INTO participated_in VALUES (2, 1);
INSERT INTO participated_in VALUES (3, 2);
INSERT INTO participated_in VALUES (4, 2);
INSERT INTO participated_in VALUES (5, 3);
INSERT INTO participated_in VALUES (6, 3);


INSERT INTO sponsored_by VALUES (1, 1);
INSERT INTO sponsored_by VALUES (2, 3);
INSERT INTO sponsored_by VALUES (3, 2);
INSERT INTO sponsored_by VALUES (4, 1);
INSERT INTO sponsored_by VALUES (5, 2);
INSERT INTO sponsored_by VALUES (6, 4);


INSERT INTO competes_in VALUES (1, 1);
INSERT INTO competes_in VALUES (2, 1);
INSERT INTO competes_in VALUES (3, 2);
INSERT INTO competes_in VALUES (4, 2);
INSERT INTO competes_in VALUES (5, 3);
INSERT INTO competes_in VALUES (6, 3);


--simple statements
-- Gets all games that are shooter or battle royale games.
SELECT game_name, developer 
FROM Game 
WHERE genre LIKE '%shooter%' OR genre LIKE '%Battle Royale%';


-- Shows tournaments ordered from the biggest prize pool to the smallest.
SELECT tournament_name, location, prize_pool 
FROM Tournament 
ORDER BY prize_pool DESC;


-- Calculates the average win rate of all players.
SELECT AVG(win_rate) AS average_player_win_rate 
FROM Player;


-- Adds Monster Energy as a new sponsor.
INSERT INTO Sponsor VALUES (5, 'Monster Energy', 'Beverage');

-- Changes Monster Energy's sponsor type to Energy Drink.
UPDATE Sponsor SET type = 'Energy Drink' WHERE sponsor_id = 5;



--Intermediate statements
-- Shows each match with its game, tournament, date, and result.
SELECT m.match_id, g.game_name, t.tournament_name, m.match_date, m.result
FROM Match m
JOIN Tournament t ON m.tournament_id = t.tournament_id
JOIN Game g ON m.game_id = g.game_id;


-- Shows each team and its sponsor, including teams without sponsors.
SELECT tm.team_name, s.name AS sponsor_name
FROM Team tm
LEFT JOIN sponsored_by sb ON tm.team_id = sb.team_id
LEFT JOIN Sponsor s ON sb.sponsor_id = s.sponsor_id;


-- Adds up the kills for each match and only shows matches with over 20 kills.
SELECT match_id, SUM(kills) AS total_match_kills
FROM Played_by
GROUP BY match_id
HAVING SUM(kills) > 20;


-- Shows players who have a higher win rate than the overall average.
SELECT gamertag, win_rate
FROM Player
WHERE win_rate > (SELECT AVG(win_rate) FROM Player);


-- Gives USA players with over 70% win rate an extra 0.50%.
UPDATE Player
SET win_rate = win_rate + 0.50
WHERE country = 'USA' AND win_rate > 70.00;

--Complex statements
-- Gets each player's total kills and assists, then shows their gamertag.
WITH PlayerTotals AS (
    SELECT player_id, SUM(kills) AS total_kills, SUM(assists) AS total_assists
    FROM Played_by
    GROUP BY player_id
)
SELECT p.gamertag, pt.total_kills, pt.total_assists
FROM PlayerTotals pt
JOIN Player p ON pt.player_id = p.player_id;


-- Ranks players by their KDA, with the highest KDA ranked first.
SELECT p.gamertag, g.game_name, pb.kda,
       DENSE_RANK() OVER (ORDER BY pb.kda DESC) AS overall_kda_rank
FROM Played_by pb
JOIN Player p ON pb.player_id = p.player_id
JOIN Match m ON pb.match_id = m.match_id
JOIN Game g ON m.game_id = g.game_id;


-- Shows teams that have played in at least one match.
SELECT t.team_name, t.region
FROM Team t
WHERE EXISTS (
    SELECT 1 
    FROM competes_in ci 
    WHERE ci.team_id = t.team_id
);


-- Combines team names and sponsor names into one list.
SELECT team_name AS organization_name, 'Esports Team' AS organization_type FROM Team
UNION
SELECT name AS organization_name, 'Corporate Sponsor' AS organization_type FROM Sponsor;


-- Labels each player's match performance based on their KDA.
SELECT p.gamertag, pb.match_id, pb.kda,
       CASE
           WHEN pb.kda >= 5.00 THEN 'MVP Performance'
           WHEN pb.kda >= 2.00 THEN 'Strong Performance'
           ELSE 'Standard Performance'
       END AS performance_rating
FROM Played_by pb
JOIN Player p ON pb.player_id = p.player_id;