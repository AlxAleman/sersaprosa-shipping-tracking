export type EstadoPaquete =
  | 'REGISTRADO'
  | 'EN_SUCURSAL'
  | 'EN_TRANSITO'
  | 'ENTREGADO'
  | 'CANCELADO';

export interface EstadoEnvio {
  id: string;
  estado: EstadoPaquete;
  ubicacion?: string;
  comentario?: string;
  createdAt: string;
}

export interface Paquete {
  id: string;
  trackingNumber: string;
  descripcion: string;
  pesoKg: number;
  estado: EstadoPaquete;
  fechaCreacion: string;
  fechaEntrega?: string;
  historial: EstadoEnvio[];
}
