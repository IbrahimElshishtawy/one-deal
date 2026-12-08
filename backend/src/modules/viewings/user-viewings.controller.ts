import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { ViewingsService } from './viewings.service';

@ApiTags('Live Property Viewings — My Bookings')
@ApiBearerAuth('BearerAuth')
@Controller('users/me/viewings')
export class UserViewingsController {
  constructor(private readonly viewingsService: ViewingsService) {}

  @Get()
  @UseGuards(JwtAuthGuard)
  @ApiOperation({ summary: 'List property viewings booked by the authenticated user' })
  @ApiResponse({ status: 200, description: 'User viewing bookings returned' })
  async getMyViewings(
    @CurrentUser() user: AuthenticatedUser,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    const parsedPage = Math.max(1, parseInt(page || '1', 10) || 1);
    const parsedLimit = Math.min(50, Math.max(1, parseInt(limit || '20', 10) || 20));
    return this.viewingsService.getMyBookedViewings(user.id, parsedPage, parsedLimit);
  }
}
