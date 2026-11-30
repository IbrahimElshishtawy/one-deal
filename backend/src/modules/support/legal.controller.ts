import { Controller, Get } from '@nestjs/common';
import { ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { SupportService } from './support.service';

@ApiTags('Legal Documents')
@Controller('legal')
export class LegalController {
  constructor(private readonly supportService: SupportService) {}

  @Get('terms')
  @ApiOperation({
    summary: 'Get latest published Terms & Conditions from CMS',
  })
  @ApiResponse({ status: 200, description: 'Terms document metadata and body' })
  async getTerms() {
    return this.supportService.getLegalDocument('terms');
  }

  @Get('privacy')
  @ApiOperation({
    summary: 'Get latest published Privacy Policy from CMS',
  })
  @ApiResponse({ status: 200, description: 'Privacy document metadata and body' })
  async getPrivacy() {
    return this.supportService.getLegalDocument('privacy');
  }
}
