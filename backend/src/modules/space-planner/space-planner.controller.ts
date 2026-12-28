import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Put,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { SpacePlannerService } from './space-planner.service';
import {
  AddProjectShoppingItemDto,
  CreateMultiStoreQuotesDto,
  CreateSpaceProjectDto,
  CustomizeReadyDesignDto,
  SaveRoomLayoutDto,
  UpdateProjectShoppingItemDto,
  UpdateSpaceProjectDto,
} from './dto/space-planner.dto';

@ApiTags('Space Planner — Projects, 2D Room Planner, Shopping Lists & Quotes')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller('space-planner')
export class SpacePlannerController {
  constructor(private readonly service: SpacePlannerService) {}

  @Get('projects')
  @ApiOperation({ summary: 'List authenticated buyer space projects' })
  listProjects(
    @CurrentUser() user: AuthenticatedUser,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
    @Query('status') status?: string,
  ) {
    return this.service.listProjects(
      user.id,
      page ? Number(page) : 1,
      limit ? Number(limit) : 20,
      status,
    );
  }

  @Post('projects')
  @ApiOperation({ summary: 'Create a new space project with initial room and 2D layout' })
  createProject(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateSpaceProjectDto,
  ) {
    return this.service.createProject(user.id, dto);
  }

  @Post('designs/customize')
  @ApiOperation({ summary: 'Copy-on-customize a published ready-made design into a project' })
  customizeDesign(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CustomizeReadyDesignDto,
  ) {
    return this.service.customizeReadyDesign(user.id, dto);
  }

  @Get('projects/:id')
  @ApiOperation({ summary: 'Get space project details including rooms and 2D layout' })
  getProject(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.getProjectById(user.id, id);
  }

  @Patch('projects/:id')
  @ApiOperation({ summary: 'Update owned space project' })
  updateProject(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateSpaceProjectDto,
  ) {
    return this.service.updateProject(user.id, id, dto);
  }

  @Post('projects/:id/archive')
  @ApiOperation({ summary: 'Archive owned space project' })
  archiveProject(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.archiveProject(user.id, id);
  }

  @Delete('projects/:id')
  @ApiOperation({ summary: 'Soft-delete owned space project' })
  deleteProject(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.deleteProject(user.id, id);
  }

  @Put('rooms/:roomId/layout')
  @ApiOperation({ summary: 'Save 2D room layout with optimistic version concurrency' })
  saveRoomLayout(
    @CurrentUser() user: AuthenticatedUser,
    @Param('roomId', ParseUUIDPipe) roomId: string,
    @Body() dto: SaveRoomLayoutDto,
  ) {
    return this.service.saveRoomLayout(user.id, roomId, dto);
  }

  @Get('projects/:id/shopping-list')
  @ApiOperation({ summary: 'Get project shopping list grouped by store with live prices & budget' })
  getShoppingList(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.getShoppingListGroupedByStore(user.id, id);
  }

  @Post('projects/:id/shopping-list/items')
  @ApiOperation({ summary: 'Add a real product to project shopping list' })
  addShoppingItem(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AddProjectShoppingItemDto,
  ) {
    return this.service.addShoppingItem(user.id, id, dto);
  }

  @Patch('projects/:id/shopping-list/items/:itemId')
  @ApiOperation({ summary: 'Update project shopping list item' })
  updateShoppingItem(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Param('itemId', ParseUUIDPipe) itemId: string,
    @Body() dto: UpdateProjectShoppingItemDto,
  ) {
    return this.service.updateShoppingItem(user.id, id, itemId, dto);
  }

  @Post('projects/:id/shopping-list/add-to-cart')
  @ApiOperation({ summary: 'Add available project items to buyer shopping cart' })
  addToCart(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() body: { itemIds?: string[] },
  ) {
    return this.service.addProjectItemsToCart(user.id, id, body?.itemIds);
  }

  @Post('projects/:id/quotations')
  @ApiOperation({ summary: 'Create independent BuyerRequests per store for selected project items' })
  createMultiStoreQuotes(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: CreateMultiStoreQuotesDto,
  ) {
    return this.service.createMultiStoreQuotes(user.id, id, dto);
  }

  @Get('projects/:id/activity')
  @ApiOperation({ summary: 'Get project activity timeline' })
  getActivity(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.getProjectActivity(user.id, id);
  }
}
