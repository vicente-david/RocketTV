# Rocket.TV
Github Link: https://github.com/vicente-david/RocketTV.git

Rocket.TV is a mobile friendly web application for Rocket League esports results (CPSC 471, Group 16). It stores seasons, splits, Opens, Majors and Worlds, matches and games, teams, players and per game player statistics in a MySQL database. Guests browse read only. Viewers register, follow teams and pick a favourite team. Admins add matches and games.

| Part     | Tech                    | Where                          |
|----------|-------------------------|--------------------------------|
| Frontend | React (Vite)            | http://localhost:5173          |
| Backend  | Django                  | http://localhost:8000          |
| Database | MySQL 8.4               | `localhost:3307`               |

Everything runs in Docker. You do not need Python, Node or MySQL installed.

## 1. Prerequisites
- [Docker Desktop](https://www.docker.com/products/docker-desktop/), installed and running (wait for "Engine running").

## 2. Run the app

```bash
git clone https://github.com/vicente-david/RocketTV.git
cd RocketTV
docker compose up --build
```

Open http://localhost:5173. The first start creates the database and loads the schema, the sample data and the stored procedures. After that, `docker compose up` starts the app and `Ctrl+C` stops it.

## 3. Test accounts

| Role   | Username | Password        | How to log in                    |
|--------|----------|-----------------|----------------------------------|
| Admin  | `admin1` | `abcdefghi`     | Log in page, choose the Admin tab |
| Admin  | `admin2` | `jklmnopqrst`   | Log in page, choose the Admin tab |
| Viewer | `TheBestPLAYER267` | `rocketleague420` | Log in page, Viewer tab |
| Viewer | `OvrB4ItStrtd` | `PASSWORD123` | Log in page, Viewer tab |

Anyone can also create a Viewer account with "Create an account". Admin accounts cannot be created in the app; they come from `db/seed.sql`. Passwords are stored hashed (PBKDF2-SHA256).

## 4. What you can do
- **Guest (no login):** browse tournaments (with brackets and standings), matches, teams (record, roster), players (career stats and history), leaderboards, compare two teams, and search.
- **Viewer:** everything a Guest can do, plus follow and unfollow teams, set one favourite team with the star beside a team name, see followed teams on the account page, and log out.
- **Admin:** a dashboard to add a match (tournament, two teams, best of 5 or 7) and to add a game to a match (scores and date). The series score updates from the games, and a series closes once a team has the wins needed.

**More information regarding how to use the system can be found on the final report *User Guide* section**

## 5. Project layout

```
docker-compose.yml     db + backend + frontend services
db/
  schema.sql           the tables
  seed.sql             the sample data
  procedures.sql       the views and the 32 stored procedures
  queries.sql          the example queries (NOT loaded automatically, running it WILL change data)
backend/
  config/              Django settings and root URLs
  api/
    views.py, urls.py  API endpoints under /api/ (each view calls a stored procedure)
frontend/
  src/App.jsx          React entry page and header
  src/pages/           one file per page
  src/auth.jsx         login state and follow / favourite actions
  vite.config.js       sends /api requests to Django
```

## 6. Changing the database

The SQL files in `db/` only run on an empty database volume. After editing `schema.sql`, `seed.sql` or `procedures.sql`:

1. `docker compose down -v` (stops the containers and deletes the database volume).
2. `docker compose up --build` (restarts and reloads everything).
3. Commit the SQL files. Anyone who pulls them repeats step 1 and 2.

To reload only the procedures without losing data:

```bash
docker compose exec -T db mysql -uroot -proot_dev_pw rockettv < db/procedures.sql
```

To export the database:

```bash
docker compose exec db mysqldump -uroot -proot_dev_pw rockettv > rockettv_dump.sql
```

The three SQL files load automatically on a fresh database because of these lines in `docker-compose.yml`:

```
- ./db/schema.sql:/docker-entrypoint-initdb.d/01_schema.sql
- ./db/seed.sql:/docker-entrypoint-initdb.d/02_seed.sql
- ./db/procedures.sql:/docker-entrypoint-initdb.d/03_procedures.sql
```
