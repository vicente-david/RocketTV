from django.urls import path

from . import views

urlpatterns = [
    path("health/", views.health),
    path("team/", views.team),
    path("teams/region/<str:region>/", views.teams_by_region),
    path("players/<int:player_id>/", views.player),
    path("tournaments/", views.tournaments),
    path("tournaments/<int:tournament_id>/", views.tournament),
    path("regions/", views.regions),
    path("matches/recent/", views.recent_matches),
    path("teams/<int:team_id>/", views.team_by_id),
    path("leaderboard/<str:stat>/<str:region>/", views.leaderboard),
    path("matches/<int:tournament_id>/<int:match_id>/", views.match),
    path("head-to-head/<int:team_a_id>/<int:team_b_id>/", views.head_to_head),
    path("search/", views.search),
    path("auth/login/", views.login),
    path("auth/register/", views.register),
    path("auth/logout/", views.logout),
    path("auth/me/", views.me),
    path("teams/<int:team_id>/follow/", views.follow_team),
    path("teams/<int:team_id>/unfollow/", views.unfollow_team),
    path("me/teams/", views.my_teams),
    path("tournaments/<int:tournament_id>/matches/", views.create_match),
    path("matches/<int:tournament_id>/<int:match_id>/games/", views.create_game),
    path("me/favourite/", views.set_favourite),
]
