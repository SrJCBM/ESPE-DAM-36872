/**
 * Alternativa a Cloud Functions para el plan Spark.
 *
 * Ejecuta los mismos manejadores mientras el proceso está abierto y, al
 * arrancar, atiende lo que quedó pendiente. Requiere
 * GOOGLE_APPLICATION_CREDENTIALS con la ruta de una cuenta de servicio guardada
 * fuera del repositorio.
 */
import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';

import { listen } from './listeners.js';

initializeApp({ credential: applicationDefault() });
listen(
  { db: getFirestore(), messaging: getMessaging() },
  {
    log: console.log,
    onError: (error) => {
      console.error(error.message);
      process.exit(1);
    },
  },
);
console.log('Avisos de EcoAlert en marcha. Ctrl+C para detener.');
