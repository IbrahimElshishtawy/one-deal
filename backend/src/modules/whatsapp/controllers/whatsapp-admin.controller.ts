import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Post,
  Put,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { FastifyRequest } from 'fastify';
import { AdminJwtAuthGuard } from '../../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../../admin-auth/guards/permissions.guard';
import {
  CurrentStaff,
  Permissions,
} from '../../admin-auth/decorators/permissions.decorator';
import {
  CreateWhatsAppCampaignDto,
  CreateWhatsAppTemplateDto,
  DisconnectWhatsAppDto,
  ListWhatsAppMessagesQueryDto,
  PreviewWhatsAppCampaignDto,
  SearchWhatsAppCustomersQueryDto,
  SendWhatsAppMessageDto,
  UpdateWhatsAppOtpSettingsDto,
  UpdateWhatsAppTemplateDto,
} from '../dto/whatsapp.dto';
import { WhatsAppConnectionService } from '../services/whatsapp-connection.service';
import { WhatsAppMessageService } from '../services/whatsapp-message.service';
import { WhatsAppOtpService } from '../services/whatsapp-otp.service';
import { WhatsAppTemplateService } from '../services/whatsapp-template.service';

@ApiTags('Admin WhatsApp Management')
@ApiBearerAuth('BearerAuth')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
@Controller('admin/whatsapp')
export class WhatsAppAdminController {
  constructor(
    private readonly connectionService: WhatsAppConnectionService,
    private readonly otpService: WhatsAppOtpService,
    private readonly templateService: WhatsAppTemplateService,
    private readonly messageService: WhatsAppMessageService,
  ) {}

  @Get('overview')
  @Permissions('whatsapp.read')
  @ApiOperation({
    summary: 'Get WhatsApp overview KPIs, connection status, and recent activity',
  })
  async getOverview() {
    return this.messageService.getOverviewStats();
  }

  @Get('connection')
  @Permissions('whatsapp.read')
  @ApiOperation({
    summary: 'Get sanitized WhatsApp connection status (never exposes session secrets)',
  })
  async getConnectionStatus() {
    return this.connectionService.getSanitizedConnectionStatus();
  }

  @Post('connection/qr')
  @Permissions('whatsapp.connect')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Request or refresh a WhatsApp QR pairing code' })
  async requestPairingQr(
    @CurrentStaff('id') staffId: string,
    @Req() req: FastifyRequest,
  ) {
    return this.connectionService.requestPairingQr(
      staffId,
      req.ip,
      req.headers['user-agent'],
    );
  }

  @Post('connection/reconnect')
  @Permissions('whatsapp.connect')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Reconnect WhatsApp device using stored encrypted session' })
  async reconnect(
    @CurrentStaff('id') staffId: string,
    @Req() req: FastifyRequest,
  ) {
    return this.connectionService.reconnect(
      staffId,
      req.ip,
      req.headers['user-agent'],
    );
  }

  @Post('connection/disconnect')
  @Permissions('whatsapp.connect')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Disconnect WhatsApp device and optionally wipe session' })
  async disconnect(
    @Body() dto: DisconnectWhatsAppDto,
    @CurrentStaff('id') staffId: string,
    @Req() req: FastifyRequest,
  ) {
    return this.connectionService.disconnect(
      staffId,
      dto?.clearSession ?? true,
      req.ip,
      req.headers['user-agent'],
    );
  }

  @Get('otp-settings')
  @Permissions('whatsapp.read')
  @ApiOperation({ summary: 'Get WhatsApp OTP & delivery settings' })
  async getOtpSettings() {
    return this.otpService.getOtpSettings();
  }

  @Put('otp-settings')
  @Permissions('whatsapp.settings.manage')
  @ApiOperation({ summary: 'Update WhatsApp OTP & delivery settings within safe bounds' })
  async updateOtpSettings(
    @Body() dto: UpdateWhatsAppOtpSettingsDto,
    @CurrentStaff('id') staffId: string,
    @Req() req: FastifyRequest,
  ) {
    return this.otpService.updateOtpSettings(
      dto,
      staffId,
      req.ip,
      req.headers['user-agent'],
    );
  }

  @Get('templates')
  @Permissions('whatsapp.read')
  @ApiOperation({ summary: 'List WhatsApp message templates' })
  async listTemplates(@Query('category') category?: string) {
    const items = await this.templateService.listTemplates(category);
    return { items };
  }

  @Post('templates')
  @Permissions('whatsapp.templates.manage')
  @ApiOperation({ summary: 'Create a reusable WhatsApp message template' })
  async createTemplate(
    @Body() dto: CreateWhatsAppTemplateDto,
    @CurrentStaff('id') staffId: string,
    @Req() req: FastifyRequest,
  ) {
    return this.templateService.createTemplate(
      dto,
      staffId,
      req.ip,
      req.headers['user-agent'],
    );
  }

  @Put('templates/:id')
  @Permissions('whatsapp.templates.manage')
  @ApiOperation({ summary: 'Update a WhatsApp message template' })
  async updateTemplate(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateWhatsAppTemplateDto,
    @CurrentStaff('id') staffId: string,
    @Req() req: FastifyRequest,
  ) {
    return this.templateService.updateTemplate(
      id,
      dto,
      staffId,
      req.ip,
      req.headers['user-agent'],
    );
  }

  @Get('customers')
  @Permissions('whatsapp.read')
  @ApiOperation({ summary: 'Search eligible customers for WhatsApp messaging' })
  async searchCustomers(@Query() query: SearchWhatsAppCustomersQueryDto) {
    return this.messageService.searchEligibleCustomers(query);
  }

  @Get('messages')
  @Permissions('whatsapp.read')
  @ApiOperation({ summary: 'List paginated WhatsApp message delivery logs' })
  async listMessages(@Query() query: ListWhatsAppMessagesQueryDto) {
    return this.messageService.listMessages(query);
  }

  @Post('messages/send')
  @Permissions('whatsapp.messages.send')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Queue a single direct or template WhatsApp message' })
  async sendMessage(
    @Body() dto: SendWhatsAppMessageDto,
    @CurrentStaff('id') staffId: string,
    @Req() req: FastifyRequest,
  ) {
    return this.messageService.sendDirectMessage(
      dto,
      staffId,
      req.ip,
      req.headers['user-agent'],
    );
  }

  @Get('campaigns')
  @Permissions('whatsapp.read')
  @ApiOperation({ summary: 'List WhatsApp campaigns and progress metrics' })
  async listCampaigns() {
    return this.messageService.listCampaigns();
  }

  @Post('campaigns/preview')
  @Permissions('whatsapp.campaigns.manage')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Preview eligible recipients and rendered message for a campaign' })
  async previewCampaign(@Body() dto: PreviewWhatsAppCampaignDto) {
    return this.messageService.previewCampaign(dto);
  }

  @Post('campaigns')
  @Permissions('whatsapp.campaigns.manage')
  @ApiOperation({ summary: 'Create a WhatsApp campaign (and optionally start sending)' })
  async createCampaign(
    @Body() dto: CreateWhatsAppCampaignDto,
    @CurrentStaff('id') staffId: string,
    @Req() req: FastifyRequest,
  ) {
    return this.messageService.createCampaign(
      dto,
      staffId,
      req.ip,
      req.headers['user-agent'],
    );
  }

  @Post('campaigns/:id/send')
  @Permissions('whatsapp.campaigns.manage')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Confirm and enqueue a draft WhatsApp campaign' })
  async sendCampaign(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentStaff('id') staffId: string,
    @Req() req: FastifyRequest,
  ) {
    return this.messageService.sendCampaign(
      id,
      staffId,
      req.ip,
      req.headers['user-agent'],
    );
  }
}
