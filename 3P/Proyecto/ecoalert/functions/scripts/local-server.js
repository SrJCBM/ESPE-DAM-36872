/**
 * Servidor local para desarrollo: el mismo código que Neon, con los emuladores
 * de Firebase y las fotos en functions/.fotos. No envía notificaciones reales.
 */
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import { createServer } from 'node:http';
import { dirname, join } from 'node:path';

process.env.FIRESTORE_EMULATOR_HOST ??= '127.0.0.1:8080';
process.env.FIREBASE_AUTH_EMULATOR_HOST ??= '127.0.0.1:9099';
const { initializeApp } = await import('firebase-admin/app');
const { getAuth } = await import('firebase-admin/auth');
const { getFirestore } = await import('firebase-admin/firestore');
const { createApi } = await import('../src/api.js');

initializeApp({ projectId: 'demo-ecoalert' });
const file = (key) => join(import.meta.dirname, '../.fotos', key.replace(/^fotos\//, ''));

const api = createApi({
  db: getFirestore(),
  auth: getAuth(),
  messaging: {
    sendEachForMulticast: async ({ notification, fids }) => {
      console.log(`[aviso] ${notification.title} (${fids.length} dispositivos)`);
      return { successCount: fids.length, responses: fids.map(() => ({ success: true })) };
    },
  },
  photos: {
    async put(key, bytes) {
      await mkdir(dirname(file(key)), { recursive: true });
      await writeFile(file(key), bytes);
    },
    get: (key) => readFile(file(key)).catch(() => null),
  },
});

createServer(async (request, response) => {
  const chunks = [];
  for await (const chunk of request) chunks.push(chunk);
  const body = chunks.length > 0 ? Buffer.concat(chunks) : undefined;
  const { method, headers, url } = request;
  const result = await api(new Request(`http://localhost${url}`, { method, headers, body }));
  console.log(method, url, result.status);
  response.writeHead(result.status, Object.fromEntries(result.headers));
  response.end(Buffer.from(await result.arrayBuffer()));
}).listen(8787, '0.0.0.0', () => console.log('Servidor local en el puerto 8787.'));
