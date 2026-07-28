import { BadRequestException, ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import { PackagesRepository } from './packages.repository';
import { CreatePackageDto } from './dto/create-package.dto';
import { UpdateStatusDto } from './dto/update-status.dto';
import { EstadoPaquete } from './entities/estado-paquete.enum';
import { Paquete } from './entities/paquete.entity';

@Injectable()
export class PackagesService {
  constructor(private readonly packagesRepository: PackagesRepository) {}

  async create(dto: CreatePackageDto): Promise<Paquete> {
    return this.packagesRepository.create({
      trackingNumber: this.generateTrackingNumber(),
      descripcion: dto.descripcion,
      pesoKg: dto.pesoKg,
      sucursalOrigenId: dto.sucursalOrigenId,
      sucursalDestinoId: dto.sucursalDestinoId,
      estado: EstadoPaquete.REGISTRADO,
    });
  }

  findAll(): Promise<Paquete[]> {
    return this.packagesRepository.findAll();
  }

  async findByTrackingNumber(trackingNumber: string): Promise<Paquete> {
    const paquete = await this.packagesRepository.findByTrackingNumber(trackingNumber);
    if (!paquete) {
      throw new NotFoundException(`No existe un paquete con tracking number ${trackingNumber}`);
    }
    return paquete;
  }

  async updateStatus(trackingNumber: string, dto: UpdateStatusDto): Promise<Paquete> {
    const paquete = await this.findByTrackingNumber(trackingNumber);

    // Validación de existencia de las FKs antes de guardar: si se manda un
    // repartidorId/vehiculoId que no existe, es un 404 claro en vez de dejar
    // que la violación de foreign key en Postgres termine como un 500.
    if (dto.repartidorId) {
      const repartidor = await this.packagesRepository.findRepartidorById(dto.repartidorId);
      if (!repartidor) {
        throw new NotFoundException(`No existe un repartidor con id ${dto.repartidorId}`);
      }
    }

    if (dto.vehiculoId) {
      const vehiculo = await this.packagesRepository.findVehiculoById(dto.vehiculoId);
      if (!vehiculo) {
        throw new NotFoundException(`No existe un vehículo con id ${dto.vehiculoId}`);
      }
    }

    const repartidorId = dto.repartidorId ?? paquete.repartidorId;
    const vehiculoId = dto.vehiculoId ?? paquete.vehiculoId;

    // Réplica a nivel de servicio de la regla que también protege el
    // trigger `trg_validar_transicion_en_transito` en la base de datos:
    // no se puede pasar a EN_TRANSITO sin repartidor y vehículo activo.
    if (dto.estado === EstadoPaquete.EN_TRANSITO) {
      if (!repartidorId || !vehiculoId) {
        throw new BadRequestException(
          'No se puede marcar el paquete como EN_TRANSITO sin repartidor y vehículo asignados',
        );
      }

      const vehiculoActivo = await this.packagesRepository.findVehiculoActivo(vehiculoId);
      if (!vehiculoActivo) {
        throw new ConflictException(
          'No se puede marcar el paquete como EN_TRANSITO: el vehículo asignado no está activo',
        );
      }
    }

    paquete.estado = dto.estado;
    if (dto.repartidorId) paquete.repartidorId = dto.repartidorId;
    if (dto.vehiculoId) paquete.vehiculoId = dto.vehiculoId;
    if (dto.estado === EstadoPaquete.ENTREGADO) paquete.fechaEntrega = new Date();

    return this.packagesRepository.save(paquete);
  }

  private generateTrackingNumber(): string {
    const timestamp = Date.now().toString(36).toUpperCase();
    const random = Math.random().toString(36).slice(2, 8).toUpperCase();
    return `TRK-${timestamp}-${random}`;
  }
}
