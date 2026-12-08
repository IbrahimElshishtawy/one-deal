import { IsNotEmpty, IsIn } from 'class-validator';
import { ApiProperty } from '@nestjs/swagger';

export class UpdateAvailabilityDto {
  @ApiProperty({
    example: 'sold',
    enum: ['available', 'reserved', 'sold', 'rented', 'out_of_stock', 'discontinued'],
    description: 'Operational listing availability status',
  })
  @IsNotEmpty()
  @IsIn(['available', 'reserved', 'sold', 'rented', 'out_of_stock', 'discontinued'], {
    message:
      'Availability status must be one of: available, reserved, sold, rented, out_of_stock, discontinued',
  })
  availabilityStatus!: string;
}
