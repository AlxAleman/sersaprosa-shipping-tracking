import {
  Column,
  CreateDateColumn,
  Entity,
  JoinColumn,
  ManyToOne,
  PrimaryGeneratedColumn,
} from 'typeorm';
import { Sucursal } from '../../sucursales/entities/sucursal.entity';
import { Vehiculo } from '../../vehiculos/entities/vehiculo.entity';

@Entity('repartidores')
export class Repartidor {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @Column({ length: 150 })
  nombre: string;

  @Column({ length: 30, nullable: true })
  telefono?: string;

  @Column({ default: true })
  activo: boolean;

  @ManyToOne(() => Sucursal, { onDelete: 'RESTRICT' })
  @JoinColumn({ name: 'sucursal_id' })
  sucursal: Sucursal;

  @Column({ name: 'sucursal_id' })
  sucursalId: string;

  @ManyToOne(() => Vehiculo, { onDelete: 'SET NULL', nullable: true })
  @JoinColumn({ name: 'vehiculo_id' })
  vehiculo?: Vehiculo;

  @Column({ name: 'vehiculo_id', nullable: true })
  vehiculoId?: string;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt: Date;
}
