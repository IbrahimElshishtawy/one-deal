import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiParam,
  ApiTags,
} from '@nestjs/swagger';
import { AdminJwtAuthGuard } from '../../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../../admin-auth/guards/permissions.guard';
import {
  AnyPermissions,
  CurrentStaff,
  Permissions,
} from '../../admin-auth/decorators/permissions.decorator';
import { AuthenticatedStaff } from '../../admin-auth/types/authenticated-staff.type';
import { SellerCategoryPermissionStatus } from '../../../core/enums/domain.enums';
import { SellerCategoryPermissionsService } from '../services/seller-category-permissions.service';
import {
  AdminCategoryPermissionDecisionDto,
  AdminListCategoryPermissionsQueryDto,
  AdminRejectOrSuspendCategoryPermissionDto,
} from '../dto/seller-category-permission.dto';

@ApiTags('Admin / Seller Category Permissions')
@ApiBearerAuth('BearerAuth')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
@Controller('admin/seller-category-permissions')
export class AdminSellerCategoryPermissionsController {
  constructor(
    private readonly categoryPermissionsService: SellerCategoryPermissionsService,
  ) {}

  @Get()
  @Permissions('verification.read')
  @ApiOperation({
    summary:
      'List seller category-level permissions with status, category, and account filtering',
  })
  listPermissions(@Query() query: AdminListCategoryPermissionsQueryDto) {
    return this.categoryPermissionsService.listForAdmin(query);
  }

  @Get('sellers')
  @Permissions('verification.read')
  @ApiOperation({
    summary:
      'Search sellers by phone or name and return their 6-department permission matrix',
  })
  searchSellers(
    @Query('phone') phone?: string,
    @Query('search') search?: string,
  ) {
    return this.categoryPermissionsService.searchSellersForAdmin({
      phone,
      search,
    });
  }

  @Get(':accountId/departments-overview')
  @Permissions('verification.read')
  @ApiOperation({
    summary:
      'Get isolated per-department business metrics for a seller account',
  })
  @ApiParam({ name: 'accountId', format: 'uuid' })
  getSellerDepartmentsOverview(
    @Param('accountId', ParseUUIDPipe) accountId: string,
  ) {
    return this.categoryPermissionsService.getSellerDepartmentsOverviewForAdmin(
      accountId,
    );
  }

  @Post(':accountId/suspend-account')
  @AnyPermissions('verification.suspend', 'verification.reject')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Suspend or reactivate a seller account globally with audit log',
  })
  @ApiParam({ name: 'accountId', format: 'uuid' })
  suspendSellerAccount(
    @Param('accountId', ParseUUIDPipe) accountId: string,
    @Body() dto: { suspend: boolean; reason: string },
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.categoryPermissionsService.setSellerAccountSuspensionByAdmin({
      accountId,
      suspend: Boolean(dto.suspend),
      reason: dto.reason,
      staff,
    });
  }

  @Get(':accountId/history')
  @Permissions('verification.read')
  @ApiOperation({
    summary:
      'Get auditable history of all seller category permission decisions for an account',
  })
  @ApiParam({ name: 'accountId', format: 'uuid' })
  getAccountHistory(@Param('accountId', ParseUUIDPipe) accountId: string) {
    return this.categoryPermissionsService.getAccountHistoryForAdmin(accountId);
  }

  @Post(':accountId/:categorySlug/approve')
  @Permissions('verification.approve')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Approve an independent category permission for a seller account',
  })
  @ApiParam({ name: 'accountId', format: 'uuid' })
  approveCategory(
    @Param('accountId', ParseUUIDPipe) accountId: string,
    @Param('categorySlug') categorySlug: string,
    @Body() dto: AdminCategoryPermissionDecisionDto,
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.categoryPermissionsService.setCategoryPermissionByAdmin({
      accountId,
      categorySlug,
      targetStatus: SellerCategoryPermissionStatus.APPROVED,
      staff,
      notes: dto.notes,
    });
  }

  @Post(':accountId/:categorySlug/reject')
  @Permissions('verification.reject')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary:
      'Reject an independent category permission for a seller account with mandatory reason',
  })
  @ApiParam({ name: 'accountId', format: 'uuid' })
  rejectCategory(
    @Param('accountId', ParseUUIDPipe) accountId: string,
    @Param('categorySlug') categorySlug: string,
    @Body() dto: AdminRejectOrSuspendCategoryPermissionDto,
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.categoryPermissionsService.setCategoryPermissionByAdmin({
      accountId,
      categorySlug,
      targetStatus: SellerCategoryPermissionStatus.REJECTED,
      staff,
      reason: dto.reason,
      notes: dto.notes,
    });
  }

  @Post(':accountId/:categorySlug/suspend')
  @AnyPermissions('verification.suspend', 'verification.reject')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary:
      'Suspend an independent category permission for a seller account with mandatory reason',
  })
  @ApiParam({ name: 'accountId', format: 'uuid' })
  suspendCategory(
    @Param('accountId', ParseUUIDPipe) accountId: string,
    @Param('categorySlug') categorySlug: string,
    @Body() dto: AdminRejectOrSuspendCategoryPermissionDto,
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.categoryPermissionsService.setCategoryPermissionByAdmin({
      accountId,
      categorySlug,
      targetStatus: SellerCategoryPermissionStatus.SUSPENDED,
      staff,
      reason: dto.reason,
      notes: dto.notes,
    });
  }
}
