import * as admin from 'firebase-admin';
import config from '../config';
import { logger } from '../shared/logger';

const hasFirebaseCredentials =
     Boolean(config.firebase.projectId) &&
     Boolean(config.firebase.clientEmail) &&
     Boolean(config.firebase.privateKey);

if (hasFirebaseCredentials && admin.apps.length === 0) {
     admin.initializeApp({
          credential: admin.credential.cert({
               projectId: config.firebase.projectId!,
               clientEmail: config.firebase.clientEmail!,
               privateKey: config.firebase.privateKey!.replace(/\\n/g, '\n'),
          }),
     });
} else if (!hasFirebaseCredentials) {
     logger.warn(
          'Firebase Admin skipped (set FIREBASE_PROJECT_ID, FIREBASE_CLIENT_EMAIL, FIREBASE_PRIVATE_KEY in .env for push/Google token verify)',
     );
}

export default admin;