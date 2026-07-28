import { Module } from '@nestjs/common';
import { TypeOrmModule } from '@nestjs/typeorm';
import { Paquete } from './entities/paquete.entity';
import { EstadoEnvio } from './entities/estado-envio.entity';
import { Vehiculo } from '../vehiculos/entities/vehiculo.entity';
import { Repartidor } from '../repartidores/entities/repartidor.entity';
import { Sucursal } from '../sucursales/entities/sucursal.entity';
import { PackagesController } from './packages.controller';
import { PackagesService } from './packages.service';
import { PackagesRepository } from './packages.repository';

@Module({
  imports: [TypeOrmModule.forFeature([Paquete, EstadoEnvio, Vehiculo, Repartidor, Sucursal])],
  controllers: [PackagesController],
  providers: [PackagesService, PackagesRepository],
})
export class PackagesModule {}
