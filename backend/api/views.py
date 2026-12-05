import json
from django.contrib.auth.hashers import make_password, check_password
from django.db import IntegrityError
from django.views.decorators.csrf import csrf_exempt
from django.views.decorators.http import require_POST

from django.db import connection          # Django's link to MySQL (settings.py configures it)
from django.http import JsonResponse      # turns Python data into a JSON response

from decimal import Decimal

def rows_as_dicts(cursor):
    # cursor.description describes each column of the result
    # col[0] is its name, which is the AS name from the procedures
    if cursor.description is None: # procedure returned no result (insert/delete calls)
        return []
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

def read_json(request):
    try:
        return json.loads(request.body or "{}")
    except json.JSONDecodeError:
        return {}

def current_user(request):
    if "user_id" not in request.session:
        return None
    user = {"user_id": request.session["user_id"],
            "username": request.session["username"],
            "role": request.session["role"]}
    if user["role"] == "viewer":
        rows = call("GetViewerFavourite", [user["user_id"]])
        user["favourite_team_id"] = rows[0]["favourite_team_id"] if rows else None
    return user

def start_session(request, user_id, username, role):
    request.session.cycle_key() # get a fresh session ID on every login
    request.session["user_id"] = user_id
    request.session["username"] = username
    request.session["role"] = role

@csrf_exempt # bypass Django's built in csrf protection
@require_POST # only runs if the request is a POST
def login(request):
    body = read_json(request)
    role = body.get("role", "viewer")

    if role not in ("viewer", "admin"):
        return JsonResponse({"error": "Unknown role."}, status = 400) # 400 = bad role
    
    rows = call("GetUserForLogin", [role, body.get("username", "")])
    if not rows or not check_password(body.get("password", ""), rows[0]["password_hash"]):
        return JsonResponse({"error": "Wrong username or password."}, status = 401) # 401 = login failed
    
    start_session(request, rows[0]["user_id"], rows[0]["username"], role)
    return JsonResponse({"user": current_user(request)})

@csrf_exempt
@require_POST
def register(request):
    body = read_json(request)
    username = body.get("username", "").strip()
    email = body.get("email", "").strip()
    password = body.get("password", "")

    if not username or len(username) > 25 or not email or len(password) < 8:
        return JsonResponse({"error": "Enter a username (max 25 characters), an email, and a password of at least 8 characters."}, status = 400) # 400 = bad input
    
    try:
        rows = call("RegisterViewer", [username, email, make_password(password)])
    except IntegrityError:
        return JsonResponse({"error": "That username or email is already taken."}, status = 409) # 409 = already taken
    
    start_session(request, rows[0]["user_id"], username, "viewer")
    return JsonResponse({"user": current_user(request)}, status = 201)

@csrf_exempt
@require_POST
def logout(request):
    request.session.flush()
    return JsonResponse({"user": None})

def me(request):
    return JsonResponse({"user": current_user(request)})

@csrf_exempt
@require_POST
def follow_team(request, team_id):
    user = current_user(request)
    if user is None:
        return JsonResponse({"error": "Log in to follow teams."}, status = 401)
    if user["role"] != "viewer":
        return JsonResponse({"error": "Only viewers can follow teams."}, status = 403) # 403 = logged in, but role can't do this
    if not call("GetTeam", [team_id]):
        return JsonResponse({"error": "Team not found."}, status = 404)
    try:
        call("FollowTeam", [user["user_id"], team_id])
    except IntegrityError:
        return JsonResponse({"error": "Already following this team."}, status = 409)
    return JsonResponse({"following": True}, status = 201)

@csrf_exempt
@require_POST
def unfollow_team(request, team_id):
    user = current_user(request)
    if user is None:
            return JsonResponse({"error": "Log in to unfollow teams."}, status = 401)
    if user["role"] != "viewer":
        return JsonResponse({"error": "Only viewers can unfollow teams."}, status = 403) # 403 = logged in, but role can't do this
    if not call("GetTeam", [team_id]):
        return JsonResponse({"error": "Team not found."}, status = 404)
    
    call("UnfollowTeam", [user["user_id"], team_id])
    return JsonResponse({"following": False}, status = 200)

def my_teams(request):
    user = current_user(request)
    if user is None:
        return JsonResponse({"error": "Log in to follow teams."}, status = 401)
    if user["role"] != "viewer":
        return JsonResponse({"error": "Only viewers can follow teams."}, status = 403) # 403 = logged in, but role can't do this
    return JsonResponse({"teams": call("GetViewerTeams", [user["user_id"]])})

@csrf_exempt
@require_POST
def create_match(request, tournament_id):
    user = current_user(request)
    if user is None:
        return JsonResponse({"error": "Log in to add matches."}, status = 401)
    if user["role"] != "admin":
        return JsonResponse({"error": "Only admins can add matches."}, status = 403)

    body = read_json(request)
    team1_id, team2_id, best_of = body.get("team1_id"), body.get("team2_id"), body.get("best_of")
    if team1_id == team2_id or best_of not in (5, 7):
        return JsonResponse({"error": "Pick two different teams and best of 5 or 7."}, status = 400)

    try:
        rows = call("CreateMatch", [tournament_id, team1_id, team2_id, best_of])
    except IntegrityError: # fk failed, tournament or team doesn't exist
        return JsonResponse({"error": "Tournament or team not found."}, status = 400)
    return JsonResponse({"match_id": rows[0]["match_id"]}, status = 201)

@csrf_exempt
@require_POST
def create_game(request, tournament_id, match_id):
    user = current_user(request)
    if user is None:
        return JsonResponse({"error": "Log in to add games."}, status = 401)
    if user["role"] != "admin":
        return JsonResponse({"error": "Only admins can add games."}, status = 403)

    body = read_json(request)
    team1_score, team2_score, date = body.get("team1_score"), body.get("team2_score"), body.get("date")
    if team1_score == team2_score:
        return JsonResponse({"error": "A game cannot end in a draw."}, status = 400)

    info = call("GetMatch", [tournament_id, match_id])
    if not info:
        return JsonResponse({"error": "Match not found"}, status = 404)
    team1_wins = info[0]["team1_score"]
    team2_wins = info[0]["team2_score"]
    best_of = info[0]["best_of"]

    wins_needed = (best_of // 2) + 1 # 4 for BO7 or 3 for BO5
    if team1_wins >= wins_needed or team2_wins >= wins_needed:
        return JsonResponse({"error": "This series is already decided"}, status = 400)

    try:
        rows = call("CreateGame", [tournament_id, match_id, team1_score, team2_score, date])
    except IntegrityError:
        return JsonResponse({"error": "Tournament or game not found."}, status = 400)
    return JsonResponse({"game_id": rows[0]["game_id"]}, status = 201)


@csrf_exempt
@require_POST
def set_favourite(request):
    user = current_user(request)
    if user is None:
        return JsonResponse({"error": "Log in to pick a favourite team."}, status = 401)
    if user["role"] != "viewer":
        return JsonResponse({"error": "Only viewers can pick a favourite team."}, status = 403)
    team_id = read_json(request).get("team_id")
    if team_id is not None:
        if not isinstance(team_id, int) or isinstance(team_id, bool):
            return JsonResponse({"error": "team_id must be a number or null."}, status = 400)
        if not call("GetTeam", [team_id]):
            return JsonResponse({"error": "Team not found."}, status = 404)
    call("SetFavouriteTeam", [user["user_id"], team_id])
    return JsonResponse({"favourite_team_id": team_id})
