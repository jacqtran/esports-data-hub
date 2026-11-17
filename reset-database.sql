-- ============================================================================
-- RESET SCRIPT: Esports Data Hub
-- Restores Checkpoint2-dbase.sqlite3 to its raw seeded state (all tables
-- recreated with the original sample data, no view, trigger, or extra rows).
--
-- Run with:
--   sqlite3 Checkpoint2-dbase.sqlite3
--   .read reset-database.sql
-- ============================================================================

PRAGMA foreign_keys = ON;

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
INSERT INTO Tournament VALUES (1, 'VCT Masters Tokyo', 1, '06-6-2026', '06-21-2026', 'Tokyo, Japan', 1000000.00);
INSERT INTO Tournament VALUES (2, 'Worlds 2026', 2, '10-15-2026', '11-14-2026', 'Los Angeles, USA', 5000000.00);
INSERT INTO Tournament VALUES (3, 'FNCS Global Championship', 3, '09-26-2026', '09-27-2026', 'Antwerp, Belgium', 2000000.00);

--Sponsors
INSERT INTO Sponsor VALUES (1, 'Logitech G', 'Hardware');
INSERT INTO Sponsor VALUES (2, 'Red Bull', 'Beverage');
INSERT INTO Sponsor VALUES (3, 'Secretlab', 'Furniture');
INSERT INTO Sponsor VALUES (4, 'HyperX', 'Peripherals');

--Matches
INSERT INTO Match VALUES (1, 1, 1, '06-12-2026', 'Sentinels Won');
INSERT INTO Match VALUES (2, 2, 2, '10-22-2026', 'T1 Won');
INSERT INTO Match VALUES (3, 3, 3, '09-26-2026', 'Team Falcons Won');

--List of Teams
--Valorant
INSERT INTO Team VALUES (1, 'Sentinels', 'North America');
INSERT INTO Team VALUES (2, 'Fnatic', 'EMEA');
--League of Legends
INSERT INTO Team VALUES (3, 'T1', 'Pacific');
INSERT INTO Team VALUES (4, 'G2 Esports', 'EMEA');
--Fortnite
INSERT INTO Team VALUES (5, 'Team Falcons', 'Middle East');
INSERT INTO Team VALUES (6, 'Dignitas', 'North America');

--List of Players
--Valorant
INSERT INTO Player VALUES (1, 1, 'Tyson Ngo', 'TenZ', 'Duelist', 'Canada', 68.50);
INSERT INTO Player VALUES (2, 2, 'Jake Howlett', 'Boaster', 'Controller', 'UK', 59.10);
--League of Legends
INSERT INTO Player VALUES (3, 3, 'Lee Sang-hyeok', 'Faker', 'Mid', 'South Korea', 75.40);
INSERT INTO Player VALUES (4, 4, 'Rasmus Winther', 'Caps', 'Mid', 'Denmark', 67.80);
--Fortnite
INSERT INTO Player VALUES (5, 5, 'Kyle Giersdorf', 'Bugha', 'IGL', 'USA', 72.00);
INSERT INTO Player VALUES (6, 6, 'Peter Kata', 'Peterbot', 'Fragger', 'USA', 78.20);

--Played_by Values
--Valorant
INSERT INTO Played_by VALUES (1, 1, 24, 14, 5, 2.07);
INSERT INTO Played_by VALUES (1, 2, 16, 18, 9, 1.39);
--League of Legends
INSERT INTO Played_by VALUES (2, 3, 12, 3, 11, 7.67);
INSERT INTO Played_by VALUES (2, 4, 7, 6, 8, 2.50);
--Fortnite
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


