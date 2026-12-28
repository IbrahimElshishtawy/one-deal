import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import {
  AutomotiveGarageService,
  CreateGarageVehicleDto,
  CreateVehicleDocumentDto,
  CreateVehicleHistoryDto,
  GrantVehicleAccessDto,
} from './automotive-garage.service';

@ApiTags('Automotive — My Garage & Vehicle History')
@Controller('automotive')
@UseGuards(JwtAuthGuard)
@ApiBearerAuth()
export class AutomotiveGarageController {
  constructor(private readonly garageService: AutomotiveGarageService) {}

  @Post('garage/vehicles')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Add a personal vehicle to My Garage' })
  createVehicle(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateGarageVehicleDto,
  ) {
    return this.garageService.createVehicle(user.id, dto);
  }

  @Get('garage/vehicles')
  @ApiOperation({ summary: 'List My Garage dashboard with vehicles and alerts' })
  listMyVehicles(
    @CurrentUser() user: AuthenticatedUser,
    @Query('includeArchived') includeArchived?: string,
  ) {
    return this.garageService.listMyVehicles(user.id, includeArchived === 'true');
  }

  @Get('garage/vehicles/:vehicleId')
  @ApiOperation({ summary: 'Get owned vehicle profile with documents and history preview' })
  getOwnedVehicle(
    @CurrentUser() user: AuthenticatedUser,
    @Param('vehicleId', ParseUUIDPipe) vehicleId: string,
  ) {
    return this.garageService.getOwnedVehicle(user.id, vehicleId);
  }

  @Patch('garage/vehicles/:vehicleId')
  @ApiOperation({ summary: 'Update owned vehicle details' })
  updateVehicle(
    @CurrentUser() user: AuthenticatedUser,
    @Param('vehicleId', ParseUUIDPipe) vehicleId: string,
    @Body() dto: Partial<CreateGarageVehicleDto>,
  ) {
    return this.garageService.updateVehicle(user.id, vehicleId, dto);
  }

  @Patch('garage/vehicles/:vehicleId/archive')
  @ApiOperation({ summary: 'Archive an owned vehicle' })
  archiveVehicle(
    @CurrentUser() user: AuthenticatedUser,
    @Param('vehicleId', ParseUUIDPipe) vehicleId: string,
  ) {
    return this.garageService.archiveVehicle(user.id, vehicleId);
  }

  @Post('garage/vehicles/:vehicleId/documents')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Upload/attach a private document to an owned vehicle' })
  addDocument(
    @CurrentUser() user: AuthenticatedUser,
    @Param('vehicleId', ParseUUIDPipe) vehicleId: string,
    @Body() dto: CreateVehicleDocumentDto,
  ) {
    return this.garageService.addDocument(user.id, vehicleId, dto);
  }

  @Delete('garage/vehicles/:vehicleId/documents/:documentId')
  @ApiOperation({ summary: 'Delete an owned vehicle document' })
  deleteDocument(
    @CurrentUser() user: AuthenticatedUser,
    @Param('vehicleId', ParseUUIDPipe) vehicleId: string,
    @Param('documentId', ParseUUIDPipe) documentId: string,
  ) {
    return this.garageService.deleteDocument(user.id, vehicleId, documentId);
  }

  @Post('garage/vehicles/:vehicleId/access-grants')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Grant explicit scoped access to a maintenance provider' })
  grantProviderAccess(
    @CurrentUser() user: AuthenticatedUser,
    @Param('vehicleId', ParseUUIDPipe) vehicleId: string,
    @Body() dto: GrantVehicleAccessDto,
  ) {
    return this.garageService.grantProviderAccess(user.id, vehicleId, dto);
  }

  @Delete('garage/vehicles/:vehicleId/access-grants/:providerAccountId')
  @ApiOperation({ summary: 'Revoke provider access to a vehicle' })
  revokeProviderAccess(
    @CurrentUser() user: AuthenticatedUser,
    @Param('vehicleId', ParseUUIDPipe) vehicleId: string,
    @Param('providerAccountId', ParseUUIDPipe) providerAccountId: string,
  ) {
    return this.garageService.revokeProviderAccess(user.id, vehicleId, providerAccountId);
  }

  @Get('vehicles/:vehicleId/history')
  @ApiOperation({ summary: 'Get unified Vehicle History timeline with trust indicators' })
  listHistory(
    @CurrentUser() user: AuthenticatedUser,
    @Param('vehicleId', ParseUUIDPipe) vehicleId: string,
  ) {
    return this.garageService.listVehicleHistory(user.id, vehicleId);
  }

  @Post('vehicles/:vehicleId/history')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Add an owner or imported history entry (cannot self-verify)' })
  addHistoryRecord(
    @CurrentUser() user: AuthenticatedUser,
    @Param('vehicleId', ParseUUIDPipe) vehicleId: string,
    @Body() dto: CreateVehicleHistoryDto,
  ) {
    return this.garageService.addOwnerHistoryRecord(user.id, vehicleId, dto);
  }

  @Patch('vehicles/:vehicleId/history/:recordId')
  @ApiOperation({ summary: 'Update an unverified owner history record (audited)' })
  updateHistoryRecord(
    @CurrentUser() user: AuthenticatedUser,
    @Param('vehicleId', ParseUUIDPipe) vehicleId: string,
    @Param('recordId', ParseUUIDPipe) recordId: string,
    @Body() dto: Partial<CreateVehicleHistoryDto>,
  ) {
    return this.garageService.updateOwnerHistoryRecord(user.id, vehicleId, recordId, dto);
  }

  @Get('vehicles/:vehicleId/history/:recordId/audit')
  @ApiOperation({ summary: 'Get immutable audit log for a vehicle history record' })
  getHistoryAuditLogs(
    @CurrentUser() user: AuthenticatedUser,
    @Param('vehicleId', ParseUUIDPipe) vehicleId: string,
    @Param('recordId', ParseUUIDPipe) recordId: string,
  ) {
    return this.garageService.getHistoryAuditLogs(user.id, vehicleId, recordId);
  }
}
