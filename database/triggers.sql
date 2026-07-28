-- =====================================================================
-- Trigger de validación de negocio
-- Regla: no se puede cambiar el estado de un paquete a 'EN_TRANSITO'
-- si no tiene repartidor y vehículo asignados, o si el vehículo
-- asignado no está activo.
-- =====================================================================

CREATE OR REPLACE FUNCTION fn_validar_transicion_en_transito()
RETURNS TRIGGER AS $$
DECLARE
  vehiculo_activo BOOLEAN;
BEGIN
  IF NEW.estado = 'EN_TRANSITO' THEN

    IF NEW.repartidor_id IS NULL THEN
      RAISE EXCEPTION
        'No se puede marcar el paquete % como EN_TRANSITO sin un repartidor asignado',
        NEW.tracking_number
        USING ERRCODE = 'check_violation';
    END IF;

    IF NEW.vehiculo_id IS NULL THEN
      RAISE EXCEPTION
        'No se puede marcar el paquete % como EN_TRANSITO sin un vehículo asignado',
        NEW.tracking_number
        USING ERRCODE = 'check_violation';
    END IF;

    SELECT activo INTO vehiculo_activo
    FROM vehiculos
    WHERE id = NEW.vehiculo_id;

    IF vehiculo_activo IS DISTINCT FROM TRUE THEN
      RAISE EXCEPTION
        'No se puede marcar el paquete % como EN_TRANSITO: el vehículo asignado no está activo',
        NEW.tracking_number
        USING ERRCODE = 'check_violation';
    END IF;

  END IF;

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- BEFORE UPDATE porque necesitamos poder abortar el cambio (RETURN NULL/RAISE)
-- antes de que se persista la fila.
CREATE TRIGGER trg_validar_transicion_en_transito
BEFORE UPDATE OF estado ON paquetes
FOR EACH ROW
WHEN (NEW.estado = 'EN_TRANSITO')
EXECUTE FUNCTION fn_validar_transicion_en_transito();

-- También debe aplicar si el paquete se INSERTA directamente en EN_TRANSITO
CREATE TRIGGER trg_validar_transicion_en_transito_insert
BEFORE INSERT ON paquetes
FOR EACH ROW
WHEN (NEW.estado = 'EN_TRANSITO')
EXECUTE FUNCTION fn_validar_transicion_en_transito();
