/**
 * Cambia el estado de un reporte en los emuladores, como lo hace la app.
 *
 * Uso: node scripts/advance-emulator.js <reporte> <enAtencion|resuelto> [nota]
 */
process.env.FIRESTORE_EMULATOR_HOST ??= '127.0.0.1:8080';
const { initializeApp } = await import('firebase-admin/app');
const { FieldValue, getFirestore, Timestamp } = await import('firebase-admin/firestore');

const [id, status, note = ''] = process.argv.slice(2);
if (!id || !['enAtencion', 'resuelto'].includes(status)) {
  console.error('Uso: node scripts/advance-emulator.js <reporte> <enAtencion|resuelto> [nota]');
  process.exit(1);
}
initializeApp({ projectId: 'demo-ecoalert' });
const db = getFirestore();
const reference = db.doc(`reports/${id}`);
const report = (await reference.get()).data();
if (!report) throw new Error(`No existe el reporte ${id}.`);
const at = Timestamp.now();
await db.batch()
  .update(reference, { status, updatedAt: at, history: FieldValue.arrayUnion({ status, at, note }) })
  .set(db.collection(`users/${report.userId}/notifications`).doc(), {
    title: status === 'resuelto' ? 'Tu reporte fue resuelto' : 'Tu reporte está en atención',
    body: `${report.placeName}. ${note}`.trim(),
    reportId: id, read: false, createdAt: at, pushedAt: null,
  })
  .commit();
console.log(`${id}: ${status}`);
