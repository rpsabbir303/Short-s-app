# Creepy Shorts Backend — লোকাল রান গাইড

Backend ফোল্ডার: `creepy-short-main/`

## দ্রুত শুরু (Windows)

### ১. MongoDB চালু করুন (একটা বেছে নিন)

**অপশন A — Docker Desktop (সুপারিশ)**

1. [Docker Desktop](https://www.docker.com/products/docker-desktop/) ইনস্টল করুন
2. টার্মিনাল:

```powershell
cd e:\GitHub\shorts_streaming_app\creepy-short-main
docker compose up -d
```

এটা MongoDB (`27017`) আর Redis (`6379`) চালু করবে।

**অপশন B — MongoDB Atlas (ক্লাউড, ইনস্টল ছাড়া)**

1. [MongoDB Atlas](https://www.mongodb.com/cloud/atlas) এ ফ্রি ক্লাস্টার বানান
2. Connection string কপি করে `.env` এ দিন:

```env
DATABASE_URL=mongodb+srv://USER:PASS@cluster.mongodb.net/creepy_shorts
```

**অপশন C — MongoDB Community (লোকাল ইনস্টল)**

1. [MongoDB Community Server](https://www.mongodb.com/try/download/community) ইনস্টল করুন
2. সার্ভিস চালু থাকলে `.env` এর `DATABASE_URL=mongodb://127.0.0.1:27017/creepy_shorts` ঠিক আছে

---

### ২. Backend dependencies

```powershell
cd e:\GitHub\shorts_streaming_app\creepy-short-main
npm install
```

---

### ৩. Backend চালু

Docker **না** থাকলে:

```powershell
npm run dev:local
```

Docker থাকলে (Mongo + Redis একসাথে):

```powershell
docker compose up -d
npm run dev:local
```

সফল হলে দেখবেন:

```text
Server listening on http://0.0.0.0:5000
```

ব্রাউজারে টেস্ট: [http://localhost:5000](http://localhost:5000)

---

### ৪. Admin + Demo data seed

```powershell
npm run seed        # admin user (superadmin@gmail.com / password@)
npm run seed:test-user   # active test user (testuser@creepy.dev / Test@1234)
npm run seed:demo   # movies, shorts, categories, trailers, FAQ ইত্যাদি
docker exec redis redis-cli FLUSHDB   # cache clear (খালি list দেখলে)
```

`.env` এর `SUPER_ADMIN_EMAIL` / `SUPER_ADMIN_PASSWORD` দিয়ে লগইন করতে পারবেন।

**Multi-category (এক সিরিজ একাধিক ক্যাটাগরি):** বিস্তারিত গাইড → [`MULTI_CATEGORY_GUIDE_BANGLA.md`](./MULTI_CATEGORY_GUIDE_BANGLA.md)

---

### ৫. Flutter app লোকাল API তে পাঠানো

`lib/core/config/api/api_end_point.dart` আপডেট করা আছে:

| ডিভাইস | URL |
|--------|-----|
| Android Emulator | `http://10.0.2.2:5000` |
| iOS Simulator | `http://127.0.0.1:5000` |
| Physical phone (same Wi‑Fi) | `http://192.168.10.98:5000` |

**রিয়েল ফোনে টেস্ট:** `_localLanHost` আপনার PC এর IP দিন (PowerShell: `ipconfig` → IPv4)।

Debug build এ app লোকাল backend ব্যবহার করে; Release build production (`api.creepy-shorts.com`) ব্যবহার করে।

```powershell
cd e:\GitHub\shorts_streaming_app
flutter run
```

---

## সমস্যা সমাধান

| সমস্যা | সমাধান |
|--------|--------|
| `MongoDB connection error` | Mongo চালু আছে কিনা দেখুন / Atlas URI ঠিক কিনা |
| `ECONNREFUSED 127.0.0.1:27017` | `docker compose up -d` বা MongoDB সার্ভিস স্টার্ট করুন |
| Emulator থেকে API যায় না | Backend `npm run dev:local` চালু আছে কিনা; port `5000` |
| Real phone থেকে যায় না | PC ও ফোন এক Wi‑Fi; Windows Firewall এ port 5000 allow |
| Redis warning | সাধারণত OK — cache ছাড়াই চলতে পারে |

---

## Postman দিয়ে API টেস্ট

1. Postman → **Import** → `postman/Creepy_Shorts_API.postman_collection.json` + `postman/Creepy_Shorts_Local.postman_environment.json`
2. Environment: **Creepy Shorts — Local** সিলেক্ট করুন
3. **02 — Auth → Login** রান করুন (`npm run seed` এর পর)
4. Token অটো সেভ হবে — বাকি সব request টেস্ট করুন

বিস্তারিত: `postman/README.md`

## ফাইল

- `.env` — লোকাল কনফিগ (git এ যায় না)
- `env.example` — টেমপ্লেট
- `docker-compose.yml` — Mongo + Redis
- `postman/` — Postman collection + environment
