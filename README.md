# Peta Kuliner

Mobile app project with a lightweight Go backend. A food/culinary places tracking app with list view, map view, search, and filter capabilities.

## Stack
- **Backend**: Go, Gin
- **Database**: PostgreSQL (dev via Podman)
- **Frontend**: Flutter
- **Migration Tool**: Goose

## Repo Structure
`
peta-kuliner/
├── backend/          # Go API
│   ├── cmd/api/
│   ├── internal/
│   ├── migrations/
│   └── .env
└── frontend/         # Flutter app
    └── lib/
`

## Quick Start

### 1. Backend Setup

#### Requirements
- Go (1.20+)
- Podman (or Docker) for PostgreSQL
- Goose (migration CLI)

#### Start PostgreSQL
Run a PostgreSQL container:
`powershell
podman run -d --name peta-kuliner-db 
  -e POSTGRES_USER=kuliner 
  -e POSTGRES_PASSWORD=kulinerpass 
  -e POSTGRES_DB=peta_kuliner 
  -p 55432:5432 
  docker.io/library/postgres:16-alpine
`

Check container status:
`powershell
podman ps
`

#### Configure Environment
Create .env file in ackend/:
`
DATABASE_URL=postgres://kuliner:kulinerpass@localhost:55432/peta_kuliner?sslmode=disable
PORT=8081
`

See ackend/.env.example for reference.

#### Run Migrations
Install Goose:
`powershell
go install github.com/pressly/goose/v3/cmd/goose@latest
`

Run migrations:
`powershell
cd backend
goose -dir .\migrations postgres "postgres://kuliner:kulinerpass@localhost:55432/peta_kuliner?sslmode=disable" up
`

#### Start Backend
`powershell
cd backend
go run .\cmd\api\main.go
`

Health check:
`
GET http://localhost:8081/health
`

---

### 2. Frontend Setup

#### Requirements
- Flutter SDK (3.16+)
- Android Studio / Xcode (for emulators)

#### Install Dependencies
`powershell
cd frontend
flutter pub get
`

#### Run Flutter App

**For Android Emulator:**
`powershell
cd frontend
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8081
`

**For iOS Simulator:**
`powershell
cd frontend
flutter run --dart-define=API_BASE_URL=http://localhost:8081
`

**For Physical Device:**
Find your LAN IP, then run:
`powershell
# Windows: ipconfig
# Look for IPv4 Address (e.g., 192.168.1.5)

flutter run --dart-define=API_BASE_URL=http://192.168.1.5:8081
`

**For Web (localhost):**
`powershell
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8081
`

#### Hot Reload
While app is running, press  in Flutter terminal for hot reload.

---

## Running Both Together (Complete Guide)

### Step 1: Start Database
`powershell
podman run -d --name peta-kuliner-db 
  -e POSTGRES_USER=kuliner 
  -e POSTGRES_PASSWORD=kulinerpass 
  -e POSTGRES_DB=peta_kuliner 
  -p 55432:5432 
  docker.io/library/postgres:16-alpine
`

### Step 2: Run Migrations & Start Backend
Open **Terminal 1**:
`powershell
cd D:\github_project\peta-kuliner\backend

# Run migrations
goose -dir .\migrations postgres "postgres://kuliner:kulinerpass@localhost:55432/peta_kuliner?sslmode=disable" up

# Start backend
go run .\cmd\api\main.go
`

You should see: Server running on port 8081

### Step 3: Start Frontend
Open **Terminal 2**:

**For Android Emulator:**
`powershell
cd D:\github_project\peta-kuliner\frontend
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8081
`

**For Physical Device:**
`powershell
# Get your IP first
ipconfig

# Then run (replace with your IP)
flutter run --dart-define=API_BASE_URL=http://192.168.1.5:8081
`

### Verification
1. Backend: Visit http://localhost:8081/health → Should return 200 OK
2. Frontend: App should open and show list of places
3. Add a place via Flutter → Should appear in backend

---

## API Documentation

### Base URL
`
http://localhost:8081
`

### Endpoints

#### Health Check
`
GET /health
`
Response: 200 OK

#### Get All Places
`
GET /places
`
Response:
`json
[
  {
    "id": 1,
    "name": "Warung Nasi Padang",
    "category": "Nasi",
    "address": "Jl. Sudirman 1",
    "notes": "Nasi bungkus enak",
    "rating": 4,
    "lat": -6.2,
    "lng": 106.8,
    "created_at": "2024-01-01T10:00:00Z",
    "updated_at": "2024-01-01T10:00:00Z"
  }
]
`

#### Get Place by ID
`
GET /places/:id
`

#### Create Place
`
POST /places
Content-Type: application/json

{
  "name": "Bakmi Pak De",
  "category": "Mie",
  "address": "Jl. Mawar 1",
  "notes": "Porsi besar",
  "rating": 4
}
`
Response: 201 Created with created object

#### Update Place
`
PUT /places/:id
Content-Type: application/json

{
  "name": "Bakmi Pak De",
  "category": "Mie",
  "address": "Jl. Mawar 2",
  "notes": "Updated notes",
  "rating": 5
}
`

#### Delete Place
`
DELETE /places/:id
`
Response: 204 No Content

---

## Data Model

### Places Table
| Field | Type | Required | Description |
|--------|-------|----------|-------------|
| id | int64 | Yes | Primary key |
| name | string | Yes | Place name |
| category | string | Yes | Category (e.g., Nasi, Mie, Ayam) |
| address | string | Yes | Full address |
| notes | string | No | Additional notes |
| rating | int | Yes | Rating 0-5 |
| lat | float64 | No | Latitude |
| lng | float64 | No | Longitude |
| created_at | timestamp | Yes | Creation time |
| updated_at | timestamp | Yes | Last update time |

---

## Backend Code Structure
- **Entry point**: ackend/cmd/api/main.go
- **DB init**: ackend/internal/db/db.go
- **Handlers**: ackend/internal/handlers/
- **Models**: ackend/internal/models/

## Frontend Features
- ✅ List view of places
- ✅ Map view (OpenStreetMap)
- ✅ Add new place
- ✅ Edit existing place
- ✅ Delete place
- ✅ Search by name/address
- ✅ Filter by category
- ✅ Filter by rating
- ✅ Star rating display
- ✅ Category icons
- ✅ Modern Material 3 design

---

## Troubleshooting

### Backend won't start
- Check if PostgreSQL is running: podman ps
- Verify .env file exists and has correct DATABASE_URL

### Frontend can't connect to backend
- **Android emulator**: Use http://10.0.2.2:8081
- **iOS simulator**: Use http://localhost:8081
- **Physical device**: Use your LAN IP (e.g., http://192.168.1.5:8081)
- Check firewall settings

### Hot reload not working
- Press R (uppercase) for full restart
- Press  (lowercase) for hot reload
- Check for syntax errors in terminal

---

## Development

### Create New Migration (Backend)
`powershell
cd backend
goose -dir .\migrations create add_field_table sql
`

### Build Flutter Release (Frontend)
`powershell
cd frontend
flutter build apk --release
flutter build ios --release
`

---

## License
MIT
