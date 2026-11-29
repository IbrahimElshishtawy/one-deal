import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Patch,
  Post,
  Put,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiResponse,
  ApiTags,
} from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { SellerAuthorizationGuard } from '../accounts/guards/seller-authorization.guard';
import { RequireSellerCapability } from '../accounts/decorators/require-seller-capability.decorator';
import { SellerCapability } from '../../core/enums/domain.enums';
import { SellerSettingsService } from './seller-settings.service';
import {
  RequestAccountClosureDto,
  UpdateBusinessProfileDto,
  UpdateCategorySettingsDto,
  UpdateCommunicationSettingsDto,
  UpdateNotificationPreferencesDto,
} from './dto/seller-settings.dto';

@ApiTags('Seller Settings')
@ApiBearerAuth('BearerAuth')
@Controller('seller-settings')
export class SellerSettingsController {
  constructor(private readonly sellerSettingsService: SellerSettingsService) {}

  @Get('business-profile')
  @UseGuards(JwtAuthGuard, SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  @ApiOperation({ summary: 'Get authenticated seller business profile' })
  @ApiResponse({ status: 200, description: 'Business profile returned' })
  @ApiResponse({ status: 403, description: 'Approved seller required' })
  async getBusinessProfile(@CurrentUser() user: AuthenticatedUser) {
    return this.sellerSettingsService.getBusinessProfile(user.id);
  }

  @Put('business-profile')
  @UseGuards(JwtAuthGuard, SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Update authenticated seller business profile' })
  @ApiResponse({ status: 200, description: 'Business profile updated' })
  async updateBusinessProfile(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpdateBusinessProfileDto,
  ) {
    return this.sellerSettingsService.updateBusinessProfile(user.id, dto);
  }

  @Patch('business-profile/category-settings')
  @UseGuards(JwtAuthGuard, SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Update category-specific settings for an approved category',
  })
  @ApiResponse({ status: 200, description: 'Category settings updated' })
  @ApiResponse({ status: 403, description: 'Category not approved for seller' })
  async updateCategorySettings(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpdateCategorySettingsDto,
  ) {
    return this.sellerSettingsService.updateCategorySettings(user.id, dto);
  }

  @Get('notifications')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({ summary: 'Get user notification preferences' })
  async getNotificationPreferences(@CurrentUser() user: AuthenticatedUser) {
    return this.sellerSettingsService.getNotificationPreferences(user.id);
  }

  @Patch('notifications')
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Update user notification preferences' })
  async updateNotificationPreferences(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpdateNotificationPreferencesDto,
  ) {
    return this.sellerSettingsService.updateNotificationPreferences(
      user.id,
      dto,
    );
  }

  @Get('communication')
  @UseGuards(JwtAuthGuard, SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  @ApiOperation({ summary: 'Get seller communication & privacy settings' })
  async getCommunicationSettings(@CurrentUser() user: AuthenticatedUser) {
    return this.sellerSettingsService.getCommunicationSettings(user.id);
  }

  @Patch('communication')
  @UseGuards(JwtAuthGuard, SellerAuthorizationGuard)
  @RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Update seller communication & privacy settings' })
  async updateCommunicationSettings(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpdateCommunicationSettingsDto,
  ) {
    return this.sellerSettingsService.updateCommunicationSettings(
      user.id,
      dto,
    );
  }

  @Get('account-closure')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({ summary: 'Get current pending account closure request' })
  async getAccountClosureStatus(@CurrentUser() user: AuthenticatedUser) {
    return this.sellerSettingsService.getAccountClosureStatus(user.id);
  }

  @Post('account-closure')
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({
    summary: 'Submit an account closure request with 14-day cooling-off period',
  })
  async requestAccountClosure(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: RequestAccountClosureDto,
  ) {
    return this.sellerSettingsService.requestAccountClosure(user.id, dto);
  }

  @Delete('account-closure')
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Cancel a pending account closure request' })
  async cancelAccountClosure(@CurrentUser() user: AuthenticatedUser) {
    return this.sellerSettingsService.cancelAccountClosure(user.id);
  }
}
