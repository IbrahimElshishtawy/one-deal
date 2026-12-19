import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  CounterOfferDto,
  CreateProjectInquiryDto,
  CreateRentalRequestDto,
  ListWorkflowsQueryDto,
  SubmitOfferDto,
  TransitionWorkflowDto,
} from './dto/real-estate-workflow.dto';
import { RealEstateWorkflowService } from './real-estate-workflow.service';

@Controller('real-estate/workflows')
@UseGuards(JwtAuthGuard)
export class RealEstateWorkflowController {
  constructor(private readonly service: RealEstateWorkflowService) {}

  @Post('offers')
  submitOffer(@Req() req: { user: { id: string } }, @Body() dto: SubmitOfferDto) {
    return this.service.submitOffer(req.user.id, dto);
  }

  @Post(':id/counter-offer')
  counterOffer(
    @Req() req: { user: { id: string } },
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: CounterOfferDto,
  ) {
    return this.service.counterOffer(req.user.id, id, dto);
  }

  @Post('rentals')
  createRentalRequest(
    @Req() req: { user: { id: string } },
    @Body() dto: CreateRentalRequestDto,
  ) {
    return this.service.createRentalRequest(req.user.id, dto);
  }

  @Post('project-inquiries')
  createProjectInquiry(
    @Req() req: { user: { id: string } },
    @Body() dto: CreateProjectInquiryDto,
  ) {
    return this.service.createProjectInquiry(req.user.id, dto);
  }

  @Post(':id/transition')
  transition(
    @Req() req: { user: { id: string } },
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: TransitionWorkflowDto,
  ) {
    return this.service.transitionWorkflow(req.user.id, id, dto, false);
  }

  @Get('my')
  listMyWorkflows(
    @Req() req: { user: { id: string } },
    @Query() query: ListWorkflowsQueryDto,
  ) {
    return this.service.listMyWorkflows(req.user.id, query);
  }

  @Get(':id')
  getById(
    @Req() req: { user: { id: string } },
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.getByIdForUser(req.user.id, id, false);
  }
}
