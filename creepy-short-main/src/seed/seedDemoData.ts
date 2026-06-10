import mongoose from 'mongoose';
import colors from 'colors';
import config from '../config';
import { logger } from '../shared/logger';
import { Category } from '../app/modules/category/category.model';
import { MovieModel } from '../app/modules/movieManagement/movieManagement.model';
import { SeasonModel } from '../app/modules/seasonManagement/seasonManagement.model';
import { Video } from '../app/modules/videoManagement/videoManagement.model';
import { Trailer } from '../app/modules/trailer/trailer.model';
import { ReminderModel } from '../app/modules/reminder/reminder.model';
import { AdManagement } from '../app/modules/adManagement/adManagement.model';
import { Faq } from '../app/modules/faq/faq.model';
import Settings from '../app/modules/settings/settings.model';
import { DynamicContent } from '../app/modules/websiteLogo/dynamicContent.model';
import { Package } from '../app/modules/package/package.model';
import { User } from '../app/modules/user/user.model';

const DEMO_VIDEO = 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4';
const DEMO_THUMB = (seed: string) => `https://picsum.photos/seed/${seed}/720/1280`;
const DEMO_LIB = 'demo-library';

async function clearContentCollections() {
     await Promise.all([
          Category.deleteMany({}),
          MovieModel.deleteMany({}),
          SeasonModel.deleteMany({}),
          Video.deleteMany({}),
          Trailer.deleteMany({}),
          ReminderModel.deleteMany({}),
          AdManagement.deleteMany({}),
          Faq.deleteMany({}),
          DynamicContent.deleteMany({}),
          Package.deleteMany({}),
     ]);
     await Settings.deleteMany({});
}

async function seedDemoData() {
     const admin = await User.findOne({ role: 'SUPER_ADMIN' });
     if (!admin) {
          throw new Error('No SUPER_ADMIN user. Run: npm run seed');
     }

     const adminId = admin._id;

     // Categories
     const categoryNames = ['Horror', 'Thriller', 'Mystery', 'Supernatural'];
     const categories = await Category.insertMany(categoryNames.map((name) => ({ name, status: 'active' })));

     // Movies — categoryIndexes = category tabs where the same series appears
     const moviePayloads: Array<{
          title: string;
          genre: string;
          tags: string[];
          accent: string;
          seed: string;
          categoryIndexes: number[];
     }> = [
          {
               title: '[DEMO] Multi-Category — Stairs of Terror',
               genre: 'Horror',
               tags: ['demo', 'multi-category'],
               accent: '#8B0000',
               seed: 'stairs-multi',
               categoryIndexes: [0, 1],
          },
          {
               title: '[DEMO] Multi-Category — Human Beast',
               genre: 'Thriller',
               tags: ['demo', 'multi-category'],
               accent: '#4A148C',
               seed: 'beast-multi',
               categoryIndexes: [1, 2, 3],
          },
          { title: 'The Mayan Mummies', genre: 'Mystery', tags: ['mummy'], accent: '#E65100', seed: 'mummy', categoryIndexes: [2] },
          { title: 'The Guardian of the Threshold', genre: 'Supernatural', tags: ['guardian'], accent: '#1B5E20', seed: 'guardian', categoryIndexes: [3] },
          {
               title: 'Whispers in the Dark',
               genre: 'Horror',
               tags: ['whisper', 'ghost'],
               accent: '#263238',
               seed: 'whisper',
               categoryIndexes: [0, 3],
          },
     ];

     const movies = [];
     const multiCategoryTitles: string[] = [];
     for (let i = 0; i < moviePayloads.length; i++) {
          const m = moviePayloads[i];
          const selectedCategories = m.categoryIndexes.map((idx) => categories[idx]);
          const primary = selectedCategories[0];
          const categoryIds = selectedCategories.map((c) => c._id);
          const categoryNames = selectedCategories.map((c) => c.name);
          if (selectedCategories.length > 1) {
               multiCategoryTitles.push(`${m.title} → ${categoryNames.join(', ')}`);
          }
          const movie = await MovieModel.create({
               title: m.title,
               category: primary.name,
               categoryId: primary._id,
               categoryIds,
               categories: categoryNames,
               genre: m.genre,
               tags: m.tags,
               description: `Demo description for ${m.title}. A chilling story for local testing.`,
               accentColor: m.accent,
               thumbnail: DEMO_THUMB(m.seed),
               status: i % 2 === 0 ? 'Ongoing' : 'Completed',
               totalViews: Math.floor(Math.random() * 5000) + 100,
               rating: Number((3.5 + Math.random() * 1.5).toFixed(1)),
               releaseDate: new Date(),
               isReleased: true,
               isDeleted: false,
          });
          movies.push(movie);
     }

     // Seasons + episode videos
     let videoCount = 0;
     for (const movie of movies) {
          const season = await SeasonModel.create({
               title: `${movie.title} — Season 1`,
               seasonNumber: 1,
               movieId: movie._id,
               description: 'Season 1 demo episodes',
          });

          for (let ep = 1; ep <= 3; ep++) {
               await Video.create({
                    title: `${movie.title} — Episode ${ep}`,
                    description: `Episode ${ep} demo content`,
                    duration: 120 + ep * 30,
                    videoUrl: DEMO_VIDEO,
                    videoId: `demo-${movie._id}-s1-e${ep}`,
                    libraryId: DEMO_LIB,
                    thumbnailUrl: DEMO_THUMB(`${movie.title}-ep${ep}`),
                    movieId: movie._id,
                    seasonId: season._id,
                    episodeNumber: ep,
                    views: ep * 50,
                    likes: ep * 10,
                    downloadUrls: DEMO_VIDEO,
                    isDeleted: false,
               });
               videoCount++;
          }
     }

     // Shorts (no season — vertical feed)
     const shortTitles = ['Midnight Knock', 'Shadow Figure', 'The Last Door', 'Cold Breath', 'Empty Hall'];
     for (let i = 0; i < shortTitles.length; i++) {
          await Video.create({
               title: shortTitles[i],
               description: 'Short horror clip for demo',
               duration: 45,
               videoUrl: DEMO_VIDEO,
               videoId: `demo-short-${i + 1}`,
               libraryId: DEMO_LIB,
               thumbnailUrl: DEMO_THUMB(`short-${i}`),
               movieId: movies[i % movies.length]._id,
               views: 200 + i * 30,
               likes: 20 + i * 5,
               downloadUrls: DEMO_VIDEO,
               isDeleted: false,
          });
          videoCount++;
     }

     // Trailers
     for (let i = 0; i < 3; i++) {
          const movie = movies[i];
          await Trailer.create({
               title: `${movie.title} — Official Trailer`,
               duration: '1:30',
               color: movie.accentColor,
               contentName: movie.title,
               description: 'Official trailer demo',
               videoUrl: DEMO_VIDEO,
               videoId: `demo-trailer-${i + 1}`,
               libraryId: DEMO_LIB,
               thumbnailUrl: DEMO_THUMB(`trailer-${i}`),
               status: 'active',
               views: 100,
               downloadUrls: DEMO_VIDEO,
               uploadedBy: adminId,
          });
     }

     // Reminders (global active list for users)
     const reminderNames = ['New Episode Tonight', 'VIP Premiere', 'Weekly Horror Drop'];
     for (let i = 0; i < reminderNames.length; i++) {
          await ReminderModel.create({
               userId: adminId,
               thumbnail: DEMO_THUMB(`reminder-${i}`),
               name: reminderNames[i],
               description: 'Tap to watch when it goes live',
               reminderTime: new Date(Date.now() + (i + 1) * 3600000),
               status: 'active',
          });
     }

     // Ads
     for (let i = 1; i <= 2; i++) {
          await AdManagement.create({
               name: `Demo Ad ${i}`,
               videoUrl: DEMO_VIDEO,
               videoId: `demo-ad-${i}`,
               libraryId: DEMO_LIB,
               views: 0,
               downloadUrls: DEMO_VIDEO,
               uploadedBy: adminId,
          });
     }

     // FAQ
     await Faq.insertMany([
          { question: 'How do I watch shorts?', answer: 'Open the Shorts tab and swipe vertically.' },
          { question: 'What is VIP?', answer: 'VIP unlocks all episodes and exclusive content.' },
          { question: 'How to bookmark?', answer: 'Tap the bookmark icon on any video.' },
     ]);

     // Settings
     await Settings.create({
          privacyPolicy: '<p>Demo privacy policy for local testing.</p>',
          aboutUs: '<p>Creepy Shorts — demo build.</p>',
          support: 'support@localhost.dev',
          termsOfService: '<p>Demo terms of service.</p>',
          userAgreement: '<p>Demo user agreement.</p>',
     });

     // Login slider images
     await DynamicContent.create({
          key: 'login',
          type: 'image',
          images: [DEMO_THUMB('login-1'), DEMO_THUMB('login-2'), DEMO_THUMB('login-3')],
     });

     // Package (skip if validation fails — need google or apple product id)
     try {
          await Package.create({
               name: 'Premium Monthly',
               description: 'Full access to all episodes',
               price: 9.99,
               duration: '1 month',
               paymentType: 'Monthly',
               googleProductId: 'premium_monthly_demo',
               status: 'active',
          });
     } catch {
          logger.warn(colors.yellow('Package seed skipped (validation)'));
     }

     // Give demo users subscription access
     await User.updateMany({}, { $set: { isSubscribed: true, hasAccess: true } });

     logger.info(colors.green(`✅ Demo data seeded:`));
     logger.info(colors.cyan(`   Categories: ${categories.length}`));
     logger.info(colors.cyan(`   Movies: ${movies.length}`));
     logger.info(colors.cyan(`   Videos: ${videoCount} (+ ${shortTitles.length} shorts)`));
     logger.info(colors.cyan(`   Trailers: 3 | Reminders: 3 | FAQs: 3`));
     if (multiCategoryTitles.length > 0) {
          logger.info(colors.magenta('   Multi-category series (same ID in multiple tabs):'));
          multiCategoryTitles.forEach((line) => logger.info(colors.magenta(`     • ${line}`)));
     }
}

async function main() {
     try {
          await mongoose.connect(config.database_url as string);
          logger.info(colors.cyan('🌱 Seeding demo content (users kept)...'));

          await clearContentCollections();
          await seedDemoData();

          logger.info(colors.green('🎉 Demo seed complete! Restart app or pull-to-refresh.'));
          logger.info(colors.yellow('💡 Tip: redis cache clear — docker exec redis redis-cli FLUSHDB'));
     } catch (error) {
          logger.error(colors.red('Demo seed failed:'), error);
          process.exit(1);
     } finally {
          await mongoose.disconnect();
     }
}

main();
