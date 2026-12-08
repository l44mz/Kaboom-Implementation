# Kaboom!

**Sparky is a little desk robot that keeps you focused.** Start a focus session in the app, and Sparky watches with its camera. When you look away, close your eyes or leave your desk, its face changes and the app shows it live. Stay focused and you earn coins to buy Sparky new looks in the shop. Lose focus too often and Sparky goes **KABOOM**.

Holberton School portfolio project by Shahd, Gheed, Lama and Noura.

**Live:** https://kaboom-implementation-production.up.railway.app (the web app and the API, deployed on Railway).

<!-- Add here once available: demo video, screenshots. -->

## How it works

```text
 ┌──────────────┐   focus states    ┌──────────────┐   session, coins   ┌──────────────┐
 │    Robot     │ ────────────────► │   Backend    │ ◄────────────────► │     App      │
 │ Raspberry Pi │ ◄──────────────── │ Spring Boot  │                    │   Flutter    │
 │ camera + CV  │  active session   │   + MySQL    │                    │ mobile + web │
 └──────────────┘                   └──────────────┘                    └──────────────┘
```

1. The first time, the **robot** shows a 6-digit code on its screen and the user types it in the **app** (Connect Robot). The robot is then paired with that account.
2. The user chooses the robot or the phone camera, and starts a session in the app.
3. The **robot** sees the active session, then watches the user with MediaPipe (face, eyes, head pose) and decides **Focused**, **Distracted** or **Away**. Its screen shows Sparky's matching face.
4. It sends each state (and a heartbeat) to the **backend** over a WebSocket (STOMP), or over HTTP when the socket is down. The backend keeps the time in each state.
5. The **app** shows the state, the timer and Sparky's face. At the end, the backend awards coins for the focused time and the app shows the summary.

Without the robot, the phone camera does the same job: the app watches the user's face itself and shows Sparky on the phone.

## Features

- Sign up, log in, log out (JWT with refresh tokens); edit profile and change password
- English and Arabic
- Robot pairing with a 6-digit code shown on Sparky's screen
- Focus sessions: choose 10 to 60 minutes, start, pause, resume, end early. A session can't start until the user picks the robot or the phone camera
- Live focus state: Focused, Distracted, Away
- Phone camera mode: the front camera in the Android and iOS app (ML Kit), or the browser camera on the website (MediaPipe). The timer starts only once the camera sees the user's face
- KABOOM: going away twice (or getting distracted four times) in a session starts a 3-second countdown on the app and the robot. Back in focus in time saves Sparky; otherwise Sparky explodes, the session ends, and the coins earned so far still count
- Coins: 1 per focused minute, up to 30 per session; session summary and history (day, week, month)
- Shop: buy designs for Sparky (the "By Holberton" collection) and equip them. A design with a picture becomes Sparky's whole face
- Admin dashboard: overview (total users, sessions today, robots online, store products) and products (add with a picture, edit, show or hide, delete; a product someone bought can only be hidden)
- Session notifications with the timer
- Animations: confetti, coin shine, purchase celebration

## Tech stack

| Part | Technology |
|---|---|
| App | Flutter (Dart), GetX, go_router, Dio, Lottie, camera + Google ML Kit face detection (phone), MediaPipe (web) |
| Backend | Java 21, Spring Boot 4, Spring Security (JWT), Spring Data JPA, WebSocket (STOMP), springdoc OpenAPI |
| Database | MySQL 8 |
| Robot | Python 3.11+ (3.12 on the Pi), OpenCV, MediaPipe, Pillow, Raspberry Pi 4 with a camera and a 3.5-inch 480x320 screen |
| Planning and CI | Trello, GitHub pull requests, GitHub Actions (all three test suites on every push and PR) |

## Repository layout

```text
backend/    Spring Boot API
frontend/   Flutter app
robot/      Python program for the Raspberry Pi (computer vision and robot face)
docs/       sprint reviews and retrospectives, QA test plan and reports
Dockerfile  builds one image with the backend and the web app (Railway)
docker-compose.yml  local MySQL
```

## Run it locally

### 1. Database and backend

Needs Docker and Java 21.

```bash
# start MySQL (set any password)
MYSQL_ROOT_PASSWORD=change-me docker compose up -d

# start the API
cd backend
DB_PASSWORD=change-me ./mvnw spring-boot:run
```

The API runs on `http://localhost:8080/api/v1`. Swagger UI: `http://localhost:8080/swagger-ui/index.html`.

Settings come from environment variables: `DB_URL`, `DB_USERNAME`, `DB_PASSWORD`, `PORT`, `JWT_SECRET`. To create an admin account at start-up, also set `KABOOM_ADMIN_EMAIL` and `KABOOM_ADMIN_PASSWORD`.

### 2. App

Needs Flutter.

```bash
cd frontend
flutter pub get
flutter run --dart-define=API_BASE_URL=http://localhost:8080/api/v1
```

On a phone, use your computer's IP address instead of `localhost`.

### 3. Robot

See [robot/README.md](robot/README.md) for the full setup on a laptop or a Raspberry Pi. In short:

```bash
cd robot
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
python -m kaboom_robot.vision.download_model
cp config.example.yaml config.yaml   # set api.base_url
python -m kaboom_robot.main
```

The first time, the robot shows a pairing code: type it in the app (Account, Connect Robot).

## Deployment

Kaboom runs on [Railway](https://kaboom-implementation-production.up.railway.app), in one project with two services:

- **Kaboom-Implementation**: built from the `Dockerfile` on `master`. One server for the web app (`/`), the API (`/api/v1`) and live updates (`/ws`).
- **MySQL**: the database, with its own volume. The backend finds it through `DB_URL`, `DB_USERNAME` and `DB_PASSWORD`, which point to Railway's MySQL variables.

Other variables: `JWT_SECRET`, `KABOOM_ADMIN_EMAIL`, `KABOOM_ADMIN_PASSWORD` and `SERVER_FORWARD_HEADERS_STRATEGY=framework` (the last one is also in `application.properties`).

To release: merge `develop` into `master` with a pull request, then in Railway open the service, **Settings**, **Check for updates**, **Update**, **Yes**. Railway does not deploy by itself, because its GitHub app has no access to this repository.

The Android app talks to the same server: build it with `--dart-define=API_BASE_URL=https://kaboom-implementation-production.up.railway.app/api/v1`.

## Tests

```bash
cd backend && ./mvnw test          # backend unit and integration tests
cd frontend && flutter test        # app widget and logic tests
cd robot && pytest                 # computer vision state machine
```

## Project management

- **Sprint planning, reviews and retrospectives:** [docs/sprints](docs/sprints)
- **QA test plan and reports:** [docs/qa](docs/qa)
- **Trello:** one board per sprint, linked from [docs/sprints/README.md](docs/sprints/README.md)

We work on feature branches and merge into `develop` through pull requests. `develop` is released to `master`.

## Team

| Name | Role |
|---|---|
| Shahd | Project Manager, Flutter, robot computer vision |
| Noura | Source Control Manager, backend |
| Lama | Quality Assurance, backend |
| Gheed | Flutter, robot hardware |
