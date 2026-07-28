import { Column, CreateDateColumn, Entity, JoinColumn, ManyToOne, PrimaryGeneratedColumn } from 'typeorm';
import { Paquete } from './paquete.entity';
import { EstadoPaquete } from './estado-paquete.enum';

@Entity('estados_envio')
export class EstadoEnvio {
  @PrimaryGeneratedColumn('uuid')
  id: string;

  @ManyToOne(() => Paquete, (paquete) => paquete.historial, { onDelete: 'CASCADE' })
  @JoinColumn({ name: 'paquete_id' })
  paquete: Paquete;

  @Column({ name: 'paquete_id' })
  paqueteId: string;

  @Column({ type: 'enum', enum: EstadoPaquete })
  estado: EstadoPaquete;

  @Column({ length: 255, nullable: true })
  ubicacion?: string;

  @Column({ length: 500, nullable: true })
  comentario?: string;

  @CreateDateColumn({ name: 'created_at', type: 'timestamptz' })
  createdAt: Date;
}
