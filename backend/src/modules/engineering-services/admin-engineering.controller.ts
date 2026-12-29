import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { PrismaService } from '../../core/database/prisma.service';
import { Permissions } from '../admin-auth/decorators/permissions.decorator';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import { ENGINEERING_SECTION_SLUG } from './engineering-locations.service';

@ApiTags('Admin — Engineering Services Ops')
@ApiBearerAuth('AdminBearerAuth')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
@Controller('admin/engineering-services')
export class AdminEngineeringController {
  constructor(private readonly prisma: PrismaService) {}

  @Get('overview')
  @Permissions('engineering.projects.read')
  @ApiOperation({ summary: 'Get Engineering Services admin KPIs overview' })
  async getOverview() {
    const [projectsCount, appointmentsCount, locationsCount] =
      await Promise.all([
        this.prisma.engineeringProject.count({
          where: { sectionSlug: ENGINEERING_SECTION_SLUG, deletedAt: null },
        }),
        this.prisma.engineeringAppointment.count({
          where: { sectionSlug: ENGINEERING_SECTION_SLUG },
        }),
        this.prisma.engineeringSavedLocation.count({
          where: { sectionSlug: ENGINEERING_SECTION_SLUG },
        }),
      ]);

    return {
      sectionSlug: ENGINEERING_SECTION_SLUG,
      projectsCount,
      appointmentsCount,
      locationsCount,
    };
  }

  @Get('projects')
  @Permissions('engineering.projects.read')
  @ApiOperation({ summary: 'List engineering projects for admin review' })
  async listProjects(@Query('limit') limitRaw?: string) {
    const limit = Math.min(Math.max(Number(limitRaw) || 20, 1), 50);
    const items = await this.prisma.engineeringProject.findMany({
      where: { sectionSlug: ENGINEERING_SECTION_SLUG, deletedAt: null },
      orderBy: { updatedAt: 'desc' },
      take: limit,
      select: {
        id: true,
        name: true,
        projectTypeKey: true,
        status: true,
        estimatedBudget: true,
        currency: true,
        createdAt: true,
        updatedAt: true,
      },
    });
    return {
      items: items.map((p) => ({
        ...p,
        estimatedBudget: p.estimatedBudget ? Number(p.estimatedBudget) : null,
      })),
    };
  }

  @Get('appointments')
  @Permissions('engineering.appointments.read')
  @ApiOperation({ summary: 'List engineering appointments for admin review' })
  async listAppointments(@Query('limit') limitRaw?: string) {
    const limit = Math.min(Math.max(Number(limitRaw) || 20, 1), 50);
    const items = await this.prisma.engineeringAppointment.findMany({
      where: { sectionSlug: ENGINEERING_SECTION_SLUG },
      orderBy: { scheduledAt: 'desc' },
      take: limit,
      select: {
        id: true,
        appointmentType: true,
        status: true,
        address: true,
        scheduledAt: true,
        createdAt: true,
      },
    });
    return { items };
  }
}
