# Backend Developer Handoff — Multi-Category Movies/Series

এই ডকুমেন্ট **শুধু backend** (`creepy-short-main`) এর জন্য।  
Admin dashboard / Flutter app আলাদা — সেখানে শুধু API contract মেনে request পাঠাতে হবে।

**লক্ষ্য:** একটা movie/series একাধিক category-তে assign করা (`categoryIds` array)।

---

## কোন ফাইলে কোড লিখতে হবে (সংক্ষিপ্ত তালিকা)

| # | কাজ | ফাইল পাথ | ধরন |
|---|-----|----------|------|
| 1 | Schema-তে নতুন field | `src/app/modules/movieManagement/movieManagement.model.ts` | **EDIT** |
| 2 | TypeScript interface | `src/app/modules/movieManagement/movieManagement.interface.ts` | **EDIT** |
| 3 | Category resolve helper | `src/app/modules/movieManagement/movieCategory.helper.ts` | **নতুন ফাইল** |
| 4 | Create/Update logic | `src/app/modules/movieManagement/movieManagement.service.ts` | **EDIT** |
| 5 | পুরনো DB data fix | `src/scripts/migrateMovieCategoryIds.ts` | **নতুন ফাইল** |
| 6 | npm script | `package.json` | **EDIT** |

### যেগুলোতে কোড লিখতে হবে **না**

| ফাইল | কারণ |
|------|--------|
| `movieManagement.route.ts` | Route একই থাকবে |
| `movieManagement.controller.ts` | `req.body` service-এ যায় — change লাগে না |
| `category/*` module | Category CRUD আগের মতো |
| `getAllMoviesForUser` query | Response-এ নতুন field automatic আসবে |

---

## Step 0 — Branch ও backup

```bash
git checkout -b feature/multi-category-movies
```

Production DB-তে migrate চালানোর **আগে** MongoDB backup নিন।

---

## Step 1 — `movieManagement.interface.ts` EDIT

**পাথ:** `src/app/modules/movieManagement/movieManagement.interface.ts`

`IMovie` interface-এ `categoryId` এর নিচে যোগ করুন:

```typescript
categoryIds?: Types.ObjectId[];
categories?: string[];
```

**সম্পূর্ণ `IMovie` (reference):**

```typescript
export interface IMovie {
     title: string;
     genre: string;
     category: string;
     categoryId: Types.ObjectId;
     categoryIds?: Types.ObjectId[];
     categories?: string[];
     tags: string[];
     description: string;
     accentColor: string;
     thumbnail: string;
     status: 'Ongoing' | 'Completed';
     totalViews: number;
     rating: number;
     releaseDate: Date;
     isReleased: boolean;
     isDeleted: boolean;
}
```

---

## Step 2 — `movieManagement.model.ts` EDIT

**পাথ:** `src/app/modules/movieManagement/movieManagement.model.ts`

`categoryId` লাইনের **পরে** যোগ করুন:

```typescript
categoryId: { type: Schema.Types.ObjectId, ref: 'Category', required: true },
categoryIds: [{ type: Schema.Types.ObjectId, ref: 'Category' }],
categories: [{ type: String }],
```

**নোট:** `category` ও `categoryId` **রাখুন** — পুরনো client/admin ভাঙবে না।

---

## Step 3 — নতুন ফাইল `movieCategory.helper.ts`

**পাথ:** `src/app/modules/movieManagement/movieCategory.helper.ts`  
**(পুরো ফাইল নতুন তৈরি)**

এই ফাইলে ২টা export:

1. `parseCategoryIdsInput(raw)` — body/form থেকে ID array বের করে  
2. `resolveMovieCategories(payload)` — DB validate + primary category set

**পুরো ফাইল কপি করুন (নিচে):**

```typescript
import { Types } from 'mongoose';
import { StatusCodes } from 'http-status-codes';
import AppError from '../../../errors/AppError';
import { Category } from '../category/category.model';
import { IMovie } from './movieManagement.interface';

const toObjectId = (value: unknown): Types.ObjectId => {
     if (value instanceof Types.ObjectId) {
          return value;
     }
     return new Types.ObjectId(String(value));
};

/** Parse categoryIds from JSON body or multipart form (string / array). */
export const parseCategoryIdsInput = (raw: unknown): Types.ObjectId[] => {
     if (raw == null || raw === '') {
          return [];
     }

     if (Array.isArray(raw)) {
          return raw.filter(Boolean).map((id) => toObjectId(id));
     }

     if (typeof raw === 'string') {
          const trimmed = raw.trim();
          if (!trimmed) {
               return [];
          }
          try {
               const parsed = JSON.parse(trimmed);
               if (Array.isArray(parsed)) {
                    return parsed.filter(Boolean).map((id) => toObjectId(id));
               }
          } catch {
               // single id string
          }
          return [toObjectId(trimmed)];
     }

     return [toObjectId(raw)];
};

export const resolveMovieCategories = async (
     payload: Partial<IMovie> & { categoryIds?: unknown },
): Promise<{
     categoryIds: Types.ObjectId[];
     categories: string[];
     categoryId: Types.ObjectId;
     category: string;
}> => {
     let ids = parseCategoryIdsInput(payload.categoryIds);

     if (ids.length === 0 && payload.categoryId) {
          ids = [toObjectId(payload.categoryId)];
     }

     if (ids.length === 0) {
          throw new AppError(StatusCodes.BAD_REQUEST, 'At least one category is required');
     }

     const uniqueIds = [...new Map(ids.map((id) => [id.toString(), id])).values()];

     const foundCategories = await Category.find({ _id: { $in: uniqueIds } });
     if (foundCategories.length !== uniqueIds.length) {
          throw new AppError(StatusCodes.BAD_REQUEST, 'One or more categories not found');
     }

     const categoryById = new Map(foundCategories.map((c) => [c._id.toString(), c]));
     const orderedCategories = uniqueIds.map((id) => categoryById.get(id.toString())!);
     const primary = orderedCategories[0];

     return {
          categoryIds: uniqueIds,
          categories: orderedCategories.map((c) => c.name),
          categoryId: primary._id as Types.ObjectId,
          category: primary.name,
     };
};
```

---

## Step 4 — `movieManagement.service.ts` EDIT

**পাথ:** `src/app/modules/movieManagement/movieManagement.service.ts`

### 4.1 Import বদলান

**আগে (যদি থাকে):**

```typescript
import { Category } from '../category/category.model';
```

**এটা সরিয়ে** helper import দিন:

```typescript
import { resolveMovieCategories } from './movieCategory.helper';
```

(`Category` আর এই service-এ লাগবে না — helper-এ আছে।)

### 4.2 `movieCache` এর নিচে helper function যোগ

```typescript
const applyCategoryFields = async (payload: Partial<IMovie> & { categoryIds?: unknown }) => {
     const resolved = await resolveMovieCategories(payload);
     payload.categoryIds = resolved.categoryIds;
     payload.categories = resolved.categories;
     payload.categoryId = resolved.categoryId;
     payload.category = resolved.category;
     return payload as IMovie;
};
```

### 4.3 `createMovieToDB` — পুরো function replace

**আগের logic (মুছে দিন):**

```typescript
const category = await Category.findById(payload.categoryId);
if (!category) { ... }
payload.category = category.name;
```

**নতুন:**

```typescript
const createMovieToDB = async (payload: IMovie & { categoryIds?: unknown }) => {
     await applyCategoryFields(payload);

     const result = await MovieModel.create(payload);
     if (!result) {
          throw new AppError(StatusCodes.BAD_REQUEST, 'Movie not created');
     }

     await movieCache.clearAll();

     await NotificationQueueHelper.sendBroadcastNotification(
          payload.title ? `New movie just added: "${payload.title}". Watch it now!` : 'A new movie has just been added. Check it out!',
          '🎬 New Movie Available',
          'ADMIN',
     );

     return result;
};
```

### 4.4 `updateMovieFromDB` — category block যোগ

`findById` ও thumbnail unlink এর **পরে**, `findByIdAndUpdate` এর **আগে**:

```typescript
const categoryPayload = payload as Partial<IMovie> & { categoryIds?: unknown };
const hasCategoryUpdate =
     categoryPayload.categoryIds != null || categoryPayload.categoryId != null;
if (hasCategoryUpdate) {
     await applyCategoryFields(categoryPayload);
}
```

Function signature:

```typescript
const updateMovieFromDB = async (id: string, payload: IMovie & { categoryIds?: unknown }) => {
```

---

## Step 5 — Migration script (নতুন ফাইল)

**পাথ:** `src/scripts/migrateMovieCategoryIds.ts`

```typescript
import mongoose from 'mongoose';
import colors from 'colors';
import config from '../config';
import { MovieModel } from '../app/modules/movieManagement/movieManagement.model';

async function migrateMovieCategoryIds() {
     await mongoose.connect(config.database_url as string);
     console.log(colors.green('Connected to database'));

     const movies = await MovieModel.find({
          $or: [{ categoryIds: { $exists: false } }, { categoryIds: { $size: 0 } }],
     });

     let updated = 0;
     for (const movie of movies) {
          if (!movie.categoryId) {
               continue;
          }
          const categoryName = movie.category;
          await MovieModel.updateOne(
               { _id: movie._id },
               {
                    $set: {
                         categoryIds: [movie.categoryId],
                         categories: categoryName ? [categoryName] : [],
                    },
               },
          );
          updated++;
     }

     console.log(colors.cyan(`Updated ${updated} movie(s)`));
     await mongoose.disconnect();
     process.exit(0);
}

migrateMovieCategoryIds().catch((err) => {
     console.error(colors.red(err));
     process.exit(1);
});
```

---

## Step 6 — `package.json` EDIT

`scripts` section-এ যোগ:

```json
"migrate:category-ids": "ts-node src/scripts/migrateMovieCategoryIds.ts"
```

---

## Step 7 — Local test (developer machine)

```bash
cd creepy-short-main
npm install
npm run build          # TypeScript error নেই কিনা
npm run dev:local
```

### 7.1 Postman / curl — Create (JSON)

```http
POST http://localhost:5000/api/v1/movies/create
Authorization: Bearer <ADMIN_TOKEN>
Content-Type: application/json

{
  "title": "Test Multi Category",
  "genre": "Horror",
  "categoryIds": ["<CATEGORY_ID_1>", "<CATEGORY_ID_2>"],
  "tags": ["test"],
  "description": "test",
  "accentColor": "#000000",
  "status": "Ongoing"
}
```

**Expected response `data`:**

- `categoryIds`: array with 2 ids  
- `categories`: `["Horror", "Thriller"]` (নাম example)  
- `categoryId`: প্রথম category-র id  
- `category`: প্রথম category-র name  

### 7.2 Legacy single category (এখনও কাজ করবে)

```json
{
  "title": "Test Single",
  "genre": "Horror",
  "categoryId": "<ONE_CATEGORY_ID>",
  ...
}
```

Response-এ `categoryIds: ["<ONE_CATEGORY_ID>"]` হবে।

### 7.3 Multipart (admin form style)

`FormData`:

- `thumbnail`: file  
- `data`: JSON string  

```json
{
  "title": "...",
  "categoryIds": ["id1", "id2"]
}
```

অথবা `categoryIds` field: `'["id1","id2"]'` (string)

### 7.4 User list API

```http
GET http://localhost:5000/api/v1/movies/get-movies-for-user?page=1&limit=10
```

প্রতিটি item-এ `categoryIds` ও `categories` আছে কিনা দেখুন।

---

## Step 8 — Production deploy order

| ক্রম | কাজ |
|------|-----|
| 1 | Code merge + `npm run build` |
| 2 | Server restart (PM2/Docker) |
| 3 | `npm run migrate:category-ids` (**একবার**, backup পরে) |
| 4 | Redis cache clear (`FLUSHDB` বা movie cache pattern) |
| 5 | Postman দিয়ে create + get-movies-for-user verify |

**মাইগ্রেশন ছাড়া:** পুরনো movies-এ `categoryIds` খালি থাকবে — mobile app শুধু `categoryId` fallback ব্যবহার করবে (১টা category)।

---

## API — Admin team কে জানান (backend change শেষে)

### Create

- **Endpoint:** `POST /api/v1/movies/create`  
- **নতুন field:** `categoryIds: string[]` (required — কমপক্ষে ১টা)  
- **পুরনো:** `categoryId` একটা পাঠালেও চলবে  

### Update

- **Endpoint:** `PUT /api/v1/movies/update-movie/:id`  
- Category বদলাতে: `categoryIds` পাঠাতে হবে  

### Read (admin edit form)

- **Endpoint:** `GET /api/v1/movies/get-movie/:id`  
- Form pre-fill: `movie.categoryIds` (না থাকলে `[movie.categoryId]`)  

---

## Error messages (নতুন)

| HTTP | Message |
|------|---------|
| 400 | `At least one category is required` |
| 400 | `One or more categories not found` |

---

## Verification checklist (backend dev sign-off)

```
[ ] movieManagement.model.ts — categoryIds, categories added
[ ] movieManagement.interface.ts — types added
[ ] movieCategory.helper.ts — created
[ ] movieManagement.service.ts — create/update uses applyCategoryFields
[ ] migrateMovieCategoryIds.ts — created
[ ] package.json — migrate:category-ids script
[ ] npm run build — pass
[ ] POST create with categoryIds[2] — 201 + correct response
[ ] POST create with only categoryId — 201 + categoryIds length 1
[ ] PUT update categoryIds — 200
[ ] GET get-movies-for-user — categoryIds in JSON
[ ] Production migrate run + cache cleared
```

---

## Git commit suggestion

```text
feat(movies): support multiple categories per series

- Add categoryIds/categories to Movie schema
- Resolve categories on create/update via movieCategory.helper
- Add migration script for existing movies
```

---

## সম্পূর্কিত ডকুমেন্ট

- Admin + App + Live deploy: [`MULTI_CATEGORY_GUIDE_BANGLA.md`](./MULTI_CATEGORY_GUIDE_BANGLA.md)

---

**প্রশ্ন থাকলে:** এই feature-এর মূল logic শুধু `movieCategory.helper.ts` + `applyCategoryFields` — বাকি module-এ হাত দেওয়ার দরকার নেই।
