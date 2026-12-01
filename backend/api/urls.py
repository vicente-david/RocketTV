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
]
