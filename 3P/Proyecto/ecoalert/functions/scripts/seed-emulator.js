/**
 * Datos de demostración para los emuladores locales.
 *
 * Solo funciona contra los emuladores: node scripts/seed-emulator.js [carpeta]
 * La carpeta opcional contiene fotos JPG, que se copian al servidor local.
 */
import { copyFileSync, existsSync, mkdirSync, readdirSync } from 'node:fs';
import { join } from 'node:path';

process.env.FIRESTORE_EMULATOR_HOST ??= '127.0.0.1:8080';
process.env.FIREBASE_AUTH_EMULATOR_HOST ??= '127.0.0.1:9099';
const { initializeApp } = await import('firebase-admin/app');
const { getAuth } = await import('firebase-admin/auth');
const { GeoPoint, getFirestore, Timestamp } = await import('firebase-admin/firestore');

initializeApp({ projectId: 'demo-ecoalert' });
const auth = getAuth();
const db = getFirestore();

const people = [
  { uid: 'demo-ciudadana', email: 'ciudadana@ecoalert.test', name: 'Ana Paz', role: 'ciudadano' },
  { uid: 'demo-admin', email: 'admin@ecoalert.test', name: 'Luis Mora', role: 'administrador' },
];
for (const { uid, email, name, role } of people) {
  await auth.deleteUser(uid).catch(() => {});
  await auth.createUser({ uid, email, password: 'EcoAlert2026', displayName: name });
  await db.doc(`users/${uid}`).set({ name, email, role, createdAt: Timestamp.now() });
}

const folder = process.argv[2];
const photos = folder && existsSync(folder)
  ? readdirSync(folder).filter((file) => /\.jpe?g$/i.test(file)).sort()
      .map((file) => join(folder, file))
  : [];

const flow = ['pendiente', 'enAtencion', 'resuelto'];
// Lugar, sector, latitud, longitud, nivel, residuos, estado, horas, descripción
const places = [
  ['Av. de los Shyris', 'La Carolina', -0.1846, -78.4826, 'critico', ['plastico', 'papel'], 0, 1, 'Bolsas y botellas junto a la parada.'],
  ['Parque La Carolina', 'La Carolina', -0.1849, -78.4831, 'critico', ['plastico', 'organico'], 0, 3, 'Restos de comida en la entrada norte.'],
  ['Calle Japón', 'La Carolina', -0.1842, -78.4833, 'medio', ['papel'], 1, 7, 'Cartones apilados en la acera.'],
  ['Mercado Iñaquito', 'Iñaquito', -0.1764, -78.4852, 'critico', ['organico', 'plastico'], 1, 20, 'Residuos del mercado fuera del contenedor.'],
  ['Av. Naciones Unidas', 'Iñaquito', -0.1765, -78.4802, 'medio', ['plastico', 'vidrio'], 0, 26, 'Botellas de vidrio en el parterre.'],
  ['Av. 6 de Diciembre', 'Bellavista', -0.1901, -78.4766, 'bajo', ['papel', 'otros'], 2, 30, 'Papeles y latas.'],
  ['Parque Metropolitano', 'Bellavista', -0.1812, -78.4663, 'medio', ['plastico'], 2, 50, 'Botellas en el sendero.'],
  ['Calle Portugal', 'Batán', -0.1802, -78.4771, 'bajo', ['otros'], 0, 5, 'Un colchón en la vereda.'],
  ['Av. República', 'La Pradera', -0.1938, -78.4846, 'medio', ['papel', 'plastico'], 2, 74, 'Fundas rotas junto al semáforo.'],
];
for (const [index, place] of places.entries()) {
  const [placeName, sector, latitude, longitude, level, categories, step, hours, description] = place;
  const created = Date.now() - hours * 3600e3;
  const stamp = (i) => Timestamp.fromMillis(created + (i * hours * 3600e3) / 3);
  const id = `demo-${index + 1}`;
  const userId = index % 2 === 0 ? 'demo-ciudadana' : 'demo-otra';
  await db.doc(`reports/${id}`).set({
    userId, placeName, sector, level, categories, description,
    accuracy: 5,
    confidence: 0.6 + (index % 4) * 0.08,
    position: new GeoPoint(latitude, longitude),
    status: flow[step],
    createdAt: stamp(0),
    updatedAt: stamp(step),
    history: flow.slice(0, step + 1).map((status, i) => ({
      status, at: stamp(i), note: i === 1 ? 'Cuadrilla municipal asignada.' : '',
    })),
  });
  if (photos.length > 0) {
    const target = join(import.meta.dirname, '../.fotos', userId);
    mkdirSync(target, { recursive: true });
    copyFileSync(photos[index % photos.length], join(target, `${id}.jpg`));
  }
}
console.log(`${people.length} cuentas y ${places.length} reportes de demostración.`);
