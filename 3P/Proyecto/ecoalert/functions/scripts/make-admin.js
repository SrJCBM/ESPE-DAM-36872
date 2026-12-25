/** Asigna el rol de administrador: npm run admin -- correo@ejemplo.com */
import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';

const email = process.argv[2];
if (!email) {
  console.error('Uso: npm run admin -- correo@ejemplo.com');
  process.exit(1);
}
const emulated = Boolean(process.env.FIRESTORE_EMULATOR_HOST);
initializeApp(emulated ? {} : { credential: applicationDefault() });
const user = await getAuth().getUserByEmail(email);
await getFirestore().doc(`users/${user.uid}`).set({ role: 'administrador' }, { merge: true });
console.log('Rol de administrador asignado.');
