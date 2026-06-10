# Postman — Creepy Shorts API

## Import

1. Open **Postman** → **Import**
2. Select both files:
   - `Creepy_Shorts_API.postman_collection.json`
   - `Creepy_Shorts_Local.postman_environment.json`
3. Top-right: choose environment **Creepy Shorts — Local**

## Quick test

1. Backend running: `npm run dev:local` (Mongo + Redis via `docker compose up -d`)
2. (Optional) Seed admin: `npm run seed`
3. Run **02 — Auth (Public) → Login**
4. `accessToken` saves automatically
5. Run any protected request (Movies, Videos, Profile, …)

## Variables

| Variable | Example |
|----------|---------|
| `baseUrl` | `http://localhost:5000` |
| `apiUrl` | `http://localhost:5000/api/v1` |
| `accessToken` | Auto from Login |
| `videoId`, `movieId`, … | Paste IDs from API responses |

## Regenerate collection

After new routes are added to the backend:

```bash
node postman/generate-collection.js
```
