const fs = require('fs');
const path = require('path');

const saveTokensScript = {
  listen: 'test',
  script: {
    exec: [
      'const j = pm.response.json();',
      'if (j?.data?.accessToken) pm.environment.set("accessToken", j.data.accessToken);',
      'if (j?.data?.refreshToken) pm.environment.set("refreshToken", j.data.refreshToken);',
      'if (j?.data?.verifyToken) pm.environment.set("resetToken", j.data.verifyToken);',
    ],
    type: 'text/javascript',
  },
};

const bearer = {
  type: 'bearer',
  bearer: [{ key: 'token', value: '{{accessToken}}', type: 'string' }],
};

function req(name, method, urlPath, opts = {}) {
  const headers = [...(opts.headers || [])];
  if (opts.extraHeaders) headers.push(...opts.extraHeaders);
  const item = {
    name,
    request: {
      method,
      header: headers,
      url: {
        raw: '{{apiUrl}}' + urlPath + (opts.query ? '?' + opts.query : ''),
        host: ['{{apiUrl}}'],
        path: urlPath.replace(/^\//, '').split('/'),
      },
      description: opts.desc || '',
    },
  };
  if (opts.auth === false) item.request.auth = { type: 'noauth' };
  else if (opts.auth !== 'inherit') item.request.auth = bearer;
  if (opts.body) {
    item.request.header.push({ key: 'Content-Type', value: 'application/json' });
    item.request.body = { mode: 'raw', raw: JSON.stringify(opts.body, null, 2) };
  }
  if (opts.saveToken) item.event = [saveTokensScript];
  return item;
}

function folder(name, items, desc) {
  return { name, description: desc || '', item: items };
}

const collection = {
  info: {
    _postman_id: 'creepy-shorts-api-collection',
    name: 'Creepy Shorts API',
    description:
      'Complete API collection for Creepy Shorts backend.\n\n**Setup**\n1. Import `Creepy_Shorts_Local.postman_environment.json`\n2. Select environment **Creepy Shorts — Local**\n3. Run **02 — Auth → Login** (after `npm run seed`)\n4. `accessToken` saves automatically\n\n**Variables:** `{{apiUrl}}` = http://localhost:5000/api/v1',
    schema: 'https://schema.getpostman.com/json/collection/v2.1.0/collection.json',
  },
  auth: bearer,
  variable: [
    { key: 'baseUrl', value: 'http://localhost:5000' },
    { key: 'apiUrl', value: 'http://localhost:5000/api/v1' },
  ],
  item: [
    folder('01 — Health & Root', [
      {
        name: 'Health Check',
        request: {
          method: 'GET',
          header: [],
          auth: { type: 'noauth' },
          url: { raw: '{{baseUrl}}/health', host: ['{{baseUrl}}'], path: ['health'] },
          description: 'Server health — no auth',
        },
      },
      {
        name: 'Root Welcome',
        request: {
          method: 'GET',
          header: [],
          auth: { type: 'noauth' },
          url: { raw: '{{baseUrl}}/', host: ['{{baseUrl}}'], path: [''] },
        },
      },
    ]),
    folder(
      '02 — Auth (Public)',
      [
        req('Register', 'POST', '/users/register', {
          auth: false,
          body: { name: 'Test User', email: 'test@example.com', password: 'password123', phone: '' },
          desc: 'OTP sent to email',
        }),
        req('Verify Email', 'POST', '/auth/verify-email', {
          auth: false,
          body: { email: 'test@example.com', oneTimeCode: 123456 },
          saveToken: true,
        }),
        req('Login', 'POST', '/auth/login', {
          auth: false,
          body: { email: 'superadmin@gmail.com', password: 'password@' },
          saveToken: true,
          desc: 'Run npm run seed first',
        }),
        req('Resend OTP', 'POST', '/auth/resend-otp', { auth: false, body: { email: 'test@example.com' } }),
        req('Forget Password', 'POST', '/auth/forget-password', { auth: false, body: { email: 'test@example.com' } }),
        req('Reset Password', 'POST', '/auth/reset-password', {
          auth: false,
          body: { newPassword: 'newpassword123', confirmPassword: 'newpassword123' },
          extraHeaders: [{ key: 'token', value: '{{resetToken}}' }],
        }),
        req('Refresh Token', 'POST', '/auth/refresh-token', {
          auth: false,
          extraHeaders: [{ key: 'refreshtoken', value: '{{refreshToken}}' }],
          saveToken: true,
        }),
        req('Google Login (Firebase)', 'POST', '/auth/google-login', {
          auth: false,
          body: { token: 'FIREBASE_ID_TOKEN', deviceToken: 'optional' },
        }),
        req('Google OAuth Start', 'GET', '/auth/google', { auth: false }),
        req('Facebook OAuth Start', 'GET', '/auth/facebook', { auth: false }),
      ],
      'No Bearer token required',
    ),
    folder('03 — Auth (Protected)', [
      req('Change Password', 'POST', '/auth/change-password', {
        body: { currentPassword: 'password@', newPassword: 'newpassword123', confirmPassword: 'newpassword123' },
      }),
      req('Dashboard Forget Password', 'POST', '/auth/dashboard/forget-password', { body: { email: 'admin@example.com' } }),
      req('Dashboard Reset Password', 'POST', '/auth/dashboard/reset-password', {
        body: { newPassword: 'newpassword123', confirmPassword: 'newpassword123' },
      }),
    ]),
    folder('04 — Users (App)', [
      req('Get Profile', 'GET', '/users/profile'),
      req('Update Profile (JSON)', 'PATCH', '/users/profile', { body: { name: 'Updated Name' }, desc: 'For image: use Body → form-data in Postman' }),
      req('Get Recently Viewed', 'GET', '/users/recently-viewed'),
      req('Add Recently Viewed', 'POST', '/users/add-recently-viewed/{{videoId}}'),
      req('Delete Account', 'DELETE', '/users/delete-account'),
      req('Find User By ID', 'GET', '/users/find/id/{{userId}}'),
      req('Find User By Email', 'GET', '/users/find/email/test@example.com'),
      req('Find User By Google ID', 'GET', '/users/find/google/GOOGLE_ID'),
      req('Find User By Facebook ID', 'GET', '/users/find/facebook/FACEBOOK_ID'),
      req('Get All Users', 'GET', '/users/all', { query: 'page=1&limit=10' }),
      req('Get Users By Role', 'GET', '/users/role/USER', { query: 'page=1&limit=10' }),
      req('Get OAuth Users', 'GET', '/users/oauth', { query: 'provider=google' }),
      req('Get Local Users', 'GET', '/users/local', { query: 'page=1&limit=10' }),
      req('Search Users', 'GET', '/users/search', { query: 'q=test&page=1&limit=10' }),
      req('User Stats', 'GET', '/users/stats'),
      req('Link OAuth', 'POST', '/users/{{userId}}/link-oauth', { body: { provider: 'google', providerId: '123' } }),
      req('Unlink OAuth', 'POST', '/users/{{userId}}/unlink-oauth', { body: { provider: 'google' } }),
      req('Create Admin', 'POST', '/users/admin', { body: { name: 'Admin', email: 'admin2@example.com', password: 'password123' } }),
    ]),
    folder('05 — User Management', [
      req('List Users', 'GET', '/user-management', { query: 'page=1&limit=10' }),
      req('Get Single User', 'GET', '/user-management/{{userId}}'),
      req('Update Status', 'PATCH', '/user-management/status/{{userId}}', { body: { status: 'active' } }),
      req('Delete User', 'DELETE', '/user-management/delete/{{userId}}'),
    ]),
    folder('06 — Admin', [
      req('Create Admin', 'POST', '/admin/create-admin', { body: { name: 'Admin', email: 'newadmin@example.com', password: 'password123' } }),
      req('Get Admins', 'GET', '/admin/get-admin'),
      req('Update Admin', 'PATCH', '/admin/update-admin/{{adminId}}', { body: { name: 'Updated' } }),
      req('Delete Admin', 'DELETE', '/admin/{{adminId}}'),
    ]),
    folder('07 — Settings', [
      req('Get Settings', 'GET', '/settings', { auth: false }),
      req('Update Settings', 'PUT', '/settings', { body: { siteName: 'Creepy Shorts' } }),
    ]),
    folder('08 — Categories', [
      req('Get Categories', 'GET', '/category'),
      req('Get All (Admin)', 'GET', '/category/all'),
      req('Create', 'POST', '/category/create', { body: { name: 'Horror' } }),
      req('Update', 'PATCH', '/category/{{categoryId}}', { body: { name: 'Thriller' } }),
      req('Delete', 'DELETE', '/category/{{categoryId}}'),
    ]),
    folder('09 — Movies', [
      req('Get Movies For User', 'GET', '/movies/get-movies-for-user', { query: 'page=1&limit=10' }),
      req('Date Filter', 'GET', '/movies/get-movies-for-user-with-date-filter'),
      req('New Release', 'GET', '/movies/new-release'),
      req('Most Popular', 'GET', '/movies/most-popular'),
      req('Movie With Seasons', 'GET', '/movies/get-movies-with-seasons/{{movieId}}'),
      req('Single Movie For User', 'GET', '/movies/get-single-movie-for-user/{{movieId}}'),
      req('All Movies (Admin)', 'GET', '/movies/get-movies', { query: 'page=1&limit=10' }),
      req('Get Movie (Admin)', 'GET', '/movies/get-movie/{{movieId}}'),
      req('Create Movie', 'POST', '/movies/create', { desc: 'form-data: thumbnail + fields' }),
      req('Update Movie', 'PUT', '/movies/update-movie/{{movieId}}'),
      req('Delete Movie', 'DELETE', '/movies/delete-movie/{{movieId}}'),
    ]),
    folder('10 — Seasons', [
      req('Create', 'POST', '/season-management/create', { body: { title: 'Season 1', movieId: '{{movieId}}', seasonNumber: 1 } }),
      req('Get All', 'GET', '/season-management/get-seasons'),
      req('Get By ID', 'GET', '/season-management/get-season/{{seasonId}}'),
      req('By Movie', 'GET', '/season-management/get-seasons-by-movie/{{movieId}}'),
      req('Update', 'PUT', '/season-management/update-season/{{seasonId}}', { body: { title: 'S1' } }),
      req('Delete', 'DELETE', '/season-management/delete-season/{{seasonId}}'),
    ]),
    folder('11 — Videos', [
      req('Shorts Videos', 'GET', '/video/shorts-videos', { query: 'page=1&limit=10' }),
      req('Season Videos (User)', 'GET', '/video/all-season-videos-by/{{seasonId}}'),
      req('Single Video (User)', 'GET', '/video/single-video-for-user/{{videoId}}'),
      req('Share URL', 'GET', '/video/generate-share-url/{{videoId}}'),
      req('All By Season (Admin)', 'GET', '/video/get-all-videos/{{seasonId}}', { query: 'page=1&limit=10' }),
      req('Single (Admin)', 'GET', '/video/single/{{videoId}}'),
      req('Create', 'POST', '/video/create', { body: { title: 'Ep 1', seasonId: '{{seasonId}}' } }),
      req('Update', 'PATCH', '/video/update/{{videoId}}', { body: { title: 'Updated' } }),
      req('Delete', 'DELETE', '/video/delete/{{videoId}}'),
      req('Generate Upload URL', 'POST', '/video/generate-upload-url', { body: { fileName: 'v.mp4', contentType: 'video/mp4' } }),
      req('Upload Thumbnail', 'POST', '/video/{{videoId}}/thumbnail', { desc: 'form-data file' }),
    ]),
    folder('12 — Trailers', [
      req('All Trailers (User)', 'GET', '/trailer/all-trailers'),
      req('Trailer For User', 'GET', '/trailer/trailer-for-user/{{trailerId}}'),
      req('All (Admin)', 'GET', '/trailer/'),
      req('Single', 'GET', '/trailer/single/{{trailerId}}'),
      req('Create', 'POST', '/trailer/create', { body: { title: 'Trailer' } }),
      req('Update', 'PATCH', '/trailer/update/{{trailerId}}'),
      req('Delete', 'DELETE', '/trailer/delete/{{trailerId}}'),
      req('Upload URL', 'POST', '/trailer/generate-upload-url', { body: { fileName: 't.mp4' } }),
    ]),
    folder('13 — Bookmarks', [
      req('Toggle', 'POST', '/bookmark/toggle', { body: { referenceId: '{{videoId}}', referenceType: 'video' } }),
      req('Get All', 'GET', '/bookmark', { query: 'referenceType=video' }),
      req('User Bookmarks', 'GET', '/bookmark/user'),
      req('Delete', 'DELETE', '/bookmark/{{videoId}}'),
    ]),
    folder('14 — Likes', [
      req('Toggle Like', 'POST', '/like/toggle', { body: { videoId: '{{videoId}}' } }),
      req('Remove Like', 'DELETE', '/like/removed/{{videoId}}'),
    ]),
    folder('15 — FAQ', [
      req('Get FAQs', 'GET', '/faq'),
      req('Create', 'POST', '/faq', { body: { question: 'Q?', answer: 'A.' } }),
      req('Update', 'PATCH', '/faq/{{faqId}}', { body: { question: 'Q2?', answer: 'A2.' } }),
      req('Delete', 'DELETE', '/faq/{{faqId}}'),
    ]),
    folder('16 — Feedback', [
      req('Create', 'POST', '/feedback/create', { body: { rating: 5, comment: 'Great!' } }),
      req('Get All', 'GET', '/feedback/'),
      req('Delete One', 'DELETE', '/feedback/FEEDBACK_ID'),
      req('Delete All', 'DELETE', '/feedback/delete-all'),
    ]),
    folder('17 — Packages', [
      req('List (Admin)', 'GET', '/package'),
      req('User Package', 'GET', '/package/users-package'),
      req('Create', 'POST', '/package', { body: { name: 'Premium', description: 'Full', price: 9.99, duration: '1 month', paymentType: 'Monthly' } }),
      req('Update', 'PATCH', '/package/{{packageId}}', { body: { name: 'Pro' } }),
      req('Delete', 'DELETE', '/package/{{packageId}}'),
    ]),
    folder('18 — Reminders', [
      req('For User', 'GET', '/reminder/for-user'),
      req('All (Admin)', 'GET', '/reminder/'),
      req('Single', 'GET', '/reminder/get-single/{{reminderId}}'),
      req('Create', 'POST', '/reminder/create', { desc: 'form-data + thumbnail' }),
      req('Update', 'PUT', '/reminder/update/{{reminderId}}'),
      req('Delete', 'DELETE', '/reminder/delete/{{reminderId}}'),
    ]),
    folder('19 — Ads', [
      req('Random Ad', 'GET', '/ad/random-ad', { auth: false }),
      req('All (User)', 'GET', '/ad/all-adds'),
      req('For User', 'GET', '/ad/add-for-user/{{adId}}'),
      req('All (Admin)', 'GET', '/ad-management/'),
      req('Single', 'GET', '/ad/single/{{adId}}'),
      req('Create', 'POST', '/ad/create', { body: { title: 'Ad' } }),
      req('Update', 'PATCH', '/ad/update/{{adId}}'),
      req('Delete', 'DELETE', '/ad/delete/{{adId}}'),
    ]),
    folder('20 — Notifications', [
      req('User List', 'GET', '/notification'),
      req('Admin List', 'GET', '/notification/admin'),
      req('Mark All Read', 'PATCH', '/notification'),
      req('Mark One Read', 'PATCH', '/notification/{{notificationId}}/read'),
      req('Fake (Test)', 'POST', '/notification/fake', { body: { title: 'Hi', body: 'Test' } }),
    ]),
    folder('21 — Subscriptions', [
      req('List', 'GET', '/subscription', { query: 'page=1&limit=10' }),
      req('Details', 'GET', '/subscription/details'),
      req('Check Access', 'GET', '/subscription/check-access'),
      req('Transactions', 'GET', '/subscription/transaction-history'),
      req('IAP Purchase', 'POST', '/subscription/create-iap-subscription', {
        body: { provider: 'google', productId: 'id', purchaseToken: 'token', price: 9.99, packageName: 'com.rubengalindo.creepyshorts' },
      }),
    ]),
    folder('22 — Dynamic Content', [
      req('By Key (Public)', 'GET', '/dynamic-content/key/login', { auth: false }),
      req('By Category', 'GET', '/dynamic-content/category/home', { auth: false }),
      req('All (Admin)', 'GET', '/dynamic-content/'),
      req('Upload', 'POST', '/dynamic-content/upload', { desc: 'form-data images' }),
      req('Delete Key', 'DELETE', '/dynamic-content/login_slider'),
    ]),
    folder('23 — Dashboard', [
      req('Overview', 'GET', '/dashboard/overview'),
      req('User Growth', 'GET', '/dashboard/user-growth'),
      req('Top Watched', 'GET', '/dashboard/top-watched'),
      req('Production Report', 'GET', '/dashboard/production-report'),
    ]),
    folder('24 — FCM', [
      req('Save Device Token', 'POST', '/fcmToken/save-device-token', {
        body: { fcmToken: 'FCM_TOKEN', deviceId: 'uuid', deviceType: 'android' },
      }),
    ]),
    folder('25 — Deep Links & Webhooks', [
      {
        name: 'Share Video Page',
        request: {
          method: 'GET',
          auth: { type: 'noauth' },
          header: [],
          url: { raw: '{{baseUrl}}/shorts/{{videoId}}', host: ['{{baseUrl}}'], path: ['shorts', '{{videoId}}'] },
        },
      },
      {
        name: 'Apple AASA',
        request: {
          method: 'GET',
          auth: { type: 'noauth' },
          header: [],
          url: { raw: '{{baseUrl}}/.well-known/apple-app-site-association', host: ['{{baseUrl}}'], path: ['.well-known', 'apple-app-site-association'] },
        },
      },
      {
        name: 'Android Asset Links',
        request: {
          method: 'GET',
          auth: { type: 'noauth' },
          header: [],
          url: { raw: '{{baseUrl}}/.well-known/assetlinks.json', host: ['{{baseUrl}}'], path: ['.well-known', 'assetlinks.json'] },
        },
      },
      {
        name: 'Apple IAP Webhook',
        request: {
          method: 'POST',
          auth: { type: 'noauth' },
          header: [{ key: 'Content-Type', value: 'application/json' }],
          body: { mode: 'raw', raw: '{}' },
          url: { raw: '{{baseUrl}}/api/v1/webhooks/apple', host: ['{{baseUrl}}'], path: ['api', 'v1', 'webhooks', 'apple'] },
        },
      },
      {
        name: 'Google IAP Webhook',
        request: {
          method: 'POST',
          auth: { type: 'noauth' },
          header: [{ key: 'Content-Type', value: 'application/json' }],
          body: { mode: 'raw', raw: '{}' },
          url: { raw: '{{baseUrl}}/api/v1/webhooks/google', host: ['{{baseUrl}}'], path: ['api', 'v1', 'webhooks', 'google'] },
        },
      },
    ]),
  ],
};

const out = path.join(__dirname, 'Creepy_Shorts_API.postman_collection.json');
fs.writeFileSync(out, JSON.stringify(collection, null, 2));
console.log('Created:', out);
console.log('Folders:', collection.item.length);
