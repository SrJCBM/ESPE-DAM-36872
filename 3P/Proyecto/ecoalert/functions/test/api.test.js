import assert from 'node:assert/strict';
import { beforeEach, test } from 'node:test';

import { initializeApp } from 'firebase-admin/app';
import { GeoPoint, getFirestore, Timestamp } from 'firebase-admin/firestore';

import { createApi, MAX_PHOTO } from '../src/api.js';

const projectId = 'demo-api';
initializeApp({ projectId });
const db = getFirestore();

const jpeg = (size = 64) => {
  const bytes = new Uint8Array(size);
  bytes.set([0xff, 0xd8, 0xff]);
  return bytes;
};

let files;
let sent;
let api;
beforeEach(async () => {
  await fetch(
    `http://${process.env.FIRESTORE_EMULATOR_HOST}/emulator/v1/projects/${projectId}/databases/(default)/documents`,
    { method: 'DELETE' },
  );
  files = new Map();
  sent = [];
  api = createApi({
    db,
    // El token de prueba es el propio identificador del usuario.
    auth: {
      verifyIdToken: async (token) => {
        if (token === 'caducado') throw new Error('auth/id-token-expired');
        return { uid: token };
      },
    },
    messaging: {
      sendEachForMulticast: async (message) => {
        sent.push(message);
        return { successCount: 1, responses: message.fids.map(() => ({ success: true })) };
      },
    },
    photos: {
      put: async (key, bytes) => void files.set(key, bytes),
      get: async (key) => files.get(key) ?? null,
    },
    log: () => {},
  });
});

const call = (method, path, { user, body, headers = {} } = {}) =>
  api(
    new Request(`https://servidor.test${path}`, {
      method,
      body,
      headers: { ...(user && { authorization: `Bearer ${user}` }), ...headers },
    }),
  );

test('sin una sesión válida no se atiende nada', async () => {
  assert.equal((await call('GET', '/fotos/ana/r1')).status, 401);
  assert.equal((await call('PUT', '/fotos/ana/r1', { body: jpeg() })).status, 401);
  assert.equal((await call('POST', '/avisos')).status, 401);
  assert.equal((await call('POST', '/avisos', { user: 'caducado' })).status, 401);
  assert.equal(files.size, 0);
});

test('el autor sube su foto y otra persona con sesión la ve', async () => {
  const photo = jpeg();
  assert.equal((await call('PUT', '/fotos/ana/r1', { user: 'ana', body: photo })).status, 204);
  const response = await call('GET', '/fotos/ana/r1', { user: 'luis' });
  assert.equal(response.status, 200);
  assert.equal(response.headers.get('content-type'), 'image/jpeg');
  assert.deepEqual(new Uint8Array(await response.arrayBuffer()), photo);
  assert.equal((await call('GET', '/fotos/ana/r2', { user: 'luis' })).status, 404);
});

test('nadie sube fotos a nombre de otra persona', async () => {
  assert.equal((await call('PUT', '/fotos/ana/r1', { user: 'luis', body: jpeg() })).status, 403);
  assert.equal(files.size, 0);
});

test('se rechazan los archivos grandes, los que no son JPEG y las rutas extrañas', async () => {
  const put = (path, body) => call('PUT', path, { user: 'ana', body });
  assert.equal((await put('/fotos/ana/r1', jpeg(MAX_PHOTO + 1))).status, 413);
  assert.equal((await put('/fotos/ana/r1', new TextEncoder().encode('<html>'))).status, 415);
  assert.equal((await put('/fotos/ana/..%2Fr1', jpeg())).status, 404);
  assert.equal((await put('/otra', jpeg())).status, 404);
  assert.equal(files.size, 0);
});

test('la foto de un reporte enviado no se reemplaza', async () => {
  await call('PUT', '/fotos/ana/r1', { user: 'ana', body: jpeg(64) });
  await db.doc('reports/r1').set({ userId: 'ana', status: 'pendiente' });
  assert.equal((await call('PUT', '/fotos/ana/r1', { user: 'ana', body: jpeg(80) })).status, 204);
  assert.equal(files.get('fotos/ana/r1.jpg').length, 64);
});

const addReport = (id, minute) =>
  db.doc(`reports/${id}`).set({
    placeName: 'Parque Central',
    status: 'pendiente',
    position: new GeoPoint(-0.18, -78.46),
    createdAt: Timestamp.fromMillis(Date.UTC(2026, 11, 20, 9, minute)),
  });

test('al pedir los avisos entrega los pendientes y los puntos críticos, una sola vez', async () => {
  await db.doc('users/ana/devices/telefono-ana').set({ platform: 'android' });
  await db.doc('users/ana/notifications/n1').set({
    title: 'Tu reporte fue resuelto',
    body: 'Parque Central.',
    reportId: 'r1',
    read: false,
    createdAt: Timestamp.now(),
    pushedAt: null,
  });
  await db.doc('users/jefe').set({ role: 'administrador' });
  await db.doc('users/jefe/devices/telefono-jefe').set({ platform: 'android' });
  for (const [index, id] of ['r1', 'r2', 'r3'].entries()) await addReport(id, index);

  assert.equal((await call('POST', '/avisos', { user: 'ana' })).status, 200);
  assert.deepEqual(sent.map((message) => message.fids[0]).sort(), ['telefono-ana', 'telefono-jefe']);

  await call('POST', '/avisos', { user: 'ana' });
  assert.equal(sent.length, 2);
});

test('la tarea programada entrega los avisos sin sesión, pero solo si viene de Neon', async () => {
  await db.doc('users/ana/devices/telefono').set({ platform: 'android' });
  await db.doc('users/ana/notifications/n1').set({
    title: 'a', body: 'b', reportId: 'r1', read: false, createdAt: Timestamp.now(), pushedAt: null,
  });
  const body = JSON.stringify({
    version: 1,
    invocation_id: 'i1',
    trigger: { type: 'schedule', id: 'trigger-1', name: 'avisos' },
    data: { scheduled_at: '2026-12-25T10:00:00Z' },
  });
  const post = (headers) =>
    call('POST', '/programado', { body, headers: { 'content-type': 'application/json', ...headers } });

  assert.equal((await post({})).status, 401);
  assert.equal(sent.length, 0);
  assert.equal((await post({ 'x-neon-trigger-invocation-id': 'i1' })).status, 200);
  assert.equal(sent.length, 1);
});

test('un fallo interno responde 500 sin mostrar detalles', async () => {
  files.get = () => {
    throw new Error('clave secreta en el mensaje');
  };
  const response = await call('GET', '/fotos/ana/r1', { user: 'ana' });
  assert.equal(response.status, 500);
  assert.doesNotMatch(await response.text(), /secreta/);
});
