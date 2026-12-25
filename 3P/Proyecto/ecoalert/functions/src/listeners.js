import { activeReports, alertCriticalPoints, pushNotification } from './handlers.js';

/**
 * Atiende lo que quedó pendiente y lo que llegue después.
 *
 * No depende de la hora de arranque ni del reloj de los teléfonos. Devuelve una
 * función que detiene la escucha.
 */
export function listen(services, { log, onError }) {
  const { db } = services;
  const report = (name) => (error) => log(`[${name}] ${error.message}`);

  const stopNotices = db
    .collectionGroup('notifications')
    .where('pushedAt', '==', null)
    .onSnapshot((snapshot) => {
      for (const { type, doc } of snapshot.docChanges()) {
        if (type !== 'added') continue;
        pushNotification(services, doc)
          .then((sent) => log(`[avisos] ${doc.id}: ${sent}`))
          .catch(report('avisos'));
      }
    }, onError);

  // Una evaluación a la vez, para no avisar dos veces del mismo punto.
  let queue = Promise.resolve();
  const stopReports = activeReports(db).onSnapshot((snapshot) => {
    queue = queue
      .then(() => alertCriticalPoints(services, snapshot.docs))
      .then((alerts) => alerts > 0 && log(`[puntos críticos] ${alerts}`))
      .catch(report('puntos críticos'));
  }, onError);

  return () => {
    stopNotices();
    stopReports();
  };
}
