import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import {
  AddPlanItemDto,
  CreateHomeSetupPlanDto,
  HomeSetupPlannerService,
} from './home-setup-planner.service';

@ApiTags('Home & Living — Customer Packages & Setup Planner')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller('marketplace/electronics-decor/plans')
export class HomeSetupPlannerController {
  constructor(private readonly plannerService: HomeSetupPlannerService) {}

  @Post()
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({
    summary: 'Create a Customer-Built Package or Home Setup Plan',
  })
  createPlan(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateHomeSetupPlanDto,
  ) {
    return this.plannerService.createPlan(user.id, dto);
  }

  @Get()
  @ApiOperation({
    summary: 'List authenticated buyer Home Setup Plans / Customer Packages',
  })
  listMyPlans(
    @CurrentUser() user: AuthenticatedUser,
    @Query('planType') planType?: string,
  ) {
    return this.plannerService.listMyPlans(user.id, planType);
  }

  @Get(':id')
  @ApiOperation({
    summary:
      'Get plan details with backend-computed pricing and items grouped by independent businessId',
  })
  getPlanDetails(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.plannerService.getPlanDetails(user.id, id);
  }

  @Post(':id/items')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({
    summary: 'Add a Product, Seller Package, or Open Requirement to a plan',
  })
  addItem(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AddPlanItemDto,
  ) {
    return this.plannerService.addItem(user.id, id, dto);
  }

  @Delete(':id/items/:itemId')
  @ApiOperation({ summary: 'Remove an item from a plan' })
  removeItem(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Param('itemId', ParseUUIDPipe) itemId: string,
  ) {
    return this.plannerService.removeItem(user.id, id, itemId);
  }

  @Post(':id/request-quotes')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({
    summary:
      'Generate independent Quotation Requests (RFQs) grouped per Business for a Multi-Store Shopping Plan',
  })
  requestMultiStoreQuotes(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() body: { deliveryLocation: string },
  ) {
    return this.plannerService.requestMultiStoreQuotes(
      user.id,
      id,
      body.deliveryLocation,
    );
  }

  @Post(':id/duplicate')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Duplicate a Home Setup Plan' })
  duplicatePlan(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.plannerService.duplicatePlan(user.id, id);
  }

  @Patch(':id/archive')
  @ApiOperation({ summary: 'Archive a Home Setup Plan' })
  archivePlan(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.plannerService.archivePlan(user.id, id);
  }

  @Post(':id/share')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Generate a shareable read-only token for a plan' })
  generateShareToken(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.plannerService.generateShareToken(user.id, id);
  }
}
