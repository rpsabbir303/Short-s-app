import mongoose from 'mongoose';
import colors from 'colors';
import config from '../config';
import { logger } from '../shared/logger';
import { User } from '../app/modules/user/user.model';
import { USER_ROLES } from '../enums/user';

/** Active test user for local app login — does not delete other users. */
const TEST_USER = {
     name: 'Test User',
     email: 'testuser@creepy.dev',
     password: 'Test@1234',
     role: USER_ROLES.USER,
     status: 'active' as const,
     verified: true,
     isSubscribed: true,
     hasAccess: true,
     isDeleted: false,
};

async function seedTestUser() {
     await mongoose.connect(config.database_url as string);

     const existing = await User.findOne({ email: TEST_USER.email }).select('+password');

     if (existing) {
          existing.name = TEST_USER.name;
          existing.role = TEST_USER.role;
          existing.status = TEST_USER.status;
          existing.verified = TEST_USER.verified;
          existing.isSubscribed = TEST_USER.isSubscribed;
          existing.hasAccess = TEST_USER.hasAccess;
          existing.isDeleted = TEST_USER.isDeleted;
          existing.password = TEST_USER.password;
          await existing.save();
          logger.info(colors.green(`✅ Test user updated: ${TEST_USER.email}`));
     } else {
          await User.create(TEST_USER);
          logger.info(colors.green(`✅ Test user created: ${TEST_USER.email}`));
     }

     logger.info(colors.cyan(`   Password: ${TEST_USER.password}`));
     logger.info(colors.cyan(`   Status: active | verified | subscribed`));
}

seedTestUser()
     .catch((err) => {
          logger.error(colors.red('Test user seed failed:'), err);
          process.exit(1);
     })
     .finally(async () => {
          await mongoose.disconnect();
     });
