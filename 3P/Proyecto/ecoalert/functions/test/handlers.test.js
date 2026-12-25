import assert from 'node:assert/strict';
import { beforeEach, test } from 'node:test';

import { initializeApp } from 'firebase-admin/app';
import { GeoPoint, getFirestore, Timestamp } from 'firebase-admin/firestore';

import { alertCriticalPoints, pushNotification } from '../src/handlers.js';
import { listen } from '../src/listeners.js';

const projectId = 'demo-manejadores';
initializeApp({ projectId });
const db = getFirestore();

beforeEach(() =>
  fetch(
    `http://${process.env.FIRESTORE_EMULATOR_HOST}/emulator/v1/projects/${projectId}/databases/(default)/documents`,
    { method: 'DELETE' },
  ),
);

async function add(path, data) {
  await db.doc(path).set(data);
  return db.doc(path).get();
}

let minute = 0;
const report = (latitude, status = 'pendiente') => ({
  placeName: 'Parque Central',
  status,
  position: new GeoPoint(latitude, -78.46),
  createdAt: Timestamp.fromMillis(Date.UTC(2026, 11, 20, 9, minute++)),
});
const evaluate = async () => alertCriticalPoints({ db }, (await db.collection('reports').get()).docs);
const notice = (changes = {}) => ({
  title: 'Tu reporte fue resuelto',
  body: 'Parque Central.',
  reportId: 'r1',
  read: false,
  createdAt: Timestamp.now(),
  pushedAt: null,
  ...changes,
});
const answering = (sent, error) => ({
  sendEachForMulticast: async (message) => {
    sent.push(message);
    return {
      successCount: error ? 0 : 1,
      responses: message.fids.map(() => (error ? { success: false, error } : { success: true })),
    };
  },
});
async function until(condition) {
  for (let i = 0; i < 100; i++) {
    if (await condition()) return;
    await new Promise((resolve) => setTimeout(resolve, 50));
  }
  assert.fail('La condición no se cumplió en 5 s');
}

test('entrega el aviso una sola vez y retira dispositivos inválidos', async () => {
  const sent = [];
  const messaging = {
    sendEachForMulticast: async (message) => {
      sent.push(message);
      return {
        successCount: 1,
        responses: message.fids.map((fid) =>
          fid === 'viejo'
            ? { success: false, error: { code: 'messaging/installation-id-not-registered' } }
            : { success: true },
        ),
      };
    },
  };
  await add('users/ana/devices/actual', { platform: 'android' });
  await add('users/ana/devices/viejo', { platform: 'android' });
  const created = await add('users/ana/notifications/n1', notice());

  assert.equal(await pushNotification({ db, messaging }, created), 1);
  assert.equal(await pushNotification({ db, messaging }, created), 0);
  assert.equal(sent.length, 1);
  assert.deepEqual(sent[0].data, { reportId: 'r1', userId: 'ana' });
  assert.equal(sent[0].android.notification.tag, 'n1');
  const devices = await db.collection('users/ana/devices').get();
  assert.deepEqual(devices.docs.map((doc) => doc.id), ['actual']);
});

test('un aviso ya leído no se envía al teléfono', async () => {
  const sent = [];
  await add('users/ana/devices/actual', { platform: 'android' });
  const created = await add('users/ana/notifications/n1', notice({ read: true }));
  assert.equal(await pushNotification({ db, messaging: answering(sent) }, created), 0);
  assert.equal(sent.length, 0);
});

test('un mensaje rechazado por su contenido no retira el dispositivo', async () => {
  const error = { code: 'messaging/invalid-argument' };
  await add('users/ana/devices/actual', { platform: 'android' });
  const created = await add('users/ana/notifications/n1', notice());
  await pushNotification({ db, messaging: answering([], error) }, created);
  assert.equal((await db.doc('users/ana/devices/actual').get()).exists, true);
});

test('avisa a los administradores al tercer reporte activo cercano', async () => {
  await add('users/jefe', { role: 'administrador' });
  await add('users/ana', { role: 'ciudadano' });
  await add('reports/lejano', report(-0.3));
  await add('reports/resuelto', report(-0.18, 'resuelto'));
  await add('reports/a', report(-0.18));
  await add('reports/b', report(-0.1801));
  assert.equal(await evaluate(), 0);
  await add('reports/c', report(-0.1802));
  assert.equal(await evaluate(), 1);

  const notices = await db.collectionGroup('notifications').get();
  assert.deepEqual(notices.docs.map((doc) => doc.ref.path), ['users/jefe/notifications/critico-c']);
  assert.equal(notices.docs[0].get('pushedAt'), null);
  assert.equal(notices.docs[0].get('body'), '3 reportes activos cerca de Parque Central.');
});

test('detecta el punto crítico aunque el último reporte esté en el borde', async () => {
  await add('users/jefe', { role: 'administrador' });
  // A y C distan 200 m: solo B tiene a los tres dentro de 150 m.
  await add('reports/a', report(-0.18));
  await add('reports/b', report(-0.1809));
  await add('reports/c', report(-0.1818));
  assert.equal(await evaluate(), 1);
});

test('un punto crítico avisa una vez, y otra cuando se forma de nuevo', async () => {
  await add('users/jefe', { role: 'administrador' });
  for (const id of ['a', 'b', 'c', 'd']) await add(`reports/${id}`, report(-0.18));
  assert.equal(await evaluate(), 1);
  assert.equal(await evaluate(), 0);
  await add('reports/e', report(-0.18));
  assert.equal(await evaluate(), 0);

  for (const id of ['a', 'b', 'c', 'd']) await db.doc(`reports/${id}`).update({ status: 'resuelto' });
  await add('reports/f', report(-0.18));
  assert.equal(await evaluate(), 0);
  await add('reports/g', report(-0.18));
  assert.equal(await evaluate(), 1);
});

test('al arrancar atiende los avisos y puntos críticos que quedaron pendientes', async () => {
  const sent = [];
  await add('users/jefe', { role: 'administrador' });
  await add('users/jefe/devices/telefono', { platform: 'android' });
  await add('users/ana/devices/actual', { platform: 'android' });
  await add('users/ana/notifications/viejo', notice({ createdAt: Timestamp.fromMillis(0) }));
  await add('users/ana/notifications/enviado', notice({ pushedAt: Timestamp.now() }));
  for (const id of ['a', 'b', 'c']) await add(`reports/${id}`, report(-0.18));

  const stop = listen({ db, messaging: answering(sent) }, { log: () => {}, onError: assert.fail });
  await until(() => sent.length >= 2);
  await add('users/ana/notifications/nuevo', notice());
  await until(() => sent.length >= 3);
  stop();
  assert.deepEqual(
    sent.map((message) => message.android.notification.tag).sort(),
    ['critico-c', 'nuevo', 'viejo'],
  );
});
