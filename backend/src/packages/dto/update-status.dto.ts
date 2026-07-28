import { IsEnum, IsOptional, IsUUID } from 'class-validator';
import { EstadoPaquete } from '../entities/estado-paquete.enum';

export class UpdateStatusDto {
  @IsEnum(EstadoPaquete)
  estado: EstadoPaquete;

  @IsOptional()
  @IsUUID()
  repartidorId?: string;

  @IsOptional()
  @IsUUID()
  vehiculoId?: string;
}
