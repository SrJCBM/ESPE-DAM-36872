import { distance } from './geo.js';

// Mismos valores que FindCriticalPoints en la aplicación.
export const CRITICAL_RADIUS = 150;
export const CRITICAL_REPORTS = 3;

/**
 * Agrupa los reportes activos como FindCriticalPoints en la aplicación.
 *
 * Cada grupo va del reporte más reciente al más antiguo.
 */
export function findCriticalPoints(reports) {
  let remaining = reports
    .filter((report) => report.get('status') !== 'resuelto')
    .sort((a, b) => b.get('createdAt').toMillis() - a.get('createdAt').toMillis());
  const points = [];
  while (remaining.length >= CRITICAL_REPORTS) {
    let best = [];
    for (const seed of remaining) {
      const near = remaining.filter(
        (other) => distance(seed.get('position'), other.get('position')) <= CRITICAL_RADIUS,
      );
      if (near.length > best.length) best = near;
    }
    if (best.length < CRITICAL_REPORTS) break;
    points.push(best);
    remaining = remaining.filter((report) => !best.includes(report));
  }
  return points;
}
