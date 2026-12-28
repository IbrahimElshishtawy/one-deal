import { Controller, Get, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { AutomotiveWorkspaceService } from './automotive-workspace.service';

@ApiTags('Automotive — Dynamic Workspace & Drawers')
@Controller('automotive/workspace')
@UseGuards(JwtAuthGuard)
@ApiBearerAuth()
export class AutomotiveWorkspaceController {
  constructor(private readonly workspaceService: AutomotiveWorkspaceService) {}

  @Get('drawer')
  @ApiOperation({
    summary:
      'Get dynamic Cars & Maintenance Buyer/Seller Drawer & active business activities',
  })
  getDrawerConfig(@CurrentUser() user: AuthenticatedUser) {
    return this.workspaceService.getWorkspaceDrawerConfig(user.id);
  }

  @Get('activities')
  @ApiOperation({ summary: 'Get authenticated user active Cars & Maintenance business activities' })
  getMyActivities(@CurrentUser() user: AuthenticatedUser) {
    return this.workspaceService.getUserAutomotiveActivities(user.id);
  }
}
