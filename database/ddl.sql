-- =====================================================================
-- DDL — Módulo de Gestión de Envíos y Rastreo (Logística)
-- Motor: PostgreSQL 15+
-- =====================================================================

-- Extensión para generar UUIDs
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ---------------------------------------------------------------------
-- Tipos enumerados
-- ---------------------------------------------------------------------
CREATE TYPE estado_paquete AS ENUM (
  'REGISTRADO',
  'EN_SUCURSAL',
  'EN_TRANSITO',
  'ENTREGADO',
  'CANCELADO'
);

CREATE TYPE rol_usuario AS ENUM ('ADMIN', 'OPERADOR', 'REPARTIDOR');

-- ---------------------------------------------------------------------
-- usuarios (auth)
-- ---------------------------------------------------------------------
CREATE TABLE usuarios (
  id             UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email          VARCHAR(150) NOT NULL UNIQUE,
  password_hash  VARCHAR(255) NOT NULL,
  nombre         VARCHAR(150) NOT NULL,
  rol            rol_usuario NOT NULL DEFAULT 'OPERADOR',
  activo         BOOLEAN NOT NULL DEFAULT TRUE,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------
-- sucursales
-- ---------------------------------------------------------------------
CREATE TABLE sucursales (
  id          UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  nombre      VARCHAR(150) NOT NULL,
  direccion   VARCHAR(255) NOT NULL,
  ciudad      VARCHAR(100) NOT NULL,
  activo      BOOLEAN NOT NULL DEFAULT TRUE,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------
-- vehiculos
-- ---------------------------------------------------------------------
CREATE TABLE vehiculos (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  placa         VARCHAR(20) NOT NULL UNIQUE,
  tipo          VARCHAR(50) NOT NULL, -- moto, camioneta, camion, etc.
  activo        BOOLEAN NOT NULL DEFAULT TRUE,
  sucursal_id   UUID NOT NULL REFERENCES sucursales(id) ON DELETE RESTRICT,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_vehiculos_sucursal ON vehiculos(sucursal_id);

-- ---------------------------------------------------------------------
-- repartidores
-- ---------------------------------------------------------------------
CREATE TABLE repartidores (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  nombre        VARCHAR(150) NOT NULL,
  telefono      VARCHAR(30),
  activo        BOOLEAN NOT NULL DEFAULT TRUE,
  sucursal_id   UUID NOT NULL REFERENCES sucursales(id) ON DELETE RESTRICT,
  vehiculo_id   UUID REFERENCES vehiculos(id) ON DELETE SET NULL,
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX idx_repartidores_sucursal ON repartidores(sucursal_id);
CREATE INDEX idx_repartidores_vehiculo ON repartidores(vehiculo_id);

-- ---------------------------------------------------------------------
-- paquetes
-- ---------------------------------------------------------------------
CREATE TABLE paquetes (
  id                    UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tracking_number       VARCHAR(30) NOT NULL UNIQUE,
  descripcion           VARCHAR(255) NOT NULL,
  peso_kg               NUMERIC(8, 2) NOT NULL CHECK (peso_kg > 0),
  sucursal_origen_id    UUID NOT NULL REFERENCES sucursales(id) ON DELETE RESTRICT,
  sucursal_destino_id   UUID NOT NULL REFERENCES sucursales(id) ON DELETE RESTRICT,
  repartidor_id         UUID REFERENCES repartidores(id) ON DELETE SET NULL,
  vehiculo_id           UUID REFERENCES vehiculos(id) ON DELETE SET NULL,
  estado                estado_paquete NOT NULL DEFAULT 'REGISTRADO',
  fecha_creacion         TIMESTAMPTZ NOT NULL DEFAULT now(),
  fecha_entrega          TIMESTAMPTZ
);

-- Índice compuesto: acelera el reporte "entregados por sucursal en el último mes"
-- (ver /database/queries.sql para el análisis completo)
CREATE INDEX idx_paquetes_sucursal_estado_fecha
  ON paquetes (sucursal_origen_id, estado, fecha_entrega);

CREATE INDEX idx_paquetes_tracking_number ON paquetes (tracking_number);
CREATE INDEX idx_paquetes_repartidor ON paquetes (repartidor_id);
CREATE INDEX idx_paquetes_vehiculo ON paquetes (vehiculo_id);

-- ---------------------------------------------------------------------
-- estados_envio (historial de estados de un paquete)
-- ---------------------------------------------------------------------
CREATE TABLE estados_envio (
  id            UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  paquete_id    UUID NOT NULL REFERENCES paquetes(id) ON DELETE CASCADE,
  estado        estado_paquete NOT NULL,
  ubicacion     VARCHAR(255),
  comentario    VARCHAR(500),
  created_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Acelera GET /packages/:tracking_number (historial ordenado por fecha)
CREATE INDEX idx_estados_envio_paquete_fecha ON estados_envio (paquete_id, created_at);

-- ---------------------------------------------------------------------
-- Trigger: registrar automáticamente el historial cuando cambia el estado
-- ---------------------------------------------------------------------
CREATE OR REPLACE FUNCTION fn_registrar_historial_estado()
RETURNS TRIGGER AS $$
BEGIN
  IF (TG_OP = 'INSERT') OR (NEW.estado IS DISTINCT FROM OLD.estado) THEN
    INSERT INTO estados_envio (paquete_id, estado, ubicacion, comentario)
    VALUES (NEW.id, NEW.estado, NULL, 'Cambio de estado registrado automáticamente');
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_registrar_historial_estado
AFTER INSERT OR UPDATE OF estado ON paquetes
FOR EACH ROW
EXECUTE FUNCTION fn_registrar_historial_estado();

-- Nota: el trigger de VALIDACIÓN (impedir pasar a 'EN_TRANSITO' sin
-- repartidor/vehículo activo) vive en /database/triggers.sql
