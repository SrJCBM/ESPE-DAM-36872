import { defineConfig } from '@neon/config/v1';

export default defineConfig({
  buckets: {
    // Privado: las fotos solo se leen a través de la función, con sesión.
    fotos: {},
  },
  functions: {
    ecoalert: {
      name: 'Servidor de EcoAlert',
      source: 'src/neon.js',
      env: {
        // Cuenta de servicio de Firebase en base64. Nunca se guarda en git.
        FIREBASE_SERVICE_ACCOUNT: {
          value: process.env.FIREBASE_SERVICE_ACCOUNT,
          required: true,
        },
      },
    },
  },
  triggers: {
    // Respaldo: la app pide los avisos al instante; esto atiende los que falten.
    avisos: {
      type: 'schedule',
      function: 'ecoalert',
      cron: '*/15 * * * *',
      functionPath: '/programado',
    },
  },
});
