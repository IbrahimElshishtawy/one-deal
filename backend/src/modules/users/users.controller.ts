import {
  Controller,
  Get,
  Patch,
  Put,
  Post,
  Delete,
  Body,
  UseGuards,
  HttpCode,
  HttpStatus,
} from '@nestjs/common';
import {
  ApiTags,
  ApiOperation,
  ApiResponse,
  ApiBearerAuth,
} from '@nestjs/swagger';
import { UsersService } from './users.service';
import { UpdateProfileDto } from './dto/update-profile.dto';
import {
  DeleteAccountDto,
  UpdateBuildingMaterialsWorkspaceDto,
  UpdateUserNotificationPreferencesDto,
  UpdateUserSettingsDto,
} from './dto/user-settings.dto';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  CurrentUser,
  AuthenticatedUser,
} from '../auth/decorators/current-user.decorator';

@ApiTags('Users')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller('users')
export class UsersController {
  constructor(private readonly usersService: UsersService) {}

  @Get('me')
  @ApiOperation({ summary: 'Get current authenticated user profile' })
  @ApiResponse({ status: 200, description: 'Profile returned' })
  @ApiResponse({ status: 401, description: 'Unauthorized' })
  async getMyProfile(@CurrentUser() user: AuthenticatedUser) {
    return this.usersService.getProfile(user.id);
  }

  @Put('me')
  @ApiOperation({ summary: 'Update profile information' })
  @ApiResponse({ status: 200, description: 'Profile updated' })
  async updateMyProfile(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpdateProfileDto,
  ) {
    return this.usersService.updateProfile(user.id, dto);
  }

  @Patch('me')
  @ApiOperation({ summary: 'Partially update profile information' })
  @ApiResponse({ status: 200, description: 'Profile updated' })
  async patchMyProfile(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpdateProfileDto,
  ) {
    return this.usersService.updateProfile(user.id, dto);
  }

  @Get('me/settings')
  @ApiOperation({
    summary: 'Get authenticated user app settings (language, theme, notifications)',
  })
  @ApiResponse({ status: 200, description: 'User settings returned' })
  async getMySettings(@CurrentUser() user: AuthenticatedUser) {
    return this.usersService.getUserSettings(user.id);
  }

  @Patch('me/settings')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Update authenticated user language and/or theme preferences',
  })
  @ApiResponse({ status: 200, description: 'User settings updated' })
  async updateMySettings(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpdateUserSettingsDto,
  ) {
    return this.usersService.updateUserSettings(user.id, dto);
  }

  @Get('me/building-materials-workspace')
  @ApiOperation({
    summary:
      'Get authenticated buyer Building Materials workspace (locations, BOQ, budgets, saved suppliers, section settings)',
  })
  @ApiResponse({ status: 200, description: 'Workspace returned' })
  async getMyBmWorkspace(@CurrentUser() user: AuthenticatedUser) {
    return this.usersService.getBuildingMaterialsWorkspace(user.id);
  }

  @Patch('me/building-materials-workspace')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary:
      'Update authenticated buyer Building Materials workspace (strictly owner-scoped)',
  })
  @ApiResponse({ status: 200, description: 'Workspace updated' })
  async updateMyBmWorkspace(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpdateBuildingMaterialsWorkspaceDto,
  ) {
    return this.usersService.updateBuildingMaterialsWorkspace(user.id, dto);
  }

  @Get('me/notifications/preferences')
  @ApiOperation({ summary: 'Get authenticated user notification preferences' })
  @ApiResponse({ status: 200, description: 'Notification preferences returned' })
  async getMyNotificationPreferences(@CurrentUser() user: AuthenticatedUser) {
    return this.usersService.getNotificationPreferences(user.id);
  }

  @Patch('me/notifications/preferences')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Update authenticated user notification preferences',
  })
  @ApiResponse({ status: 200, description: 'Notification preferences updated' })
  async updateMyNotificationPreferences(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpdateUserNotificationPreferencesDto,
  ) {
    return this.usersService.updateNotificationPreferences(user.id, dto);
  }

  @Get('me/deletion-eligibility')
  @ApiOperation({
    summary:
      'Check account deletion eligibility, active listings, bookings, and verification requirements',
  })
  @ApiResponse({ status: 200, description: 'Eligibility report returned' })
  async getDeletionEligibility(@CurrentUser() user: AuthenticatedUser) {
    return this.usersService.getDeletionEligibility(user.id);
  }

  @Post('me/delete-account')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary:
      'Securely delete account with re-authentication, obligation checks, session revocation, and PII anonymization',
  })
  @ApiResponse({ status: 200, description: 'Account deleted and sessions revoked' })
  @ApiResponse({ status: 400, description: 'Missing confirmation' })
  @ApiResponse({ status: 401, description: 'Invalid password' })
  @ApiResponse({
    status: 409,
    description: 'Blocking marketplace obligations exist',
  })
  async deleteAccountSecurely(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: DeleteAccountDto,
  ) {
    return this.usersService.deleteAccountSecurely(user.id, dto);
  }

  @Delete('me')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Request account deletion (Soft delete & anonymize)',
  })
  @ApiResponse({ status: 200, description: 'Account deleted' })
  async deleteMyAccount(@CurrentUser() user: AuthenticatedUser) {
    return this.usersService.softDeleteAccount(user.id);
  }
}
