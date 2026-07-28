import {
  Column,
  CreateDateColumn,
  Entity,
  JoinColumn,
  ManyToOne,
  OneToMany,
  PrimaryGeneratedColumn,
} from 'typeorm';
import { Sucursal } from '../../sucursales/entities/sucursal.entity';
import { Repartidor } from '../../repartidores/entities/repartidor.entity';
import { Vehiculo } from '../../vehiculos/entities/vehiculo.entity';
import { EstadoPaquete } from './estado-paquete.enum';
import { EstadoEnvio } from './estado-envio.entity';

@Entity('paquetes')
export class Paquete {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({ name: 'tracking_number', length: 30, unique: true })
  trackingNumber: string;

  @Column({ length: 255 })
  descripcion: string;

  @Column({ name: 'peso_kg', type: 'numeric', precision: 8, scale: 2 })
  pesoKg: number;

  @ManyToOne(() => Sucursal, { onDelete: 'RESTRICT' })
  @JoinColumn({ name: 'sucursal_origen_id' })
  sucursalOrigen: Sucursal;

  @Column({ name: 'sucursal_origen_id' })
  sucursalOrigenId: string;

  @ManyToOne(() => Sucursal, { onDelete: 'RESTRICT' })
  @JoinColumn({ name: 'sucursal_destino_id' })
  sucursalDestino: Sucursal;

  @Column({ name: 'sucursal_destino_id' })
  sucursalDestinoId: string;

  @ManyToOne(() => Repartidor, { onDelete: 'SET NULL', nullable: true })
  @JoinColumn({ name: 'repartidor_id' })
  repartidor?: Repartidor;

  @Column({ name: 'repartidor_id', nullable: true })
  repartidorId?: string;

  @ManyToOne(() => Vehiculo, { onDelete: 'SET NULL', nullable: true })
  @JoinColumn({ name: 'vehiculo_id' })
  vehiculo?: Vehiculo;

  @Column({ name: 'vehiculo_id', nullable: true })
  vehiculoId?: string;

  @Column({ type: 'enum', enum: EstadoPaquete, default: EstadoPaquete.REGISTRADO })
  estado: EstadoPaquete;

  @CreateDateColumn({ name: 'fecha_creacion', type: 'timestamptz' })
  fechaCreacion: Date;

  @Column({ name: 'fecha_entrega', type: 'timestamptz', nullable: true })
  fechaEntrega?: Date;

  @OneToMany(() => EstadoEnvio, (historial) => historial.paquete)
  historial: EstadoEnvio[];
}
