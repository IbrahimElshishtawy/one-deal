import {
  Body,
  Controller,
  Get,
  Param,
  Patch,
  Post,
  Put,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import type { FastifyRequest } from 'fastify';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import type { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import { EnterpriseOpsService } from './enterprise-ops.service';

@Controller()
export class EnterpriseOpsController {
  constructor(private readonly service: EnterpriseOpsService) {}

  // Public Knowledge Base for Flutter App
  @Get('knowledge-base')
  listPublicKb(@Query('category') category?: string, @Query('q') q?: string) {
    return this.service.listPublicKbArticles(category, q);
  }

  // Authenticated User Support Live Chat (isolated from private buyer-seller chats)
  @Post('support-chat/session')
  @UseGuards(JwtAuthGuard)
  startSupportChat(
    @Req() req: FastifyRequest & { user: { id: string } },
    @Body('subject') subject?: string,
  ) {
    return this.service.startOrGetUserSupportChat(req.user.id, subject);
  }

  @Post('support-chat/session/:id/messages')
  @UseGuards(JwtAuthGuard)
  sendUserChatMessage(
    @Param('id') id: string,
    @Req() req: FastifyRequest & { user: { id: string } },
    @Body('body') body: string,
    @Body('attachmentUrl') attachmentUrl?: string,
  ) {
    return this.service.sendUserSupportMessage(
      id,
      req.user.id,
      body,
      attachmentUrl,
    );
  }

  // Admin Customer Support & SLA
  @Get('admin/support/dashboard')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('support.tickets.read')
  getSupportDashboard() {
    return this.service.getSupportDashboard();
  }

  @Get('admin/support/enterprise-tickets')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('support.tickets.read')
  listTickets(
    @Query('status') status?: string,
    @Query('priority') priority?: string,
    @Query('category') category?: string,
    @Query('q') q?: string,
  ) {
    return this.service.listAdminTickets({ status, priority, category, q });
  }

  @Post('admin/support/enterprise-tickets')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('support.tickets.create')
  createTicket(
    @Body() body: any,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.service.createTicketByStaff(body, staff.id, req.ip);
  }

  @Post('admin/support/enterprise-tickets/:id/reply')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('support.tickets.update')
  replyTicket(
    @Param('id') id: string,
    @Body() body: any,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.service.addTicketReplyOrNote(id, body, staff.id, req.ip);
  }

  @Patch('admin/support/enterprise-tickets/:id/assign')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('support.tickets.assign')
  assignTicket(
    @Param('id') id: string,
    @Body() body: any,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.service.assignOrEscalateTicket(id, body, staff.id, req.ip);
  }

  @Put('admin/support/sla/:priority')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('support.sla.manage')
  upsertSla(
    @Param('priority') priority: string,
    @Body() body: any,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.service.upsertSlaPolicy(priority, body, staff.id, req.ip);
  }

  // Admin Call Center
  @Get('admin/call-center/overview')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('call_center.read')
  getCallCenterOverview() {
    return this.service.getCallCenterOverview();
  }

  @Post('admin/call-center/logs')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('call_center.manage')
  createCallLog(
    @Body() body: any,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.service.createCallLog(body, staff.id, req.ip);
  }

  @Patch('admin/call-center/logs/:id/callback-done')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('call_center.manage')
  markCallbackDone(
    @Param('id') id: string,
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.markCallbackDone(id, staff.id);
  }

  // Admin Support Live Chat
  @Get('admin/live-chat/sessions')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('live_chat.read')
  listSupportChats(@Query('status') status?: string) {
    return this.service.listAdminSupportChats(status);
  }

  @Post('admin/live-chat/sessions/:id/messages')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('live_chat.manage')
  sendStaffChatMessage(
    @Param('id') id: string,
    @Body() body: any,
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.sendStaffSupportMessage(id, staff.id, body);
  }

  @Post('admin/live-chat/sessions/:id/close')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('live_chat.manage')
  closeChat(
    @Param('id') id: string,
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.closeSupportChat(id, staff.id);
  }

  @Post('admin/live-chat/sessions/:id/convert-to-ticket')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('live_chat.manage')
  convertChatToTicket(
    @Param('id') id: string,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.service.convertSupportChatToTicket(id, staff.id, req.ip);
  }

  // Admin Knowledge Base
  @Get('admin/knowledge-base')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('knowledge_base.read')
  listAdminKb() {
    return this.service.listAdminKbArticles();
  }

  @Post('admin/knowledge-base')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('knowledge_base.manage')
  upsertKb(
    @Body() body: any,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.service.upsertKbArticle(body, staff.id, req.ip);
  }

  // Admin Notification Templates (Enterprise legacy alias to avoid colliding with AdminNotificationsController)
  @Get('admin/enterprise-notifications/templates')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('notifications.read')
  listTemplates() {
    return this.service.listNotificationTemplates();
  }

  @Post('admin/enterprise-notifications/templates')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('notifications.create')
  upsertTemplate(
    @Body() body: any,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.service.upsertNotificationTemplate(body, staff.id, req.ip);
  }
}
