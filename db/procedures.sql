USE rockettv;

CREATE OR REPLACE VIEW TournamentInfo AS
    SELECT T.TournamentID, 'Worlds' AS Type, W.SeasonID,
           NULL AS SplitNum, NULL AS RegionName, NULL AS OpenNum,
           CONCAT(W.SeasonID, ' Worlds') AS Name,
           W.Location, T.StartDate, T.EndDate
    FROM Tournament T JOIN Worlds W ON W.TournamentID = T.TournamentID
    UNION ALL
    SELECT T.TournamentID, 'Major', M.SeasonID,
           M.SplitNum, NULL, NULL,
           CONCAT(M.SeasonID, ' Split ', M.SplitNum, ' Major'),
           M.Location, T.StartDate, T.EndDate
    FROM Tournament T JOIN Major M ON M.TournamentID = T.TournamentID
    UNION ALL
    SELECT T.TournamentID, 'Open', O.SeasonID,
           O.SplitNum, O.RegionName, O.OpenNum,
           CONCAT(O.SeasonID, ' Split ', O.SplitNum, ' ', O.RegionName, ' Open ', O.OpenNum),
           NULL, T.StartDate, T.EndDate
    FROM Tournament T JOIN Open O ON O.TournamentID = T.TournamentID;

CREATE OR REPLACE VIEW MatchSummary AS
    SELECT SM.TournamentID, TI.Name AS TournamentName, SM.MatchID,
           SM.Team1ID, T1.TeamName AS Team1Name,
           SM.Team2ID, T2.TeamName AS Team2Name,
           SM.Team1Score, SM.Team2Score, SM.BestOf, SM.RoundNum, SM.BracketSlot,
           (SELECT MIN(G.Date) FROM Game G
            WHERE G.TournamentID = SM.TournamentID AND G.MatchID = SM.MatchID) AS MatchDate
    FROM SeriesMatch SM
    JOIN TournamentInfo TI ON TI.TournamentID = SM.TournamentID
    JOIN Team T1 ON T1.TeamID = SM.Team1ID
    JOIN Team T2 ON T2.TeamID = SM.Team2ID;

DROP PROCEDURE IF EXISTS GetAllTeams;
DROP PROCEDURE IF EXISTS GetTeamsByRegion;
DROP PROCEDURE IF EXISTS GetPlayerCareerStats;
DROP PROCEDURE IF EXISTS GetPlayer;
DROP PROCEDURE IF EXISTS GetPlayerTeamHistory;
DROP PROCEDURE IF EXISTS GetTournaments;
DROP PROCEDURE IF EXISTS GetTournament;
DROP PROCEDURE IF EXISTS GetTournamentStandings;
DROP PROCEDURE IF EXISTS GetRegions;
DROP PROCEDURE IF EXISTS GetTournamentMatches;
DROP PROCEDURE IF EXISTS GetRecentMatches;
DROP PROCEDURE IF EXISTS GetTeamRecord;
DROP PROCEDURE IF EXISTS GetTeam;
DROP PROCEDURE IF EXISTS GetTeamRoster;
DROP PROCEDURE IF EXISTS GetTeamMatches;
DROP PROCEDURE IF EXISTS GetLeaderboard;
DROP PROCEDURE IF EXISTS GetRatingLeaderboard;
DROP PROCEDURE IF EXISTS GetMatch;
DROP PROCEDURE IF EXISTS GetMatchGames;
DROP PROCEDURE IF EXISTS GetMatchPlayerStats;
DROP PROCEDURE IF EXISTS GetHeadToHead;
DROP PROCEDURE IF EXISTS GetHeadToHeadRecord;
DROP PROCEDURE IF EXISTS SearchTeamsAndPlayers;
DROP PROCEDURE IF EXISTS GetUserForLogin;
DROP PROCEDURE IF EXISTS RegisterViewer;
DROP PROCEDURE IF EXISTS FollowTeam;
DROP PROCEDURE IF EXISTS UnfollowTeam;
DROP PROCEDURE IF EXISTS GetViewerTeams;
DROP PROCEDURE IF EXISTS SetFavouriteTeam;
DROP PROCEDURE IF EXISTS GetViewerFavourite;
DROP PROCEDURE IF EXISTS CreateMatch;
DROP PROCEDURE IF EXISTS CreateGame;

DELIMITER //
CREATE PROCEDURE GetAllTeams()
BEGIN
    SELECT 
        TeamID AS team_id,
        TeamName AS team_name,
        RegionName AS region_name
    FROM Team
    ORDER BY TeamID;
END //

CREATE PROCEDURE GetTeamsByRegion(IN p_region VARCHAR(100))
BEGIN
    SELECT
        TeamID AS team_id,
        TeamName AS team_name,
        RegionName AS region_name
    FROM Team
    WHERE Team.RegionName = p_region
    ORDER BY TeamID;
END //

CREATE PROCEDURE GetPlayerCareerStats(IN p_player_id INT)
BEGIN
    SELECT
        COUNT(*)                       AS games,
        COALESCE(SUM(PPG.Goals), 0)    AS goals,
        COALESCE(SUM(PPG.Assists), 0)  AS assists,
        COALESCE(SUM(PPG.Saves), 0)    AS saves,
        COALESCE(SUM(PPG.Shots), 0)    AS shots,
        COALESCE(SUM(PPG.Demos), 0)    AS demos,
        COALESCE(SUM(PPG.OTGoals), 0)  AS ot_goals,
        COALESCE(SUM(PPG.Score), 0)    AS score,
        ROUND( 100 * SUM(PPG.Goals) / NULLIF(SUM(PPG.Shots), 0), 1) AS shooting_pct,
        COALESCE(SUM(CASE
            WHEN PPG.TeamID = SM.Team1ID AND G.Team1Score > G.Team2Score THEN 1
            WHEN PPG.TeamID = SM.Team2ID AND G.Team2Score > G.Team1Score THEN 1
            ELSE 0
        END), 0)                       AS wins,
        COALESCE(SUM(CASE
            WHEN PPG.TeamID = SM.Team1ID AND G.Team1Score < G.Team2Score THEN 1
            WHEN PPG.TeamID = SM.Team2ID AND G.Team2Score < G.Team1Score THEN 1
            ELSE 0
        END), 0)                       AS losses
    FROM PlayerPlaysGame PPG
    JOIN Game G
        ON  G.TournamentID = PPG.TournamentID
        AND G.MatchID      = PPG.MatchID
        AND G.GameID       = PPG.GameID
    JOIN SeriesMatch SM
        ON  SM.TournamentID = G.TournamentID
        AND SM.MatchID      = G.MatchID
    WHERE PPG.PlayerID = p_player_id;
END //

CREATE PROCEDURE GetPlayer(IN p_player_id INT)
BEGIN
    SELECT
        P.PlayerID AS player_id,
        P.Username AS username,
        P.Name AS name,
        P.OriginCountry AS origin_country,
        TIMESTAMPDIFF(YEAR, P.DateOfBirth, CURDATE()) AS age,
        P.DateOfBirth AS date_of_birth,
        T.TeamID   AS current_team_id,
        T.TeamName AS current_team_name
    FROM Player P
    LEFT JOIN PlayerPlaysForTeam PPT
        ON PPT.PlayerID = P.PlayerID AND PPT.EndDate IS NULL
    LEFT JOIN Team T
        ON T.TeamID = PPT.TeamID
    WHERE P.PlayerID = p_player_id;
END //

CREATE PROCEDURE GetPlayerTeamHistory(IN p_player_id INT)
BEGIN
    SELECT 
        T.TeamID AS team_id,
        T.TeamName AS team_name,
        PPT.Role AS role,
        PPT.StartDate AS start_date,
        PPT.EndDate AS end_date
    FROM PlayerPlaysForTeam PPT
    JOIN Team T
        ON T.TeamID = PPT.TeamID
    WHERE PPT.PlayerID = p_player_id
    ORDER BY start_date DESC;
END // 

CREATE PROCEDURE GetTournaments()
BEGIN
    SELECT 
        TournamentID AS tournament_id,
        Type AS type,
        SeasonID AS season_id,
        SplitNum AS split_num,
        RegionName AS region_name,
        Name AS name,
        Location AS location,
        StartDate AS start_date, 
        EndDate AS end_date
    FROM TournamentInfo
    ORDER BY StartDate DESC;
END //

CREATE PROCEDURE GetTournament(IN p_tournament_id INT)
BEGIN
    SELECT 
        TournamentID AS tournament_id,
        Type AS type,
        SeasonID AS season_id,
        SplitNum AS split_num,
        RegionName AS region_name,
        Name AS name,
        Location AS location,
        StartDate AS start_date, 
        EndDate AS end_date
    FROM TournamentInfo
    WHERE TournamentID = p_tournament_id;
END //

CREATE PROCEDURE GetTournamentStandings(IN p_tournament_id INT)
BEGIN
    SELECT 
        Tm.TeamID AS team_id, 
        Tm.TeamName AS team_name, 
        Tm.RegionName AS region_name,
        TPT.Seed AS seed, 
        TPT.Placement AS placement, 
        TPT.Points AS points
    FROM TeamParticipatesInTournament TPT
    JOIN Team Tm ON Tm.TeamID = TPT.TeamID
    WHERE TPT.TournamentID = p_tournament_id
    ORDER BY TPT.Placement IS NULL, TPT.Placement, TPT.Seed;
END //

CREATE PROCEDURE GetRegions()
BEGIN 
    SELECT 
        RegionName AS region_name
    FROM Region
    ORDER BY RegionName ASC;
END //

CREATE PROCEDURE GetTournamentMatches(IN p_tournament_id INT)
BEGIN
    SELECT
        TournamentID AS tournament_id,
        TournamentName AS tournament_name,
        MatchID AS match_id,
        Team1ID as team1_id,
        Team1Name AS team1_name,
        Team2ID as team2_id,
        Team2Name AS team2_name,
        Team1Score AS team1_score,
        Team2Score AS team2_score,
        BestOf AS best_of,
        RoundNum AS round,
        BracketSlot AS bracket_slot,
        MatchDate AS date
    FROM MatchSummary
    WHERE TournamentID = p_tournament_id
    ORDER BY RoundNum, BracketSlot;
END //

CREATE PROCEDURE GetRecentMatches()
BEGIN
    SELECT
        TournamentID AS tournament_id,
        TournamentName AS tournament_name,
        MatchID AS match_id,
        Team1ID as team1_id,
        Team1Name AS team1_name,
        Team2ID as team2_id,
        Team2Name AS team2_name,
        Team1Score AS team1_score,
        Team2Score AS team2_score,
        BestOf AS best_of,
        RoundNum AS round,
        BracketSlot AS bracket_slot,
        MatchDate AS date
    FROM MatchSummary
    ORDER BY MatchDate DESC
    LIMIT 5;
END //

CREATE PROCEDURE GetTeamRecord(IN p_team_id INT)
BEGIN
    SELECT
        COALESCE(SUM(CASE
            WHEN Team1ID = p_team_id AND Team1Score > Team2Score THEN 1
            WHEN Team2ID = p_team_id AND Team2Score > Team1Score THEN 1
            ELSE 0 END), 0) AS match_wins,
        COALESCE(SUM(CASE
            WHEN Team1ID = p_team_id AND Team1Score < Team2Score THEN 1
            WHEN Team2ID = p_team_id AND Team2Score < Team1Score THEN 1
            ELSE 0 END), 0) AS match_losses
    FROM SeriesMatch
    WHERE Team1ID = p_team_id OR Team2ID = p_team_id;
END //

CREATE PROCEDURE GetTeam(IN p_team_id INT)
BEGIN
    SELECT
        TeamID      AS team_id,
        TeamName    AS team_name,
        RegionName  AS region_name
    FROM Team
    WHERE TeamID = p_team_id;
END //

CREATE PROCEDURE GetTeamRoster(IN p_team_id INT)
BEGIN
    SELECT
        P.PlayerID        AS player_id,
        Username        AS username,
        Name            AS name,
        OriginCountry   AS origin_country,
        Role            AS role,
        StartDate       AS start_date,
        EndDate         AS end_date
    FROM PlayerPlaysForTeam PPT
    JOIN Player P 
        ON PPT.PlayerID = P.PlayerID
    WHERE PPT.EndDate IS NULL AND PPT.TeamID = p_team_id;
END //

CREATE PROCEDURE GetTeamMatches(IN p_team_id INT)
BEGIN
    SELECT
        TournamentID AS tournament_id,
        TournamentName AS tournament_name,
        MatchID AS match_id,
        Team1ID as team1_id,
        Team1Name AS team1_name,
        Team2ID as team2_id,
        Team2Name AS team2_name,
        Team1Score AS team1_score,
        Team2Score AS team2_score,
        BestOf AS best_of,
        RoundNum AS round,
        BracketSlot AS bracket_slot,
        MatchDate AS date
    FROM MatchSummary
    WHERE Team1ID = p_team_id OR Team2ID = p_team_id
    ORDER BY MatchDate DESC;
END //

CREATE PROCEDURE GetLeaderboard(IN p_stat VARCHAR(20), IN p_region VARCHAR(100))
BEGIN
    SELECT 
        P.PlayerID AS player_id,
        P.Username AS username, 
        T.TeamName AS team_name,
        COUNT(*) AS games,
        SUM(CASE p_stat
            WHEN 'goals'   THEN PPG.Goals
            WHEN 'assists' THEN PPG.Assists
            WHEN 'saves'   THEN PPG.Saves
            WHEN 'score'   THEN PPG.Score
            WHEN 'demos'   THEN PPG.Demos
        END) AS value
    FROM PlayerPlaysGame PPG
    JOIN Player P 
        ON P.PlayerID = PPG.PlayerID
    LEFT JOIN PlayerPlaysForTeam PPT 
        ON PPT.PlayerID = P.PlayerID AND PPT.EndDate IS NULL
    LEFT JOIN Team T 
        ON T.TeamID = PPT.TeamID
    WHERE p_region = 'ALL' OR T.RegionName = p_region
    GROUP BY P.PlayerID, P.Username, T.TeamName
    ORDER BY value DESC, games ASC
    LIMIT 20;
END //

CREATE PROCEDURE GetRatingLeaderboard(IN p_region VARCHAR(100))
BEGIN
    WITH PerGame AS (
        SELECT PPG.PlayerID,
               PPG.Score / NULLIF(SUM(PPG.Score) OVER (
                   PARTITION BY PPG.TournamentID, PPG.MatchID, PPG.GameID, PPG.TeamID), 0) AS Share,
               CASE WHEN (PPG.TeamID = SM.Team1ID AND G.Team1Score > G.Team2Score)
                      OR (PPG.TeamID = SM.Team2ID AND G.Team2Score > G.Team1Score)
                    THEN 1 ELSE 0 END AS Won
        FROM PlayerPlaysGame PPG
        JOIN Game G ON G.TournamentID = PPG.TournamentID AND G.MatchID = PPG.MatchID AND G.GameID = PPG.GameID
        JOIN SeriesMatch SM ON SM.TournamentID = G.TournamentID AND SM.MatchID = G.MatchID
    )
    SELECT P.PlayerID AS player_id, P.Username AS username, T.TeamName AS team_name,
           COUNT(*) AS games,
           ROUND(100 * AVG(PG.Share) + 10 * AVG(PG.Won), 1) AS value
    FROM PerGame PG
    JOIN Player P ON P.PlayerID = PG.PlayerID
    LEFT JOIN PlayerPlaysForTeam PPT ON PPT.PlayerID = P.PlayerID AND PPT.EndDate IS NULL
    LEFT JOIN Team T ON T.TeamID = PPT.TeamID
    WHERE p_region = 'ALL' OR T.RegionName = p_region
    GROUP BY P.PlayerID, P.Username, T.TeamName
    HAVING COUNT(*) >= 10
    ORDER BY value DESC
    LIMIT 20;
END //

CREATE PROCEDURE GetMatch(IN p_tournament_id INT, IN p_match_id INT)
BEGIN
    SELECT 
        TournamentID AS tournament_id,
        TournamentName AS tournament_name,
        MatchID AS match_id,
        Team1ID AS team1_id,
        Team1Name AS team1_name, 
        Team2ID AS team2_id, 
        Team2Name AS team2_name,
        Team1Score AS team1_score, 
        Team2Score AS team2_score, 
        BestOf AS best_of,
        RoundNum AS round, 
        BracketSlot AS bracket_slot, 
        MatchDate AS date
    FROM MatchSummary
    WHERE TournamentID = p_tournament_id AND MatchID = p_match_id;
END //

CREATE PROCEDURE GetMatchGames(IN p_tournament_id INT, IN p_match_id INT)
BEGIN
    SELECT 
        GameID AS game_id, 
        Date AS date, 
        Team1Score AS team1_score, 
        Team2Score AS team2_score
    FROM Game
    WHERE TournamentID = p_tournament_id AND MatchID = p_match_id
    ORDER BY GameID;
END //

CREATE PROCEDURE GetMatchPlayerStats(IN p_tournament_id INT, IN p_match_id INT)
BEGIN
    SELECT 
        P.PlayerID AS player_id, 
        P.Username AS username,
        T.TeamID AS team_id, 
        T.TeamName AS team_name,
        COUNT(*) AS games,
        SUM(PPG.Goals) AS goals, SUM(PPG.Assists) AS assists, SUM(PPG.Saves) AS saves,
        SUM(PPG.Shots) AS shots, SUM(PPG.Demos) AS demos, SUM(PPG.Score) AS score,
        SUM(PPG.OTGoals) AS ot_goals
    FROM PlayerPlaysGame PPG
    JOIN Player P ON P.PlayerID = PPG.PlayerID
    JOIN Team T ON T.TeamID = PPG.TeamID
    WHERE PPG.TournamentID = p_tournament_id AND PPG.MatchID = p_match_id
    GROUP BY P.PlayerID, P.Username, T.TeamID, T.TeamName
    ORDER BY T.TeamID, score DESC;
END //

CREATE PROCEDURE GetHeadToHead(IN p_team_a INT, IN p_team_b INT)
BEGIN
    SELECT 
        TournamentID AS tournament_id,
        TournamentName AS tournament_name,
        MatchID AS match_id,
        Team1ID AS team1_id, 
        Team1Name AS team1_name, 
        Team2ID AS team2_id, 
        Team2Name AS team2_name,
        Team1Score AS team1_score,
        Team2Score AS team2_score, 
        BestOf AS best_of,
        RoundNum AS round, 
        BracketSlot AS bracket_slot, 
        MatchDate AS date
    FROM MatchSummary
    WHERE (Team1ID = p_team_a AND Team2ID = p_team_b)
       OR (Team1ID = p_team_b AND Team2ID = p_team_a)
    ORDER BY MatchDate DESC;
END //

CREATE PROCEDURE GetHeadToHeadRecord(IN p_team_a INT, IN p_team_b INT)
BEGIN
    SELECT
        COALESCE(SUM(CASE WHEN (Team1ID = p_team_a AND Team1Score > Team2Score)
                            OR (Team2ID = p_team_a AND Team2Score > Team1Score) THEN 1 ELSE 0 END), 0) AS a_wins,
        COALESCE(SUM(CASE WHEN (Team1ID = p_team_b AND Team1Score > Team2Score)
                            OR (Team2ID = p_team_b AND Team2Score > Team1Score) THEN 1 ELSE 0 END), 0) AS b_wins
    FROM SeriesMatch
    WHERE (Team1ID = p_team_a AND Team2ID = p_team_b) OR (Team1ID = p_team_b AND Team2ID = p_team_a);
END //

CREATE PROCEDURE SearchTeamsAndPlayers(IN p_text VARCHAR(100))
BEGIN
    SELECT 
        'Team' AS kind, 
        TeamID AS id, 
        TeamName AS name, 
        RegionName AS detail
    FROM Team
    WHERE TeamName LIKE CONCAT('%', p_text, '%')
    UNION ALL
    SELECT 
        'Player', 
        PlayerID, 
        Username, 
        COALESCE(OriginCountry, '')
    FROM Player
    WHERE Username LIKE CONCAT('%', p_text, '%') OR Name LIKE CONCAT('%', p_text, '%')
    ORDER BY kind DESC, name
    LIMIT 20;
END //

-- login procedure
CREATE PROCEDURE GetUserForLogin(IN p_role VARCHAR(10), IN p_username VARCHAR(25))
BEGIN
    IF p_role = 'admin' THEN
        SELECT 
            UserID AS user_id,
            Username AS username,
            Password AS password_hash
        FROM Admin
        WHERE Username = p_username;
    ELSE
        SELECT
            UserID AS user_id,
            Username AS username,
            Password as password_hash
        FROM Viewer
        WHERE Username = p_username;
    END IF;
END // 

-- viewer procedures
CREATE PROCEDURE RegisterViewer(IN p_username VARCHAR(25), IN p_email VARCHAR(100), IN p_password_hash VARCHAR(255))
BEGIN
    INSERT INTO Viewer(Username, Email, Password)
    VALUES (p_username, p_email, p_password_hash);
    SELECT LAST_INSERT_ID() AS user_id; -- returns the AUTO_INCREMENT ID MySQL just assigned
END //

CREATE PROCEDURE FollowTeam(IN p_user_id INT, IN p_team_id INT)
BEGIN
    INSERT INTO ViewerFollowsTeam(UserID, TeamID)
    VALUES (p_user_id, p_team_id);
END //

CREATE PROCEDURE UnfollowTeam(IN p_user_id INT, IN p_team_id INT)
BEGIN
    DELETE FROM ViewerFollowsTeam
    WHERE UserID = p_user_id AND TeamID = p_team_id;
END //

CREATE PROCEDURE GetViewerTeams(IN p_user_id INT)
BEGIN
    SELECT 
        VFT.TeamID AS team_id,
        T.TeamName AS team_name,
        T.RegionName AS region_name
    FROM ViewerFollowsTeam VFT
    JOIN Team T ON VFT.TeamID = T.TeamID
    WHERE VFT.UserID = p_user_id;
END // 

-- admin procedures
CREATE PROCEDURE CreateMatch(IN p_tournament_id INT, IN p_team1_id INT, IN p_team2_id INT, IN p_best_of INT)
BEGIN
    DECLARE v_match_id INT; -- local variable in the procedure

    SELECT 
        COALESCE(MAX(MatchID), 0) + 1 INTO v_match_id -- v_match_id = next MatchID. 1 if none exist for that tournament
    FROM SeriesMatch
    WHERE TournamentID = p_tournament_id;

    INSERT INTO SeriesMatch(TournamentID, MatchID, Team1ID, Team2ID, BestOf)
    VALUES (p_tournament_id, v_match_id, p_team1_id, p_team2_id, p_best_of);
    -- team1score/team2score aren't listed so they'll default to 0.

    SELECT 
        v_match_id AS match_id; -- return the new ID
END //

CREATE PROCEDURE CreateGame(IN p_tournament_id INT, IN p_match_id INT, IN p_team1_score INT, IN p_team2_score INT, IN p_date DATE)
BEGIN
    DECLARE v_game_id INT;

    SELECT
        COALESCE(MAX(GameID), 0) + 1 INTO v_game_id
    FROM Game G
    WHERE TournamentID = p_tournament_id AND MatchID = p_match_id;

    INSERT INTO Game(TournamentID, MatchID, GameID, Team1Score, Team2Score, Date)
    VALUES (p_tournament_id, p_match_id, v_game_id, p_team1_score, p_team2_score, p_date);

    UPDATE SeriesMatch SM
    SET 
        SM.Team1Score = (SELECT COUNT(*) FROM Game G WHERE G.TournamentID = p_tournament_id 
                                        AND G.MatchID = p_match_id AND G.Team1Score > G.Team2Score),
        SM.Team2Score = (SELECT COUNT(*) FROM Game G WHERE G.TournamentID = p_tournament_id 
                                        AND G.MatchID = p_match_id AND G.Team2Score > G.Team1Score)
    WHERE SM.TournamentID = p_tournament_id AND SM.MatchID = p_match_id;

    SELECT
        v_game_id AS game_id;
END //
CREATE PROCEDURE SetFavouriteTeam(IN p_user_id INT, IN p_team_id INT)
BEGIN
    UPDATE Viewer SET FavouriteTeamID = p_team_id WHERE UserID = p_user_id;
END //

CREATE PROCEDURE GetViewerFavourite(IN p_user_id INT)
BEGIN
    SELECT FavouriteTeamID AS favourite_team_id FROM Viewer WHERE UserID = p_user_id;
END //

DELIMITER ;
