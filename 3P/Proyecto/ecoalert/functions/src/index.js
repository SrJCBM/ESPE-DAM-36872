import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { onDocumentCreated } from 'firebase-functions/v2/firestore';

import { activeReports, alertCriticalPoints, pushNotification } from './handlers.js';

initializeApp();
const services = { db: getFirestore(), messaging: getMessaging() };

export const enviarAviso = onDocumentCreated(
  'users/{userId}/notifications/{notificationId}',
  (event) => pushNotification(services, event.data),
);

export const detectarPuntoCritico = onDocumentCreated(
  'reports/{reportId}',
  async () => alertCriticalPoints(services, (await activeReports(services.db).get()).docs),
);
