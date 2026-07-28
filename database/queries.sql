-- =====================================================================
-- Consulta optimizada: total de paquetes entregados por sucursal en el
-- último mes + tiempo promedio de entrega en horas.
-- =====================================================================

SELECT
  s.id                                                          AS sucursal_id,
  s.nombre                                                      AS sucursal,
  COUNT(p.id)                                                   AS total_entregados,
  ROUND(
    AVG(EXTRACT(EPOCH FROM (p.fecha_entrega - p.fecha_creacion)) / 3600.0)::numeric,
    2
  )                                                              AS promedio_horas_entrega
FROM sucursales s
JOIN paquetes p
  ON p.sucursal_origen_id = s.id
WHERE p.estado = 'ENTREGADO'
  AND p.fecha_entrega >= date_trunc('month', now()) - INTERVAL '1 month'
  AND p.fecha_entrega <  date_trunc('month', now())
GROUP BY s.id, s.nombre
ORDER BY total_entregados DESC;

-- ---------------------------------------------------------------------
-- Índice que la soporta (definido en ddl.sql)
-- ---------------------------------------------------------------------
--
--   CREATE INDEX idx_paquetes_sucursal_estado_fecha
--     ON paquetes (sucursal_origen_id, estado, fecha_entrega);
--
-- Por qué este orden de columnas evita un Full Table Scan:
--
-- 1. `sucursal_origen_id` va primero porque el JOIN + GROUP BY agrupa
--    por sucursal: el índice permite saltar directamente al segmento
--    de cada sucursal en vez de escanear toda la tabla.
--
-- 2. `estado` va segundo porque el WHERE filtra por 'ENTREGADO': dentro
--    del segmento de cada sucursal, Postgres puede usar el índice para
--    descartar filas en otros estados sin leer la fila completa.
--
-- 3. `fecha_entrega` va tercero porque el filtro de rango (último mes)
--    se aplica al final: con las dos primeras columnas ya siendo
--    igualdad (=), Postgres puede hacer un range scan eficiente sobre
--    esta tercera columna dentro de cada grupo (sucursal, estado).
--
-- Índice adicional recomendado si el volumen de tracking crece mucho:
--   idx_paquetes_tracking_number (ya en ddl.sql) — vuelve O(log n) el
--   lookup de GET /packages/:tracking_number en vez de un Seq Scan.

-- ---------------------------------------------------------------------
-- Evidencia real (no especulación): EXPLAIN ANALYZE contra 1.2M filas
-- ---------------------------------------------------------------------
-- Script usado para reproducir esta prueba: database/benchmark-seed.sql
-- (no es parte del entregable, es una herramienta de desarrollo para
-- generar datos de prueba y comparar planes de ejecución).
--
-- CON el índice (comportamiento real de la app):
--   Index Scan using idx_paquetes_sucursal_estado_fecha on paquetes p
--   Buffers: shared hit=3 read=3
--   Execution Time: 0.151 ms
--
-- SIN el índice (forzado con enable_indexscan/bitmapscan = off, solo
-- para comparar):
--   Parallel Seq Scan on paquetes p
--   Rows Removed by Filter: 400002
--   Buffers: shared hit=714 read=43342
--   Execution Time: 120.774 ms
--
-- Resultado: con el índice se leen 3 páginas de disco; sin él, 43,342
-- (~14,000x más). El primer intento con datos poco realistas (60% ya
-- "ENTREGADO", todo concentrado en 60 días) hizo que el planner
-- eligiera Seq Scan incluso con el índice disponible — correcto de su
-- parte, porque con esa densidad un seq scan era más barato. Al usar
-- una distribución realista (2 años de histórico), el índice sí se usa
-- como se esperaba.
