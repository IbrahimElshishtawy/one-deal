import {
  Controller,
  Get,
  Put,
  Body,
  UseGuards,
  Req,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { FastifyRequest } from 'fastify';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  Permissions,
  CurrentStaff,
} from '../admin-auth/decorators/permissions.decorator';
import { AuthPolicyService } from './auth-policy.service';
import { UpdateAuthPolicyDto } from './dto/update-auth-policy.dto';

@ApiTags('Authentication Policy')
@Controller()
export class AuthPolicyController {
  constructor(private readonly authPolicyService: AuthPolicyService) {}

  @Get('auth/policy/public')
  @ApiOperation({ summary: 'Get public authentication capabilities and policy' })
  async getPublicPolicy() {
    return this.authPolicyService.getPublicPolicy();
  }

  @Get('admin/auth-policy')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('settings.read')
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'Get full authentication security policy (Admin)' })
  async getAdminPolicy() {
    return this.authPolicyService.getPolicy();
  }

  @Put('admin/auth-policy')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('settings.update')
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({
    summary: 'Update authentication security policy (Admin, enforced live)',
  })
  async updateAdminPolicy(
    @Body() dto: UpdateAuthPolicyDto,
    @CurrentStaff('id') staffId: string,
    @Req() req: FastifyRequest,
  ) {
    return this.authPolicyService.updatePolicy(
      dto,
      staffId,
      req.ip,
      req.headers['user-agent'],
    );
  }
}
