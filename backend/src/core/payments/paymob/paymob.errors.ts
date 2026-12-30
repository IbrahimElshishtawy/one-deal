export class PaymobGatewayError extends Error {
  constructor(
    public readonly code: string,
    message: string,
    public readonly statusCode: number = 502,
  ) {
    super(message);
    this.name = new.target.name;
  }
}

export class PaymobConfigError extends PaymobGatewayError {
  constructor(message: string) {
    super('PAYMOB_CONFIG_ERROR', message, 500);
  }
}

export class PaymobAuthError extends PaymobGatewayError {
  constructor(message = 'Paymob authentication failed') {
    super('PAYMOB_AUTH_ERROR', message, 401);
  }
}

export class PaymobIntegrationNotFoundError extends PaymobGatewayError {
  constructor(message = 'Paymob integration ID does not exist or is unrelated to account') {
    super('PAYMOB_INTEGRATION_NOT_FOUND', message, 400);
  }
}

export class PaymobTimeoutError extends PaymobGatewayError {
  constructor(timeoutMs: number) {
    super('PAYMOB_TIMEOUT', `Paymob request timed out after ${timeoutMs}ms`, 504);
  }
}

export class PaymobNetworkError extends PaymobGatewayError {
  constructor(message = 'Unable to reach Paymob gateway') {
    super('PAYMOB_NETWORK_ERROR', message, 502);
  }
}

export class PaymobSignatureError extends PaymobGatewayError {
  constructor(message = 'Invalid or missing Paymob webhook HMAC signature') {
    super('PAYMOB_SIGNATURE_ERROR', message, 401);
  }
}

export class PaymobValidationError extends PaymobGatewayError {
  constructor(message: string) {
    super('PAYMOB_VALIDATION_ERROR', message, 400);
  }
}
