import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { after, before, beforeEach, test } from 'node:test';

import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Bytes,
  collection,
  doc,
  GeoPoint,
  getDoc,
  getDocs,
  setDoc,
  Timestamp,
  updateDoc,
  writeBatch,
} from 'firebase/firestore';

let env;
const at = Timestamp.now();
const report = (userId, changes = {}) => ({
  userId,
  placeName: 'Parque Central',
  sector: 'Norte',
  accuracy: 4,
  level: 'critico',
  categories: ['plastico'],
  status: 'pendiente',
  description: '',
  confidence: 0.9,
  position: new GeoPoint(-0.18, -78.46),
  createdAt: at,
  updatedAt: at,
  history: [{ status: 'pendiente', at, note: '' }],
  ...changes,
});
const as = (uid) => env.authenticatedContext(uid, { email: `${uid}@test.ec` }).firestore();
const send = (db, id, data, bytes = 10) => {
  const batch = writeBatch(db);
  batch.set(doc(db, 'reports', id), data);
  batch.set(doc(db, 'reportPhotos', id), {
    userId: data.userId,
    bytes: Bytes.fromUint8Array(new Uint8Array(bytes)),
    createdAt: at,
  });
  return batch.commit();
};

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-reglas',
    firestore: { rules: readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8') },
  });
});
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'users/ana'), { name: 'Ana', email: 'ana@test.ec', role: 'ciudadano' });
    await setDoc(doc(db, 'users/jefe'), { name: 'Jefe', role: 'administrador' });
    await setDoc(doc(db, 'reports/r1'), report('ana'));
    await setDoc(doc(db, 'users/ana/notifications/n1'), { title: 'a', body: 'b', read: false });
  });
});
after(() => env.cleanup());

test('sin sesión no se leen reportes', async () => {
  await assertFails(getDocs(collection(env.unauthenticatedContext().firestore(), 'reports')));
});

test('un ciudadano envía un reporte con foto', async () => {
  await assertSucceeds(send(as('ana'), 'nuevo', report('ana')));
  await assertSucceeds(getDoc(doc(as('ana'), 'reportPhotos/nuevo')));
});

test('se rechaza un reporte sin foto, ajeno, resuelto o con datos inválidos', async () => {
  const db = as('ana');
  await assertFails(setDoc(doc(db, 'reports/sinfoto'), report('ana')));
  await assertFails(send(db, 'a', report('otro')));
  await assertFails(send(db, 'b', report('ana', { status: 'resuelto' })));
  await assertFails(send(db, 'c', report('ana', { categories: [] })));
  await assertFails(send(db, 'd', report('ana', { categories: ['uranio'] })));
  await assertFails(send(db, 'e', report('ana', { description: 'x'.repeat(281) })));
  await assertFails(send(db, 'f', report('ana', { extra: true })));
});

test('se rechaza un reporte con fechas o historial mal formados', async () => {
  const db = as('ana');
  const { updatedAt, ...withoutDate } = report('ana');
  const step = { status: 'pendiente', at, note: '' };
  const broken = {
    'sin fecha': withoutDate,
    'fecha de texto': report('ana', { updatedAt: 'ayer' }),
    'historial de texto': report('ana', { history: 'a' }),
    'paso vacío': report('ana', { history: [{}] }),
    'paso de otro estado': report('ana', { history: [{ ...step, status: 'resuelto' }] }),
    'paso sin fecha': report('ana', { history: [{ ...step, at: 'ayer' }] }),
    'nota larga': report('ana', { history: [{ ...step, note: 'x'.repeat(201) }] }),
  };
  for (const [index, [name, data]] of Object.entries(broken).entries()) {
    await assert.doesNotReject(assertFails(send(db, `roto-${index}`, data)), name);
  }
});

test('el administrador no altera el historial ni envía cambios mal formados', async () => {
  const db = as('jefe');
  const first = report('ana').history[0];
  const next = { status: 'enAtencion', at, note: '' };
  const change = (history, updatedAt = at) =>
    updateDoc(doc(db, 'reports/r1'), { status: 'enAtencion', updatedAt, history });
  await assertFails(change([first, {}]));
  await assertFails(change([first, { ...next, status: 'resuelto' }]));
  await assertFails(change([{ ...first, note: 'otra' }, next]));
  await assertFails(change([first, next], 'ayer'));
  await assertSucceeds(change([first, next]));
});

test('se rechaza una foto mayor a 512 KB', async () => {
  await assertFails(send(as('ana'), 'grande', report('ana'), 513 * 1024));
});

test('nadie se asigna el rol de administrador', async () => {
  await assertFails(updateDoc(doc(as('ana'), 'users/ana'), { role: 'administrador' }));
  const db = as('nuevo');
  const profile = { name: 'Nuevo', email: 'nuevo@test.ec', createdAt: at };
  await assertFails(setDoc(doc(db, 'users/nuevo'), { ...profile, role: 'administrador' }));
  await assertSucceeds(setDoc(doc(db, 'users/nuevo'), { ...profile, role: 'ciudadano' }));
});

test('solo el administrador avanza el estado, y en orden', async () => {
  const change = (status) => ({
    status,
    updatedAt: at,
    history: [...report('ana').history, { status, at, note: '' }],
  });
  await assertFails(updateDoc(doc(as('ana'), 'reports/r1'), change('enAtencion')));
  await assertFails(updateDoc(doc(as('jefe'), 'reports/r1'), change('resuelto')));
  await assertSucceeds(updateDoc(doc(as('jefe'), 'reports/r1'), change('enAtencion')));
  await assertFails(updateDoc(doc(as('jefe'), 'reports/r1'), { userId: 'jefe' }));
});

test('los avisos son privados y solo se marcan como leídos', async () => {
  await assertFails(getDoc(doc(as('otro'), 'users/ana/notifications/n1')));
  await assertFails(updateDoc(doc(as('ana'), 'users/ana/notifications/n1'), { title: 'x' }));
  await assertSucceeds(updateDoc(doc(as('ana'), 'users/ana/notifications/n1'), { read: true }));
  const notice = { title: 'a', body: 'b', reportId: 'r1', read: false, createdAt: at, pushedAt: null };
  await assertFails(setDoc(doc(as('ana'), 'users/ana/notifications/n2'), notice));
  await assertFails(setDoc(doc(as('jefe'), 'users/ana/notifications/n2'), { ...notice, createdAt: 'hoy' }));
  await assertFails(setDoc(doc(as('jefe'), 'users/ana/notifications/n2'), { ...notice, pushedAt: at }));
  await assertSucceeds(setDoc(doc(as('jefe'), 'users/ana/notifications/n2'), notice));
});
