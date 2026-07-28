-- =====================================================================
-- Script de desarrollo (NO es parte del entregable) para reproducir el
-- benchmark documentado en queries.sql: genera 1.2M filas de prueba con
-- una distribución realista (2 años de histórico) y compara el plan de
-- ejecución de la consulta optimizada con y sin el índice.
--
-- Se ejecuta dentro de una transacción con ROLLBACK final: no deja
-- datos de prueba en la base.
--
-- Uso: psql -U postgres -d sersaprosa -f database/benchmark-seed.sql
-- =====================================================================

\timing on

BEGIN;

INSERT INTO paquetes (
  tracking_number, descripcion, peso_kg,
  sucursal_origen_id, sucursal_destino_id,
  estado, fecha_creacion, fecha_entrega
)
SELECT
  'SEED-' || g,
  'Paquete de prueba ' || g,
  (random() * 20 + 0.5)::numeric(8,2),
  s.id,
  s.id,
  estado_calc,
  fecha_creacion_calc,
  CASE WHEN estado_calc = 'ENTREGADO'
       THEN fecha_creacion_calc + ((random() * 72 + 2) * interval '1 hour')
       ELSE NULL END
FROM generate_series(1, 1200000) g
CROSS JOIN LATERAL (
  SELECT id FROM sucursales ORDER BY random() LIMIT 1
) s
CROSS JOIN LATERAL (
  SELECT
    -- REGISTRADO/CANCELADO en vez de EN_TRANSITO: evita el trigger de
    -- validación (que exige repartidor + vehículo activo).
    (ARRAY['ENTREGADO','ENTREGADO','ENTREGADO','REGISTRADO','CANCELADO'])[1 + floor(random()*5)]::estado_paquete AS estado_calc,
    now() - (random() * interval '730 days') AS fecha_creacion_calc
) calc;

ANALYZE paquetes;

\echo '=================================================================='
\echo 'PLAN CON INDICE (comportamiento real de la app)'
\echo '=================================================================='

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT
  s.id, s.nombre, COUNT(p.id) AS total_entregados,
  ROUND(AVG(EXTRACT(EPOCH FROM (p.fecha_entrega - p.fecha_creacion)) / 3600.0)::numeric, 2) AS promedio_horas_entrega
FROM sucursales s
JOIN paquetes p ON p.sucursal_origen_id = s.id
WHERE p.estado = 'ENTREGADO'
  AND p.fecha_entrega >= date_trunc('month', now()) - INTERVAL '1 month'
  AND p.fecha_entrega <  date_trunc('month', now())
GROUP BY s.id, s.nombre
ORDER BY total_entregados DESC;

\echo '=================================================================='
\echo 'PLAN SIN INDICE (index scan/bitmap deshabilitados a proposito)'
\echo '=================================================================='

SET LOCAL enable_indexscan = off;
SET LOCAL enable_bitmapscan = off;

EXPLAIN (ANALYZE, BUFFERS, FORMAT TEXT)
SELECT
  s.id, s.nombre, COUNT(p.id) AS total_entregados,
  ROUND(AVG(EXTRACT(EPOCH FROM (p.fecha_entrega - p.fecha_creacion)) / 3600.0)::numeric, 2) AS promedio_horas_entrega
FROM sucursales s
JOIN paquetes p ON p.sucursal_origen_id = s.id
WHERE p.estado = 'ENTREGADO'
  AND p.fecha_entrega >= date_trunc('month', now()) - INTERVAL '1 month'
  AND p.fecha_entrega <  date_trunc('month', now())
GROUP BY s.id, s.nombre
ORDER BY total_entregados DESC;

ROLLBACK;
