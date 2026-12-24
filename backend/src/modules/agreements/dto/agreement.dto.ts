import { IsInt, IsNotEmpty, IsOptional, IsString, Min, MinLength } from 'class-validator';

export class CreateAgreementDto {
  @IsOptional()
  @IsString()
  paymentTerms?: string;

  @IsOptional()
  @IsString()
  deliveryTerms?: string;

  @IsOptional()
  @IsString()
  cancellationTerms?: string;

  @IsOptional()
  @IsString()
  additionalTerms?: string;
}

export class ReviseAgreementDto {
  @IsInt()
  @Min(1)
  expectedVersion!: number;

  @IsString()
  @IsNotEmpty()
  @MinLength(5)
  revisionReason!: string;

  @IsOptional()
  @IsString()
  paymentTerms?: string;

  @IsOptional()
  @IsString()
  deliveryTerms?: string;

  @IsOptional()
  @IsString()
  cancellationTerms?: string;

  @IsOptional()
  @IsString()
  additionalTerms?: string;
}

export class AcceptAgreementDto {
  @IsInt()
  @Min(1)
  versionNumber!: number;
}
