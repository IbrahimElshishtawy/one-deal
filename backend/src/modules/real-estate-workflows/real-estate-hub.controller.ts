import {
  Controller,
  Get,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { RealEstateHubService } from './real-estate-hub.service';

@ApiTags('Real Estate Hub')
@Controller('real-estate')
export class RealEstateHubController {
  constructor(private readonly service: RealEstateHubService) {}

  @Get('developers')
  listDevelopers(
    @Query('search') search?: string,
    @Query('type') type?: string,
    @Query('verified') verified?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.listDevelopers({
      search,
      type,
      verified: verified === 'true',
      page: page ? Number(page) : 1,
      limit: limit ? Number(limit) : 20,
    });
  }

  @Get('history/viewed')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  listViewedHistory(
    @Req() req: { user: { id: string } },
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.listViewedHistory(
      req.user.id,
      page ? Number(page) : 1,
      limit ? Number(limit) : 20,
    );
  }

  @Get('documents/me')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  listMyDocuments(
    @Req() req: { user: { id: string } },
    @Query('category') category?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.listMyDocuments(
      req.user.id,
      category,
      page ? Number(page) : 1,
      limit ? Number(limit) : 20,
    );
  }

  @Get('transactions/me')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  listMyTransactions(
    @Req() req: { user: { id: string } },
    @Query('status') status?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.listMyTransactions(
      req.user.id,
      status,
      page ? Number(page) : 1,
      limit ? Number(limit) : 20,
    );
  }
}
