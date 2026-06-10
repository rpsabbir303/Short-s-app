# Multi-Category Series — Backend, Admin Dashboard & App গাইড

একটি সিরিজ/মুভি একাধিক ক্যাটাগরিতে দেখানোর জন্য এই গাইড।  
লাইভ (production) সার্ভারে একইভাবে apply করতে step-by-step অনুসরণ করুন।

> **Backend developer handoff (কোন ফাইলে কী কোড):** [`BACKEND_DEV_MULTI_CATEGORY.md`](./BACKEND_DEV_MULTI_CATEGORY.md)

---

## ১. সমস্যা ও সমাধান (সংক্ষেপে)

| আগে | এখন |
|-----|-----|
| প্রতি মুভিতে শুধু `categoryId` (১টা) | `categoryIds` (array) — একাধিক ক্যাটাগরি |
| Admin একটা category বেছে upload | Admin একাধিক category select করবে |
| App `categoryId == selected` দিয়ে filter | App `categoryIds.contains(selected)` দিয়ে filter |

**গুরুত্বপূর্ণ:** পুরনো `categoryId` + `category` (string) **রেখে দেওয়া হয়েছে** — পুরনো API/client ভাঙবে না।  
প্রথম selected category = **primary** (`categoryId` / `category`)।

---

## ২. Backend-এ যা করা হয়েছে (ফাইল লিস্ট)

### ২.১ Database schema (`movieManagement.model.ts`)

নতুন ফিল্ড:

```ts
categoryIds: [{ type: Schema.Types.ObjectId, ref: 'Category' }],
categories: [{ type: String }],
```

পুরনো ফিল্ড (অপরিবর্তিত):

```ts
categoryId: ObjectId   // primary category
category: String       // primary category name
```

### ২.২ Interface (`movieManagement.interface.ts`)

```ts
categoryIds?: Types.ObjectId[];
categories?: string[];
```

### ২.৩ Helper (`movieCategory.helper.ts`) — **নতুন ফাইল**

| ফাংশন | কাজ |
|--------|-----|
| `parseCategoryIdsInput()` | JSON body / form-data থেকে `categoryIds` array parse |
| `resolveMovieCategories()` | ID validate, duplicate remove, `category`/`categoryId`/`categories` set |

**লজিক:**

1. `categoryIds` পাঠালে সেটা ব্যবহার
2. না পাঠালে শুধু `categoryId` থাকলে → `categoryIds = [categoryId]`
3. কোনটাই না → error: `At least one category is required`
4. সব ID DB-তে আছে কিনা check
5. প্রথম ID = primary → `categoryId`, `category`

### ২.৪ Service (`movieManagement.service.ts`)

- **Create:** `createMovieToDB` → `applyCategoryFields()` → তারপর save
- **Update:** body-তে `categoryIds` বা `categoryId` থাকলে `applyCategoryFields()` চলে
- **Read APIs:** কোনো change নেই — response-এ নতুন ফিল্ড automatic আসবে

### ২.৫ Migration script (`src/scripts/migrateMovieCategoryIds.ts`)

পুরনো মুভি যাদের `categoryIds` নেই:

```js
categoryIds: [existing categoryId]
categories: [existing category name]
```

চালানো:

```bash
npm run migrate:category-ids
```

### ২.৬ API routes — **পরিবর্তন নেই**

| Method | Endpoint | Auth |
|--------|----------|------|
| POST | `/api/v1/movies/create` | Admin |
| PUT | `/api/v1/movies/update-movie/:id` | Admin |
| GET | `/api/v1/movies/get-movies-for-user` | Public |
| GET | `/api/v1/movies/get-movies` | Admin |

---

## ৩. API Contract (Admin + App)

### ৩.১ Movie Create — `POST /api/v1/movies/create`

**Headers:** `Authorization: Bearer <admin_token>`

**Multipart (thumbnail সহ) উদাহরণ — `data` field JSON string:**

```json
{
  "title": "My Series",
  "genre": "Horror",
  "categoryIds": [
    "67abc1111111111111111111",
    "67abc2222222222222222222"
  ],
  "tags": ["scary"],
  "description": "Series description",
  "accentColor": "#8B0000",
  "status": "Ongoing"
}
```

**শুধু একটা category (পুরনো উপায় — এখনও কাজ করবে):**

```json
{
  "title": "My Series",
  "genre": "Horror",
  "categoryId": "67abc1111111111111111111"
}
```

**Response (উদাহরণ):**

```json
{
  "success": true,
  "statusCode": 201,
  "data": {
    "_id": "...",
    "title": "My Series",
    "category": "Horror",
    "categoryId": "67abc1111111111111111111",
    "categoryIds": ["67abc111...", "67abc222..."],
    "categories": ["Horror", "Thriller"]
  }
}
```

### ৩.২ Movie Update — `PUT /api/v1/movies/update-movie/:id`

Category বদলাতে body-তে পাঠান:

```json
{
  "categoryIds": ["id1", "id2", "id3"]
}
```

অথবা legacy:

```json
{
  "categoryId": "id1"
}
```

**নোট:** `categoryIds` / `categoryId` না পাঠালে update-এ category অপরিবর্তিত থাকে।

### ৩.৩ Multipart form-data (`categoryIds` string)

Admin অনেক সময় `FormData` ব্যবহার করে। Backend parse করে:

| পাঠানোর ধরন | উদাহরণ |
|-------------|---------|
| JSON array string | `categoryIds: '["id1","id2"]'` |
| একক ID string | `categoryIds: "id1"` |
| Array field (কিছু client) | একাধিক `categoryIds` key |

### ৩.৪ User app read — `GET /api/v1/movies/get-movies-for-user`

প্রতিটি movie object-এ এখন থাকবে:

```json
{
  "_id": "...",
  "title": "...",
  "categoryId": "primaryId",
  "category": "Horror",
  "categoryIds": ["id1", "id2"],
  "categories": ["Horror", "Thriller"]
}
```

App সব মুভি নিয়ে selected category tab অনুযায়ী filter করে (`categoryIds`-এ ID আছে কিনা)।

---

## ৪. Live / Production Backend Deploy — Step by Step

### Step 1: Code deploy

লাইভ সার্ভারে এই ফাইল/চেঞ্জ merge করুন:

- `src/app/modules/movieManagement/movieManagement.model.ts`
- `src/app/modules/movieManagement/movieManagement.interface.ts`
- `src/app/modules/movieManagement/movieCategory.helper.ts` (**নতুন**)
- `src/app/modules/movieManagement/movieManagement.service.ts`
- `src/scripts/migrateMovieCategoryIds.ts`
- `package.json` → script: `"migrate:category-ids"`

### Step 2: Build & restart

```bash
npm install
npm run build
# PM2 / Docker / আপনার process manager দিয়ে restart
```

### Step 3: Database migration (একবার)

**Production DB backup নিন আগে।**

```bash
npm run migrate:category-ids
```

যাচাই (Mongo shell / Compass):

```js
db.movies.findOne({}, { title: 1, categoryId: 1, categoryIds: 1, categories: 1 })
```

প্রতিটি পুরনো movie-তে `categoryIds` array থাকা উচিত।

### Step 4: Redis cache clear

পুরনো movie list cache থাকলে app ভুল data দেখতে পারে:

```bash
docker exec redis redis-cli FLUSHDB
# অথবা শুধু movie cache pattern delete (আপনার setup অনুযায়ী)
```

### Step 5: Smoke test (Postman / curl)

```bash
# Categories
GET /api/v1/category

# Movies for user
GET /api/v1/movies/get-movies-for-user?page=1&limit=10
```

Response-এ `categoryIds` array আছে কিনা দেখুন।

### Step 6: Admin দিয়ে নতুন series test

1. ২টা category select করে create
2. App-এ দুটো tab-এ একই series দেখা যাচ্ছে কিনা confirm

---

## ৫. Admin Dashboard — যা করতে হবে (Step by Step)

Admin panel আলাদা React/Vue project হলে (`.env` এর `FRONTEND_URL`) সেখানে নিচের কাজ করুন।  
**Backend API URL পরিবর্তন করতে হবে না** — শুধু create/update payload ও UI।

### Step 1: Category list API (আগে থাকলে skip)

```
GET /api/v1/category
Authorization: Bearer <admin_token>
```

Response থেকে `{ _id, name }` list dropdown/multi-select-এ bind করুন।

### Step 2: Create Movie form — single select → multi select

**আগে (single):**

```tsx
<Select
  value={form.categoryId}
  onChange={(id) => setForm({ ...form, categoryId: id })}
  options={categories}
/>
```

**পরে (multi):**

```tsx
<MultiSelect
  value={form.categoryIds}  // string[]
  onChange={(ids) => setForm({ ...form, categoryIds: ids })}
  options={categories.map(c => ({ value: c._id, label: c.name }))}
/>
```

Validation: কমপক্ষে **১টা** category বাধ্যতামূলক।

### Step 3: Submit payload — Create

**JSON API (application/json):**

```ts
const body = {
  title: form.title,
  genre: form.genre,
  description: form.description,
  accentColor: form.accentColor,
  tags: form.tags,
  status: form.status,
  categoryIds: form.categoryIds,  // ["id1","id2"]
};
await api.post('/movies/create', body);
```

**Multipart (thumbnail file সহ):**

```ts
const formData = new FormData();
formData.append('thumbnail', file);

const data = {
  title: form.title,
  genre: form.genre,
  categoryIds: form.categoryIds,
  // ...অন্যান্য field
};
formData.append('data', JSON.stringify(data));

await api.post('/movies/create', formData, {
  headers: { 'Content-Type': 'multipart/form-data' },
});
```

`categoryId` একটা পাঠালেও backend চলবে — তবে multi-select থাকলে **`categoryIds` পাঠানো ভালো**।

### Step 4: Edit Movie form — existing values load

`GET /api/v1/movies/get-movie/:id` response:

```ts
setForm({
  ...movie,
  categoryIds: movie.categoryIds?.length
    ? movie.categoryIds
    : movie.categoryId
      ? [movie.categoryId]
      : [],
});
```

Multi-select-এ `categoryIds` pre-select করুন।

### Step 5: Update API call

```ts
await api.put(`/movies/update-movie/${movieId}`, {
  ...otherFields,
  categoryIds: form.categoryIds,
});
```

### Step 6: Admin table/list (optional)

Category column-এ একাধিক নাম দেখান:

```tsx
{(movie.categories ?? [movie.category]).join(', ')}
```

### Step 7: Admin QA checklist

- [ ] Create: ২+ category দিয়ে series save হয়
- [ ] Edit: আগের selected categories load হয়
- [ ] Edit: category add/remove save হয়
- [ ] List/Detail: `categories` সঠিক দেখায়
- [ ] Mobile app: প্রতিটি selected category tab-এ series দেখা যায়

---

## ৬. Flutter App — যা করা হয়েছে (লাইভ app build)

| ফাইল | পরিবর্তন |
|------|----------|
| `lib/features/home/model/movie_model.dart` | `categoryIds`, `categories` parse |
| `lib/features/home/presentation/controller/home_controller.dart` | `_movieMatchesCategory()` — multi filter |
| `lib/features/shorts/model/video_details_model.dart` | optional `categoryIds` |

**লাইভ app release:** নতুন build deploy করুন (API already compatible যদি backend deploy হয়ে থাকে)।

Filter logic (সংক্ষেপ):

```dart
// categoryIds-এ selected category id আছে কিনা
// না থাকলে পুরনো categoryId fallback
```

---

## ৭. সম্পূর্ণ Flow Diagram

```
Admin Dashboard                    Backend                         Mobile App
─────────────────                  ───────                         ──────────
Multi-select categories    →    POST /movies/create
  categoryIds: [a,b,c]          resolveMovieCategories()
                                save categoryIds + categories
                                                                GET get-movies-for-user
                                                                filter by selected tab
                                                                show same series in Horror + Thriller
```

---

## ৮. সাধারণ সমস্যা (Troubleshooting)

| সমস্যা | কারণ | সমাধান |
|--------|------|--------|
| App-এ multi category দেখায় না | পুরনো movie-তে `categoryIds` নেই | `npm run migrate:category-ids` |
| Admin save হয় কিন্তু app-এ পুরনো | Redis cache | `FLUSHDB` বা movie cache clear |
| Admin error: categories not found | ভুল/মুছা category ID | Category list refresh করুন |
| Multipart save হয় না | `categoryIds` string format | `'["id1","id2"]'` JSON string ব্যবহার করুন |
| এক tab-এ দেখায়, অন্যটিতে না | Admin শুধু `categoryId` পাঠাচ্ছে | `categoryIds` array পাঠান |

---

## ৯. Live deploy চেকলিস্ট (কপি করে ব্যবহার করুন)

```
[ ] Backend code deploy + restart
[ ] npm run migrate:category-ids (production DB, backup নিয়ে)
[ ] Redis cache clear
[ ] POST create test (2 categories) — response-এ categoryIds আছে
[ ] GET get-movies-for-user — categoryIds আছে
[ ] Admin dashboard: multi-select UI deploy
[ ] Admin create/edit test
[ ] Mobile app new build + store update (যদি প্রয়োজন)
[ ] Production smoke test 2 category tabs
```

---

## ১০. সংশ্লিষ্ট কমান্ড (লোকাল)

```bash
cd creepy-short-main
npm run migrate:category-ids   # পুরনো movies backfill
npm run seed:demo              # demo categories + multi-category movies
docker exec redis redis-cli FLUSHDB
```

ডেমো multi-category movies শিরোনামে `[DEMO] Multi-Category` prefix আছে।

---

**সংস্করণ:** মে ২০২৬  
**প্রজেক্ট:** creepy-short-main + shorts_streaming_app (Flutter)
