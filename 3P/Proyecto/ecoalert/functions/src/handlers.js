import { Timestamp } from 'firebase-admin/firestore';

import { CRITICAL_REPORTS, findCriticalPoints } from './critical-points.js';

const INVALID_DEVICE = new Set([
  'messaging/installation-id-not-registered',
  'messaging/registration-token-not-registered',
]);

/**
 * Envía un aviso a los dispositivos de su destinatario.
 *
 * El aviso se reclama en una transacción, de modo que una ejecución repetida
 * no lo entrega dos veces.
 */
export async function pushNotification({ db, messaging }, snapshot) {
  const user = snapshot.ref.parent.parent;
  const claimed = await db.runTransaction(async (transaction) => {
    const current = await transaction.get(snapshot.ref);
    if (!current.exists || current.get('pushedAt')) return false;
    transaction.update(snapshot.ref, { pushedAt: Timestamp.now() });
    // Quien ya lo leyó en la app no necesita la notificación.
    return !current.get('read');
  });
  if (!claimed) return 0;

  const devices = (await user.collection('devices').get()).docs;
  if (devices.length === 0) return 0;

  const { title, body, reportId } = snapshot.data();
  const response = await messaging.sendEachForMulticast({
    fids: devices.map((device) => device.id),
    notification: { title, body },
    data: { reportId: reportId ?? '', userId: user.id },
    // La app usa la misma etiqueta: Android reemplaza el aviso, no lo repite.
    android: { priority: 'high', notification: { channelId: 'reportes', tag: snapshot.id } },
  });
  await Promise.all(
    response.responses.map((result, index) =>
      INVALID_DEVICE.has(result.error?.code) ? devices[index].ref.delete() : null,
    ),
  );
  return response.successCount;
}

/** Reportes que forman puntos críticos. */
export const activeReports = (db) =>
  db.collection('reports').where('status', 'in', ['pendiente', 'enAtencion']);

/**
 * Avisa a los administradores de los puntos críticos que aún no conocen.
 *
 * Cada reporte avisado queda marcado, de modo que repetir la evaluación no
 * duplica el aviso. Devuelve cuántos puntos se avisaron.
 */
export async function alertCriticalPoints({ db }, reports) {
  const points = findCriticalPoints(reports).filter((point) =>
    point.some((report) => !report.get('alertedAt')),
  );
  if (points.length === 0) return 0;

  const admins = await db.collection('users').where('role', '==', 'administrador').select().get();
  if (admins.empty) return 0;

  let alerts = 0;
  for (const point of points) {
    if (await alertPoint(db, admins.docs, point)) alerts++;
  }
  return alerts;
}

const alertPoint = (db, admins, point) =>
  db.runTransaction(async (transaction) => {
    const reports = await transaction.getAll(...point.map((report) => report.ref));
    const pending = reports.filter((report) => !report.get('alertedAt'));
    const isKnown = reports.length - pending.length >= CRITICAL_REPORTS;
    const alertedAt = Timestamp.now();
    for (const report of pending) transaction.update(report.ref, { alertedAt });
    if (isKnown || pending.length === 0) return false;

    const [latest] = point;
    for (const admin of admins) {
      transaction.set(admin.ref.collection('notifications').doc(`critico-${latest.id}`), {
        title: 'Nuevo punto crítico',
        body: `${point.length} reportes activos cerca de ${latest.get('placeName')}.`,
        reportId: latest.id,
        read: false,
        createdAt: alertedAt,
        pushedAt: null,
      });
    }
    return true;
  });
