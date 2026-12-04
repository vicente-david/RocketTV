from django.db import connection          # Django's link to MySQL (settings.py configures it)
from django.http import JsonResponse      # turns Python data into a JSON response

from decimal import Decimal

def rows_as_dicts(cursor):
    # cursor.description describes each column of the result
    # col[0] is its name, which is the AS name from the procedures
    columns = [col[0] for col in cursor.description]
    results = []
    for row in cursor.fetchall():
        # mysql returns SUM results as Decimal numbers, which would
        # appear in the JSON as text. convert them to numbers
        values = [float(v) if isinstance(v, Decimal) else v for v in row]
        # zip pairs each column name with its value: ("Goals", 3), ("Wins", 3), etc
        results.append(dict(zip(columns, values)))
    return results

def call(procedure, params=()):
    with connection.cursor() as cursor:
        cursor.callproc(procedure, params)
        return rows_as_dicts(cursor)

def health(request):                      # a "view": takes the request, returns a response
    with connection.cursor() as cursor:   # open a cursor = a handle for running SQL
        cursor.execute("SELECT VERSION()")      # send SQL to MySQL
        version = cursor.fetchone()[0]          # get one row; [0] = its first column
    return JsonResponse({"status": "ok", "mysql_version": version})

def team(request):
    return JsonResponse({"teams": call("GetAllTeams")})

def teams_by_region(request, region):
    return JsonResponse({"teams": call("GetTeamsByRegion", [region])})

def player(request, player_id):
    details = call("GetPlayer", [player_id])
    if not details:
        return JsonResponse({"error": "Player not found."}, status=404)
    return JsonResponse({
        "player": details[0],
        "totals": call("GetPlayerCareerStats", [player_id])[0],
        "teams":  call("GetPlayerTeamHistory", [player_id]),
    })

def tournaments(request):
    return JsonResponse({"tournaments": call("GetTournaments")})

def tournament(request, tournament_id):
    info = call("GetTournament", [tournament_id])
    if not info:
        return JsonResponse({"error": "Tournament not found."}, status = 404)
    return JsonResponse({
        "tournament": info[0],
        "standings": call("GetTournamentStandings", [tournament_id]),
        "matches": call("GetTournamentMatches", [tournament_id]),
    })

def regions(request):
    info = [region["region_name"] for region in call("GetRegions")]
    return JsonResponse({"regions": info})

def recent_matches(request):
    return JsonResponse({"matches": call("GetRecentMatches")})

def team_by_id(request, team_id):
    info = call("GetTeam", [team_id])
    if not info:
        return JsonResponse({"error": "Team not found."}, status = 404)
    return JsonResponse({
        "team": info[0],
        "roster": call("GetTeamRoster", [team_id]),
        "record": call("GetTeamRecord", [team_id])[0],
        "matches": call("GetTeamMatches", [team_id]),
    })

LEADERBOARD_STATS = {"goals", "assists", "saves", "score", "demos", "rating"}
def leaderboard(request, stat, region):
    if stat not in LEADERBOARD_STATS:
        return JsonResponse({"error": "Unknown stat."}, status = 404)
    if stat == "rating":
        rows = call("GetRatingLeaderboard", [region])
    else:
        rows = call("GetLeaderboard", [stat, region])
    return JsonResponse({"rows": rows})

def match(request, tournament_id, match_id):
    info = call("GetMatch", [tournament_id, match_id])
    if not info:
        return JsonResponse({"error": "Match not found."}, status = 404)
    return JsonResponse({
        "match": info[0],
        "games": call("GetMatchGames", [tournament_id, match_id]),
        "player_stats": call("GetMatchPlayerStats", [tournament_id, match_id]),
    })

def head_to_head(request, team_a_id, team_b_id):
    team_a_info = call("GetTeam", [team_a_id])
    team_b_info = call("GetTeam", [team_b_id])
    if not team_a_info or not team_b_info:
        return JsonResponse({"error": "Team not found."}, status = 404)

    record = call("GetHeadToHeadRecord", [team_a_id, team_b_id])[0]
    return JsonResponse({
        "team_a": team_a_info[0],
        "team_b": team_b_info[0],
        "a_wins": record["a_wins"],
        "b_wins": record["b_wins"],
        "matches": call("GetHeadToHead", [team_a_id, team_b_id]),
    })

def search(request):
    text = request.GET.get("q", "").strip()
    if not text:
        return JsonResponse({"results": []})
    result = call("SearchTeamsAndPlayers", [text])
    return JsonResponse({"results": result})