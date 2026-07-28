-- =====================================================================
-- Datos semilla para pruebas locales / demo
-- =====================================================================

-- Usuario de prueba para login (POST /api/v1/auth/login)
--   email:    admin@sersaprosa.test
--   password: Sersaprosa123!
INSERT INTO usuarios (email, password_hash, nombre, rol)
VALUES (
  'admin@sersaprosa.test',
  '$2b$10$eBTpUl2pljkqdu68hMAVguBHiGyma3..5gIGjS8KzrBZc7SbcZPY.',
  'Administrador Demo',
  'ADMIN'
)
ON CONFLICT (email) DO NOTHING;

-- Sucursales
INSERT INTO sucursales (id, nombre, direccion, ciudad)
VALUES
  ('8bcbb5b5-cd1e-4237-87ea-bf7a7d4ea286', 'Sucursal Centro', 'Av. Central 100', 'Ciudad de Guatemala'),
  ('b91f4286-8282-4bc0-8a9a-56c11e9ec415', 'Sucursal Norte', 'Blvd. Norte 250', 'Mixco')
ON CONFLICT (id) DO NOTHING;

-- Vehículos
INSERT INTO vehiculos (id, placa, tipo, activo, sucursal_id)
VALUES
  ('a518cb8b-ab5c-4d4f-a315-1d8aebe7b747', 'P-100AAA', 'moto', TRUE, '8bcbb5b5-cd1e-4237-87ea-bf7a7d4ea286'),
  ('14310439-9e62-4478-bb9c-de1ddff9a5f9', 'P-200BBB', 'camioneta', TRUE, 'b91f4286-8282-4bc0-8a9a-56c11e9ec415')
ON CONFLICT (id) DO NOTHING;

-- Repartidores
INSERT INTO repartidores (id, nombre, telefono, sucursal_id, vehiculo_id)
VALUES
  ('fdba50a5-e174-48ec-b6fe-bf5870f53663', 'Carlos Ramírez', '+502 5555-0001', '8bcbb5b5-cd1e-4237-87ea-bf7a7d4ea286', 'a518cb8b-ab5c-4d4f-a315-1d8aebe7b747'),
  ('eb94ebe6-7683-4a77-8468-fff864809763', 'Ana López', '+502 5555-0002', 'b91f4286-8282-4bc0-8a9a-56c11e9ec415', '14310439-9e62-4478-bb9c-de1ddff9a5f9')
ON CONFLICT (id) DO NOTHING;

-- ---------------------------------------------------------------------
-- Paquetes de ejemplo, uno por cada estado posible.
-- Cada INSERT dispara trg_registrar_historial_estado (crea el primer
-- registro de historial); los pasos previos se agregan a mano con
-- fechas ficticias para que el timeline se vea realista.
-- ---------------------------------------------------------------------

-- TRK-DEMO-0001 — recién registrado, sin repartidor/vehículo aún
INSERT INTO paquetes (tracking_number, descripcion, peso_kg, sucursal_origen_id, sucursal_destino_id, estado, fecha_creacion)
VALUES ('TRK-DEMO-0001', 'Paquete de demostración', 3.20,
        '8bcbb5b5-cd1e-4237-87ea-bf7a7d4ea286', 'b91f4286-8282-4bc0-8a9a-56c11e9ec415',
        'REGISTRADO', now() - interval '1 hour')
ON CONFLICT (tracking_number) DO NOTHING;

-- TRK-DEMO-0002 — ya está en la sucursal de origen
INSERT INTO paquetes (tracking_number, descripcion, peso_kg, sucursal_origen_id, sucursal_destino_id, estado, fecha_creacion)
VALUES ('TRK-DEMO-0002', 'Repuestos electrónicos', 1.80,
        'b91f4286-8282-4bc0-8a9a-56c11e9ec415', '8bcbb5b5-cd1e-4237-87ea-bf7a7d4ea286',
        'EN_SUCURSAL', now() - interval '2 days')
ON CONFLICT (tracking_number) DO NOTHING;
INSERT INTO estados_envio (paquete_id, estado, comentario, created_at)
SELECT id, 'REGISTRADO', 'Cambio de estado registrado automáticamente', now() - interval '2 days'
FROM paquetes WHERE tracking_number = 'TRK-DEMO-0002';

-- TRK-DEMO-0003 — en tránsito, con repartidor y vehículo asignados
INSERT INTO paquetes (tracking_number, descripcion, peso_kg, sucursal_origen_id, sucursal_destino_id, repartidor_id, vehiculo_id, estado, fecha_creacion)
VALUES ('TRK-DEMO-0003', 'Documentos legales', 0.50,
        '8bcbb5b5-cd1e-4237-87ea-bf7a7d4ea286', 'b91f4286-8282-4bc0-8a9a-56c11e9ec415',
        'fdba50a5-e174-48ec-b6fe-bf5870f53663', 'a518cb8b-ab5c-4d4f-a315-1d8aebe7b747',
        'EN_TRANSITO', now() - interval '3 days')
ON CONFLICT (tracking_number) DO NOTHING;
INSERT INTO estados_envio (paquete_id, estado, comentario, created_at)
SELECT id, 'REGISTRADO', 'Cambio de estado registrado automáticamente', now() - interval '3 days'
FROM paquetes WHERE tracking_number = 'TRK-DEMO-0003';
INSERT INTO estados_envio (paquete_id, estado, comentario, created_at)
SELECT id, 'EN_SUCURSAL', 'Cambio de estado registrado automáticamente', now() - interval '2 days'
FROM paquetes WHERE tracking_number = 'TRK-DEMO-0003';

-- TRK-DEMO-0004 — entregado
INSERT INTO paquetes (tracking_number, descripcion, peso_kg, sucursal_origen_id, sucursal_destino_id, repartidor_id, vehiculo_id, estado, fecha_creacion, fecha_entrega)
VALUES ('TRK-DEMO-0004', 'Equipo de cómputo', 5.40,
        'b91f4286-8282-4bc0-8a9a-56c11e9ec415', '8bcbb5b5-cd1e-4237-87ea-bf7a7d4ea286',
        'eb94ebe6-7683-4a77-8468-fff864809763', '14310439-9e62-4478-bb9c-de1ddff9a5f9',
        'ENTREGADO', now() - interval '5 days', now() - interval '1 day')
ON CONFLICT (tracking_number) DO NOTHING;
INSERT INTO estados_envio (paquete_id, estado, comentario, created_at)
SELECT id, 'REGISTRADO', 'Cambio de estado registrado automáticamente', now() - interval '5 days'
FROM paquetes WHERE tracking_number = 'TRK-DEMO-0004';
INSERT INTO estados_envio (paquete_id, estado, comentario, created_at)
SELECT id, 'EN_SUCURSAL', 'Cambio de estado registrado automáticamente', now() - interval '4 days'
FROM paquetes WHERE tracking_number = 'TRK-DEMO-0004';
INSERT INTO estados_envio (paquete_id, estado, comentario, created_at)
SELECT id, 'EN_TRANSITO', 'Cambio de estado registrado automáticamente', now() - interval '2 days'
FROM paquetes WHERE tracking_number = 'TRK-DEMO-0004';

-- TRK-DEMO-0005 — cancelado
INSERT INTO paquetes (tracking_number, descripcion, peso_kg, sucursal_origen_id, sucursal_destino_id, estado, fecha_creacion)
VALUES ('TRK-DEMO-0005', 'Muestras de laboratorio', 0.90,
        '8bcbb5b5-cd1e-4237-87ea-bf7a7d4ea286', 'b91f4286-8282-4bc0-8a9a-56c11e9ec415',
        'CANCELADO', now() - interval '2 days')
ON CONFLICT (tracking_number) DO NOTHING;
INSERT INTO estados_envio (paquete_id, estado, comentario, created_at)
SELECT id, 'REGISTRADO', 'Cambio de estado registrado automáticamente', now() - interval '2 days'
FROM paquetes WHERE tracking_number = 'TRK-DEMO-0005';
UPDATE estados_envio SET comentario = 'El cliente canceló el envío'
WHERE paquete_id = (SELECT id FROM paquetes WHERE tracking_number = 'TRK-DEMO-0005')
  AND estado = 'CANCELADO';
