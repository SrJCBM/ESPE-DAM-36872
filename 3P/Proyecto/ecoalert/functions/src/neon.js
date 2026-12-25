/**
 * Función de Neon: conecta el servidor de EcoAlert con Firebase y con el
 * almacenamiento de archivos. Neon entrega las variables AWS_* del bucket.
 */
import { GetObjectCommand, PutObjectCommand, S3Client } from '@aws-sdk/client-s3';
import { cert, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { initializeFirestore } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';

import { createApi } from './api.js';

const account = JSON.parse(
  Buffer.from(process.env.FIREBASE_SERVICE_ACCOUNT, 'base64').toString('utf8'),
);
const app = initializeApp({ credential: cert(account), projectId: account.project_id });

const s3 = new S3Client({ forcePathStyle: true });
const Bucket = 'fotos';
const photos = {
  put: (Key, Body) =>
    s3.send(new PutObjectCommand({ Bucket, Key, Body, ContentType: 'image/jpeg' })),
  async get(Key) {
    try {
      const { Body } = await s3.send(new GetObjectCommand({ Bucket, Key }));
      return await Body.transformToByteArray();
    } catch (error) {
      if (error.name === 'NoSuchKey') return null;
      throw error;
    }
  },
};

export default createApi({
  // Sin conexión permanente: cada petición consulta Firestore por HTTP.
  db: initializeFirestore(app, { preferRest: true }),
  auth: getAuth(app),
  messaging: getMessaging(app),
  photos,
});
