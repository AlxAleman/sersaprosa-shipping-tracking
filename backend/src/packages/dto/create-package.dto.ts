import { IsNumber, IsPositive, IsString, IsUUID, MaxLength, MinLength } from 'class-validator';

export class CreatePackageDto {
  @IsString()
  @MinLength(3)
  @MaxLength(255)
  descripcion: string;

  @IsNumber()
  @IsPositive()
  pesoKg: number;

  @IsUUID()
  sucursalOrigenId: string;

  @IsUUID()
  sucursalDestinoId: string;
}
