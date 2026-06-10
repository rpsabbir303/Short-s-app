import mongoose from 'mongoose';
import colors from 'colors';
import config from '../config';
import { MovieModel } from '../app/modules/movieManagement/movieManagement.model';

/**
 * Backfill categoryIds / categories for movies that only have legacy categoryId.
 * Run: npm run migrate:category-ids
 */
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
