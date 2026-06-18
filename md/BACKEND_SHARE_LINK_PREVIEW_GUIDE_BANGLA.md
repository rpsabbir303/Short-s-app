# WhatsApp / Facebook Link Preview — Backend Developer Guide

**Project:** Creepy Shorts  
**Domain:** `api.creepy-shorts.com`  
**Audience:** Backend / Web developer  
**Language:** বাংলা (technical terms English-এ রাখা হয়েছে)

---

## সংক্ষিপ্ত সারাংশ (এক লাইনে)

> **WhatsApp-এ link share করলে thumbnail না দেখানো — এটা Flutter app-এর bug নয়। এটা server/web-এর কাজ। Backend-কে `/shorts/:videoId` URL-এ HTML + Open Graph meta tags (`og:image`) serve করতে হবে।**

App team ইতিমধ্যে share URL পাঠাচ্ছে। Preview card বানানোর কাজ **সম্পূর্ণভাবে server-এর**।

---

## সমস্যাটা কী?

User যখন app থেকে video share করে, WhatsApp/Telegram/Facebook-এ link preview এমন দেখায়:

| দেখায় | দেখায় না |
|--------|-----------|
| Title: `creepy Shorts` | Video thumbnail image |
| Description: `creepy Shorts series management` | Video-র আসল title |
| Domain: `api.creepy-shorts.com` | Rich preview (Image 2-এর মতো) |

**কারণ:** Shared URL crawl হলে server HTML page দেয়, কিন্তু সেই page-এ `og:image` meta tag নেই।

---

## App vs Backend — কার কাজ কী?

এটা সবচেয়ে গুরুত্বপূর্ণ অংশ। অনেক সময় backend team বলে *"এটা app-এ fix করো"* — কিন্তু link preview **app দিয়ে control করা যায় না**।

### Flutter App-এর কাজ (ইতিমধ্যে করা আছে ✅)

| কাজ | Status | কোথায় |
|-----|--------|--------|
| Share button থেকে URL পাঠানো | ✅ Done | `lib/features/shorts/widgets/share_bottom_sheet.dart` |
| Share URL format | ✅ Done | `https://api.creepy-shorts.com/shorts/{videoId}` |
| Custom deep link scheme | ✅ Done | `creepyshorts://shorts/{videoId}` |
| Deep link receive করে app-এ video খোলা | ✅ Done | `lib/core/services/deep_link_service.dart` |
| Android App Links config | ✅ Done | `AndroidManifest.xml` |
| iOS Universal Links config | ✅ Done | `Info.plist` + entitlements |

App শুধু **text message** হিসেবে URL পাঠায়। Thumbnail, title, description — এগুলো app পাঠায় না, **messaging app নিজে URL crawl করে** নেয়।

### Backend / Server-এর কাজ (এখনো incomplete ❌)

| কাজ | Status | কার |
|-----|--------|-----|
| `/shorts/:videoId` hit হলে HTML page return | ❌ Missing / Wrong | Backend |
| HTML-এ `og:image` (video thumbnail URL) | ❌ Missing | Backend |
| HTML-এ `og:title` (video title) | ❌ Missing | Backend |
| HTML-এ `og:description` | ❌ Missing | Backend |
| Deep link redirect (app খোলা) | ⚠️ Partial | Backend |
| `.well-known/assetlinks.json` (Android) | ✅ Done | Backend |
| `.well-known/apple-app-site-association` (iOS) | ✅ Done | Backend |

---

## Deep Linking সহজ ভাষায় (Backend-এর জন্য)

Deep linking মানে: **browser বা WhatsApp থেকে link click করলে সরাসরি mobile app খুলে নির্দিষ্ট video-তে যাওয়া**।

### তিনটা জিনিস একসাথে কাজ করে

```
┌─────────────────────────────────────────────────────────────────┐
│  1. APP (Flutter)                                               │
│     - Link receive করার code                                   │
│     - creepyshorts://shorts/VIDEO_ID parse করে video খোলে       │
│     ✅ App team করেছে                                           │
├─────────────────────────────────────────────────────────────────┤
│  2. SERVER (Backend)                                            │
│     - https://api.creepy-shorts.com/shorts/VIDEO_ID serve করে  │
│     - .well-known files host করে (Android + iOS verification)   │
│     - HTML page দেয় যাতে browser/app redirect করতে পারে        │
│     ❌ Backend-এর কাজ — এখনো ঠিকমতো নেই                       │
├─────────────────────────────────────────────────────────────────┤
│  3. LINK PREVIEW (WhatsApp/Facebook)                            │
│     - Shared URL crawl করে                                     │
│     - HTML থেকে og:image, og:title পড়ে preview card বানায়     │
│     ❌ Server og:image দিচ্ছে না — তাই thumbnail খালি          │
└─────────────────────────────────────────────────────────────────┘
```

### Deep link ≠ Link preview

| Feature | কে করবে | কীভাবে কাজ করে |
|---------|---------|----------------|
| **Deep link** (link click → app খোলা) | App config + Server `.well-known` + redirect HTML | User link tap করলে OS app খোলে |
| **Link preview** (WhatsApp-এ thumbnail) | **শুধু Server** (`og:image` meta tag) | WhatsApp bot URL visit করে HTML পড়ে |

**দুটো আলাদা feature, দুটোই server দরকার।** App team deep link receive করার code দিয়েছে; preview card বানানো server-এর কাজ।

---

## WhatsApp Link Preview কীভাবে কাজ করে?

User share করলে WhatsApp সরাসরি app-কে জিজ্ঞেস করে না। Flow এমন:

```
User (App)                    WhatsApp Server                 আপনার Server
    │                              │                              │
    │  "Check out this video..."   │                              │
    │  https://api.../shorts/abc     │                              │
    │ ─────────────────────────────► │                              │
    │                              │  GET /shorts/abc             │
    │                              │  User-Agent: WhatsApp/2.0    │
    │                              │ ────────────────────────────► │
    │                              │                              │
    │                              │  ◄── HTML response ────────  │
    │                              │      (og:image খুঁজে)         │
    │                              │                              │
    │  ◄── Preview card দেখায় ─── │                              │
    │      (thumbnail + title)     │                              │
```

WhatsApp শুধু **HTML `<head>` section** পড়ে। JSON API response দিলে preview বানাতে পারে না।

---

## Live Test Result (বর্তমান Production)

আমরা এই URL test করেছি:

```
https://api.creepy-shorts.com/shorts/6a2b4f245340c480008b7a0e
```

**যা ঘটছে:**

1. Request `api.creepy-shorts.com/shorts/{id}`-এ যায়
2. Redirect হয় `https://creepy-shorts.com?videoId={id}`-এ
3. Final HTML-এ আছে:
   - `<title>creepy Shorts</title>`
   - `<meta name="description" content="creepy Shorts series management">`
4. Final HTML-এ **নেই:**
   - `<meta property="og:image" content="...">` ❌
   - `<meta property="og:title" content="...">` ❌
   - `<meta name="twitter:card" content="summary_large_image">` ❌

তাই WhatsApp generic title/description দেখায়, কিন্তু **thumbnail খালি**।

---

## Codebase-এ কী আছে, কী ভুল

### ❌ বর্তমান Backend Controller (ভুল approach)

ফাইল: `creepy-short-main/src/app/modules/videoManagement/videoManagement.controller.ts`

```typescript
const getShareVideo = catchAsync(async (req, res) => {
     const { videoId } = req.params;
     const result = await VideoManagementServices.getSingleVideo(videoId, userId);
     sendResponse(res, {          // ← JSON return করছে
          success: true,
          data: result,
     });
});
```

Route: `app.get('/shorts/:videoId', ...)` — `creepy-short-main/src/app.ts`

**সমস্যা:** WhatsApp/Facebook JSON পড়তে পারে না। HTML চায়।

### ✅ সঠিক উদাহরণ (repo-তে আছে, deploy হয়নি)

ফাইল: `server_config/server_example.js`

এই file-এ সঠিক pattern আছে — dynamic HTML + Open Graph tags + deep link redirect।

---

## Backend-কে কী করতে হবে (Step by Step)

### Step 1: `/shorts/:videoId` endpoint ঠিক করুন

এই endpoint hit হলে:

1. Database থেকে video খুঁজুন (`videoId` দিয়ে)
2. Video না পেলে 404 HTML page দিন
3. Video পেলে **HTML page** return করুন (JSON নয়)

### Step 2: HTML `<head>`-এ Open Graph tags যোগ করুন

Video data দিয়ে dynamic tags বানান:

```html
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">

    <!-- Basic SEO -->
    <title>{{video.title}} - Creepy Shorts</title>
    <meta name="description" content="Watch {{video.title}} on Creepy Shorts">

    <!-- Open Graph (Facebook, WhatsApp, Telegram) -->
    <meta property="og:type" content="video.other">
    <meta property="og:url" content="https://api.creepy-shorts.com/shorts/{{videoId}}">
    <meta property="og:title" content="{{video.title}}">
    <meta property="og:description" content="Watch this video on Creepy Shorts">
    <meta property="og:image" content="{{video.thumbnailUrl}}">
    <meta property="og:image:width" content="1200">
    <meta property="og:image:height" content="630">
    <meta property="og:site_name" content="Creepy Shorts">

    <!-- Twitter Card -->
    <meta name="twitter:card" content="summary_large_image">
    <meta name="twitter:title" content="{{video.title}}">
    <meta name="twitter:description" content="Watch this video on Creepy Shorts">
    <meta name="twitter:image" content="{{video.thumbnailUrl}}">

    <!-- iOS Smart App Banner (optional) -->
    <meta name="apple-itunes-app" content="app-id=6758427319, app-argument=creepyshorts://shorts/{{videoId}}">
</head>
<body>
    <!-- Deep link redirect + fallback UI -->
</body>
</html>
```

### Step 3: `og:image` URL-এর requirements

| Rule | বিস্তারিত |
|------|-----------|
| Absolute URL | `https://cdn.example.com/thumb.jpg` ✅ — `/images/thumb.jpg` ❌ |
| HTTPS | HTTP image WhatsApp reject করতে পারে |
| Publicly accessible | Login/auth ছাড়া যেকোনো bot access করতে পারবে |
| Direct image | JPG/PNG/WebP — redirect chain কম হলে ভালো |
| Minimum size | কমপক্ষে 200×200 px (recommended 1200×630) |
| Database field | Video model-এ `thumbnailUrl` field আছে — সেটাই ব্যবহার করুন |

### Step 4: Body-তে deep link redirect রাখুন

HTML body-তে JavaScript দিয়ে app খোলার চেষ্টা করুন; app না থাকলে Play Store/App Store দেখান:

```html
<body>
    <script>
        const videoId = "{{videoId}}";
        const isAndroid = /android/i.test(navigator.userAgent);
        const isIOS = /iPhone|iPad|iPod/i.test(navigator.userAgent);

        if (isAndroid) {
            window.location.href = "intent://shorts/" + videoId +
                "#Intent;scheme=creepyshorts;" +
                "package=com.rubengalindo.creepyshorts;end";
        } else if (isIOS) {
            window.location.href = "creepyshorts://shorts/" + videoId;
        }

        // 2 second পর store link দেখান (app না খুললে)
        setTimeout(function() {
            document.getElementById('fallback').style.display = 'block';
        }, 2000);
    </script>

    <div id="fallback" style="display:none">
        <h1>Creepy Shorts</h1>
        <p>Opening video in app...</p>
        <a href="https://play.google.com/store/apps/details?id=com.rubengalindo.creepyshorts">
            Get on Play Store
        </a>
        <a href="https://apps.apple.com/us/app/creepy-shorts/id6758427319">
            Get on App Store
        </a>
    </div>
</body>
```

সম্পূর্ণ reference implementation: `server_config/server_example.js`

### Step 5: Redirect বন্ধ করুন (গুরুত্বপূর্ণ)

বর্তমানে `api.creepy-shorts.com/shorts/{id}` → `creepy-shorts.com?videoId=...` redirect করছে।

**সমস্যা:**
- WhatsApp redirect follow করে final page পড়ে
- Final page (`creepy-shorts.com`) Next.js client-side app — `og:image` server-side render হয় না
- Result: thumbnail খালি

**সমাধান (যেকোনো একটি):**

**Option A (Recommended):** Redirect বন্ধ করুন। `api.creepy-shorts.com/shorts/{id}`-এ সরাসরি HTML + OG tags serve করুন।

**Option B:** Redirect রাখলে `creepy-shorts.com` Next.js site-এ dynamic `generateMetadata()` যোগ করুন যাতে `videoId` দিয়ে API call করে `og:image` set হয়।

### Step 6: WhatsApp cache clear করুন

Fix deploy-এর পর পুরনো preview cache থাকতে পারে। Test করতে:

1. [Facebook Sharing Debugger](https://developers.facebook.com/tools/debug/) খুলুন
2. URL দিন: `https://api.creepy-shorts.com/shorts/{videoId}`
3. **"Scrape Again"** ক্লিক করুন
4. `og:image` দেখাচ্ছে কিনা verify করুন

---

## Express.js Implementation Example

Backend team Express ব্যবহার করলে `getShareVideo` controller এভাবে বদলাতে হবে:

```typescript
const getShareVideo = catchAsync(async (req, res) => {
    const { videoId } = req.params;

    const video = await Video.findById(videoId);
    if (!video) {
        return res.status(404).send('<html><body><h1>Video not found</h1></body></html>');
    }

    const shareUrl = `https://api.creepy-shorts.com/shorts/${videoId}`;
    const appScheme = `creepyshorts://shorts/${videoId}`;
    const thumbnail = video.thumbnailUrl; // database থেকে
    const title = video.title || 'Creepy Shorts';

    const html = `<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>${escapeHtml(title)} - Creepy Shorts</title>
    <meta name="description" content="Watch ${escapeHtml(title)} on Creepy Shorts">

    <meta property="og:type" content="video.other">
    <meta property="og:url" content="${shareUrl}">
    <meta property="og:title" content="${escapeHtml(title)}">
    <meta property="og:description" content="Watch this video on Creepy Shorts">
    <meta property="og:image" content="${thumbnail}">
    <meta property="og:image:width" content="1200">
    <meta property="og:image:height" content="630">
    <meta property="og:site_name" content="Creepy Shorts">

    <meta name="twitter:card" content="summary_large_image">
    <meta name="twitter:title" content="${escapeHtml(title)}">
    <meta name="twitter:image" content="${thumbnail}">

    <meta name="apple-itunes-app" content="app-id=6758427319, app-argument=${appScheme}">
</head>
<body>
    <h1>${escapeHtml(title)}</h1>
    <p>Opening in Creepy Shorts...</p>
    <script>
        var isAndroid = /android/i.test(navigator.userAgent);
        var isIOS = /iPhone|iPad|iPod/i.test(navigator.userAgent);
        if (isAndroid) {
            window.location.href = "intent://shorts/${videoId}#Intent;scheme=creepyshorts;package=com.rubengalindo.creepyshorts;end";
        } else if (isIOS) {
            window.location.href = "${appScheme}";
        }
    </script>
</body>
</html>`;

    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    res.send(html);
});
```

> **Note:** `escapeHtml()` দিয়ে XSS prevent করুন। EJS template ব্যবহার করলে আরও clean হবে — project-এ EJS already configured আছে (`creepy-short-main/src/app.ts` line 76-77)।

---

## App Team-কে যা বলা যাবে না

Backend team যদি বলে *"এটা app-এ fix করো"*, নিচের points দিয়ে clarify করুন:

| Backend বলে | সত্যি কী |
|-------------|----------|
| "App থেকে thumbnail পাঠাও" | WhatsApp app-কে image পাঠায় না — URL crawl করে server থেকে নেয় |
| "Share Plus plugin ঠিক করো" | `share_plus` শুধু text share করে — এটা ঠিক আছে |
| "Deep link app-এ handle করো" | App ইতিমধ্যে handle করছে — `deep_link_service.dart` |
| "og:image app code-এ add করো" | `og:image` শুধু HTML server page-এ থাকে, Flutter code-এ নয় |
| "Universal link app-এ setup করো" | App + server `.well-known` দুটোই done — preview আলাদা issue |

---

## Verification Checklist (Backend deploy-এর পর)

Backend team deploy করার পর এই checklist follow করুন:

- [ ] Browser-এ `https://api.creepy-shorts.com/shorts/{validVideoId}` খুললে HTML page দেখায় (JSON নয়)
- [ ] Page source-এ `og:image` tag আছে এবং URL সঠিক
- [ ] `og:image` URL browser-এ খুললে image load হয় (public access)
- [ ] [Facebook Sharing Debugger](https://developers.facebook.com/tools/debug/)-এ scrape করলে image দেখায়
- [ ] WhatsApp-এ নতুন link share করলে thumbnail দেখায়
- [ ] Link tap করলে mobile-এ app খোলে (deep link কাজ করছে)
- [ ] App না থাকলে Play Store / App Store link দেখায়

### Quick test command

```bash
curl -A "WhatsApp/2.0" "https://api.creepy-shorts.com/shorts/YOUR_VIDEO_ID" | grep "og:image"
```

Output-এ `og:image` tag থাকলে ঠিক আছে। খালি হলে এখনো fix হয়নি।

---

## Related Files (Reference)

| File | Purpose |
|------|---------|
| `lib/features/shorts/widgets/share_bottom_sheet.dart` | App share UI + URL generation |
| `lib/core/services/deep_link_service.dart` | App deep link handler |
| `creepy-short-main/src/app.ts` | Server route `/shorts/:videoId` |
| `creepy-short-main/src/app/modules/videoManagement/videoManagement.controller.ts` | Controller — **এখানে fix করতে হবে** |
| `server_config/server_example.js` | সঠিক HTML + OG implementation example |
| `web_fallback/index.html` | Static fallback page (OG tags আছে কিন্তু dynamic নয়) |

---

## FAQ

### Q: App team আর কিছু করতে হবে?

**না।** Share URL, deep link receive, platform config — সব done। শুধু backend fix হলে automatically কাজ করবে।

### Q: `creepy-shorts.com` Next.js site-এর কাজ কী?

যদি redirect সেখানে যায়, সেখানেও dynamic metadata লাগবে। নাহলে redirect বন্ধ করে সব `api.creepy-shorts.com`-এ handle করুন (সহজ option)।

### Q: Thumbnail Bunny CDN-এ আছে — কাজ করবে?

হ্যাঁ, যতক্ষণ URL publicly accessible এবং direct image return করে। `thumbnailUrl` field-এর full HTTPS URL `og:image`-এ দিন।

### Q: পুরনো shared link-এ thumbnail কখন দেখাবে?

WhatsApp cache করে। Fix deploy-এর পর Facebook Sharing Debugger দিয়ে "Scrape Again" করলে নতুন preview আসবে। User-দের নতুন করে share করতে হতে পারে।

---

## Contact / Ownership

| Area | Owner | Action needed |
|------|-------|---------------|
| Link preview (og:image) | **Backend** | `/shorts/:videoId` HTML + OG tags |
| Deep link redirect | **Backend** | HTML body-তে app redirect |
| `.well-known` files | **Backend** | ✅ Already done |
| Share button + URL | **App (Flutter)** | ✅ Already done |
| Deep link receive in app | **App (Flutter)** | ✅ Already done |

---

*Document created: June 2026*  
*For questions about app-side implementation, contact Flutter/App team.*  
*For link preview and server-side deep link pages, Backend team is responsible.*
