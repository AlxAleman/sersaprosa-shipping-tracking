import { Injectable } from '@nestjs/common';
import { InjectRepository } from '@nestjs/typeorm';
import { Repository } from 'typeorm';
import { Paquete } from './entities/paquete.entity';
import { Vehiculo } from '../vehiculos/entities/vehiculo.entity';
import { Repartidor } from '../repartidores/entities/repartidor.entity';

@Injectable()
export class PackagesRepository {
  constructor(
    @InjectRepository(Paquete)
    private readonly paqueteRepository: Repository<Paquete>,
    @InjectRepository(Vehiculo)
    private readonly vehiculoRepository: Repository<Vehiculo>,
    @InjectRepository(Repartidor)
    private readonly repartidorRepository: Repository<Repartidor>,
  ) {}

  create(data: Partial<Paquete>): Promise<Paquete> {
    const paquete = this.paqueteRepository.create(data);
    return this.paqueteRepository.save(paquete);
  }

  findAll(): Promise<Paquete[]> {
    return this.paqueteRepository.find({
      order: { fechaCreacion: 'DESC' },
      take: 50,
    });
  }

  findByTrackingNumber(trackingNumber: string): Promise<Paquete | null> {
    return this.paqueteRepository.findOne({
      where: { trackingNumber },
      relations: { historial: true },
      order: { historial: { createdAt: 'ASC' } },
    });
  }

  save(paquete: Paquete): Promise<Paquete> {
    return this.paqueteRepository.save(paquete);
  }

  findVehiculoActivo(vehiculoId: string): Promise<Vehiculo | null> {
    return this.vehiculoRepository.findOne({ where: { id: vehiculoId, activo: true } });
  }

  findVehiculoById(vehiculoId: string): Promise<Vehiculo | null> {
    return this.vehiculoRepository.findOne({ where: { id: vehiculoId } });
  }

  findRepartidorById(repartidorId: string): Promise<Repartidor | null> {
    return this.repartidorRepository.findOne({ where: { id: repartidorId } });
  }
}
