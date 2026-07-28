-- =====================================================================
-- Pruebas manuales para trg_validar_transicion_en_transito
-- Ejecutar en orden dentro de una transacción para poder hacer ROLLBACK
-- =====================================================================

BEGIN;

-- Datos base
INSERT INTO sucursales (id, nombre, direccion, ciudad)
VALUES ('11111111-1111-1111-1111-111111111111', 'Sucursal Centro', 'Av. Siempre Viva 123', 'Ciudad de Guatemala');

INSERT INTO vehiculos (id, placa, tipo, activo, sucursal_id)
VALUES
  ('22222222-2222-2222-2222-222222222222', 'P-001ABC', 'moto', TRUE,  '11111111-1111-1111-1111-111111111111'),
  ('33333333-3333-3333-3333-333333333333', 'P-002XYZ', 'moto', FALSE, '11111111-1111-1111-1111-111111111111');

INSERT INTO repartidores (id, nombre, sucursal_id, vehiculo_id)
VALUES ('44444444-4444-4444-4444-444444444444', 'Juan Pérez', '11111111-1111-1111-1111-111111111111', '22222222-2222-2222-2222-222222222222');

INSERT INTO paquetes (id, tracking_number, descripcion, peso_kg, sucursal_origen_id, sucursal_destino_id)
VALUES ('55555555-5555-5555-5555-555555555555', 'TRK-0001', 'Caja de libros', 2.5,
        '11111111-1111-1111-1111-111111111111', '11111111-1111-1111-1111-111111111111');

-- CASO 1 (INVÁLIDO): sin repartidor ni vehículo -> debe fallar
DO $$
BEGIN
  BEGIN
    UPDATE paquetes SET estado = 'EN_TRANSITO' WHERE tracking_number = 'TRK-0001';
    RAISE EXCEPTION 'FALLÓ: se permitió EN_TRANSITO sin repartidor/vehículo';
  EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'OK: rechazado correctamente (sin repartidor/vehículo)';
  END;
END $$;

-- CASO 2 (INVÁLIDO): vehículo asignado pero inactivo -> debe fallar
UPDATE paquetes
SET repartidor_id = '44444444-4444-4444-4444-444444444444',
    vehiculo_id   = '33333333-3333-3333-3333-333333333333' -- inactivo
WHERE tracking_number = 'TRK-0001';

DO $$
BEGIN
  BEGIN
    UPDATE paquetes SET estado = 'EN_TRANSITO' WHERE tracking_number = 'TRK-0001';
    RAISE EXCEPTION 'FALLÓ: se permitió EN_TRANSITO con vehículo inactivo';
  EXCEPTION WHEN check_violation THEN
    RAISE NOTICE 'OK: rechazado correctamente (vehículo inactivo)';
  END;
END $$;

-- CASO 3 (VÁLIDO): repartidor + vehículo activo -> debe funcionar
UPDATE paquetes
SET vehiculo_id = '22222222-2222-2222-2222-222222222222' -- activo
WHERE tracking_number = 'TRK-0001';

UPDATE paquetes SET estado = 'EN_TRANSITO' WHERE tracking_number = 'TRK-0001';

DO $$
DECLARE
  estado_actual estado_paquete;
BEGIN
  SELECT estado INTO estado_actual FROM paquetes WHERE tracking_number = 'TRK-0001';
  IF estado_actual = 'EN_TRANSITO' THEN
    RAISE NOTICE 'OK: transición válida aceptada correctamente';
  ELSE
    RAISE EXCEPTION 'FALLÓ: la transición válida no se aplicó';
  END IF;
END $$;

-- Verificar que el historial se registró vía trg_registrar_historial_estado
SELECT estado, created_at FROM estados_envio
WHERE paquete_id = '55555555-5555-5555-5555-555555555555'
ORDER BY created_at;

ROLLBACK; -- no dejamos datos de prueba en la base
