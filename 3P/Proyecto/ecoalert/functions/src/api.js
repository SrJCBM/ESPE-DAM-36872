import { parseTriggerDelivery } from '@neon/functions/triggers';

import { activeReports, alertCriticalPoints, pushNotification } from './handlers.js';

/** Mismo límite que PhotoCompressor en la aplicación, con margen. */
export const MAX_PHOTO = 512 * 1024;

const PHOTO_PATH = /^\/fotos\/([\w-]{1,128})\/([\w-]{1,64})$/;

const reply = (status, message) =>
  message ? Response.json({ mensaje: message }, { status }) : new Response(null, { status });

const isJpeg = (bytes) => bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff;

/**
 * Servidor de EcoAlert: fotografías privadas y entrega de avisos.
 *
 * Recibe sus servicios para que las pruebas usen los emuladores y no la nube.
 */
export function createApi({ db, auth, messaging, photos, log = console.error }) {
  async function userOf(request) {
    const token = request.headers.get('authorization')?.match(/^Bearer (.+)$/)?.[1];
    if (!token) return null;
    try {
      return (await auth.verifyIdToken(token)).uid;
    } catch {
      return null;
    }
  }

  async function savePhoto(request, user, author, id) {
    if (user !== author) return reply(403, 'La foto pertenece a otra persona.');
    if (Number(request.headers.get('content-length')) > MAX_PHOTO) {
      return reply(413, 'La foto es demasiado grande.');
    }
    const bytes = new Uint8Array(await request.arrayBuffer());
    if (bytes.length > MAX_PHOTO) return reply(413, 'La foto es demasiado grande.');
    if (!isJpeg(bytes)) return reply(415, 'La foto debe ser JPEG.');
    // La app sube la foto antes que el reporte: repetir el envío no la cambia.
    const sent = await db.doc(`reports/${id}`).get();
    if (!sent.exists) await photos.put(`fotos/${author}/${id}.jpg`, bytes);
    return reply(204);
  }

  async function readPhoto(author, id) {
    const bytes = await photos.get(`fotos/${author}/${id}.jpg`);
    if (!bytes) return reply(404, 'La foto no existe.');
    return new Response(bytes, {
      headers: {
        'content-type': 'image/jpeg',
        'cache-control': 'private, max-age=31536000, immutable',
        'x-content-type-options': 'nosniff',
      },
    });
  }

  /** Atiende todo lo pendiente. Repetirlo no duplica ningún aviso. */
  async function deliver() {
    const services = { db, messaging };
    const points = await alertCriticalPoints(services, (await activeReports(db).get()).docs);
    const pending = await db.collectionGroup('notifications').where('pushedAt', '==', null).get();
    const results = await Promise.allSettled(
      pending.docs.map((notice) => pushNotification(services, notice)),
    );
    for (const { reason } of results) if (reason) log(`[avisos] ${reason.message}`);
    return Response.json({ avisos: pending.size, puntosCriticos: points });
  }

  async function route(request) {
    const { pathname } = new URL(request.url);
    if (pathname === '/programado' && request.method === 'POST') {
      // Neon descarta esta cabecera si la envía otra persona.
      const delivery = await parseTriggerDelivery(request);
      return delivery.ok ? deliver() : reply(401);
    }

    const user = await userOf(request);
    if (!user) return reply(401, 'Inicia sesión de nuevo.');
    if (pathname === '/avisos' && request.method === 'POST') return deliver();

    const [, author, id] = pathname.match(PHOTO_PATH) ?? [];
    if (author && request.method === 'PUT') return savePhoto(request, user, author, id);
    if (author && request.method === 'GET') return readPhoto(author, id);
    return reply(404, 'Ruta desconocida.');
  }

  return async (request) => {
    try {
      return await route(request);
    } catch (error) {
      log(`[servidor] ${error.message}`);
      return reply(500, 'Error del servidor.');
    }
  };
}
