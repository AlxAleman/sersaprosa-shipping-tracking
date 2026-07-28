import { Body, Controller, Get, HttpCode, HttpStatus, Param, Patch, Post, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { PackagesService } from './packages.service';
import { CreatePackageDto } from './dto/create-package.dto';
import { UpdateStatusDto } from './dto/update-status.dto';

@Controller('api/v1/packages')
@UseGuards(JwtAuthGuard)
export class PackagesController {
  constructor(private readonly packagesService: PackagesService) {}

  @Post()
  create(@Body() dto: CreatePackageDto) {
    return this.packagesService.create(dto);
  }

  @Get()
  findAll() {
    return this.packagesService.findAll();
  }

  @Get(':trackingNumber')
  findOne(@Param('trackingNumber') trackingNumber: string) {
    return this.packagesService.findByTrackingNumber(trackingNumber);
  }

  @Patch(':trackingNumber/status')
  @HttpCode(HttpStatus.OK)
  updateStatus(@Param('trackingNumber') trackingNumber: string, @Body() dto: UpdateStatusDto) {
    return this.packagesService.updateStatus(trackingNumber, dto);
  }
}
