import type { EstadoPaquete } from '../types/package';

export const ESTADO_LABEL: Record<EstadoPaquete, string> = {
  REGISTRADO: 'Registrado',
  EN_SUCURSAL: 'En sucursal',
  EN_TRANSITO: 'En tránsito',
  ENTREGADO: 'Entregado',
  CANCELADO: 'Cancelado',
};
