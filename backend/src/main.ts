import { NestFactory } from '@nestjs/core';
import {
  FastifyAdapter,
  NestFastifyApplication,
} from '@nestjs/platform-fastify';
import { ValidationPipe, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { SwaggerModule, DocumentBuilder } from '@nestjs/swagger';
import helmet from '@fastify/helmet';
import cors from '@fastify/cors';
import fastifyCookie from '@fastify/cookie';
import fastifyCompress from '@fastify/compress';
import fastifyStatic from '@fastify/static';
import * as fs from 'fs';
import * as path from 'path';

import { AppModule } from './app.module';
import { parseTrustProxy } from './core/config/env.config';
import {
  buildCorsOptions,
  buildHelmetOptions,
  shouldEnableSwagger,
} from './core/security/http-security.config';
import { HttpExceptionFilter } from './core/filters/http-exception.filter';
import { TransformInterceptor } from './core/interceptors/transform.interceptor';
import { LoggingInterceptor } from './core/interceptors/logging.interceptor';
import { MetricsInterceptor } from './core/metrics/metrics.interceptor';

async function bootstrap() {
  const logger = new Logger('Bootstrap');

  // Process-level resilience: log unexpected rejections/exceptions without crashing the API server
  if (process.listenerCount('unhandledRejection') === 0) {
    process.on('unhandledRejection', (reason: unknown) => {
      const msg = reason instanceof Error ? reason.message : String(reason);
      const stack = reason instanceof Error ? reason.stack : undefined;
      logger.error(
        `[Process] Unhandled Promise Rejection prevented crash: ${msg}`,
        stack,
      );
    });
  }
  if (process.listenerCount('uncaughtException') === 0) {
    process.on('uncaughtException', (err: Error) => {
      logger.error(
        `[Process] Uncaught Exception prevented crash: ${err?.message || err}`,
        err?.stack,
      );
    });
  }

  const trustProxy = parseTrustProxy(process.env.TRUST_PROXY);

  const fastifyAdapter = new FastifyAdapter({
    logger: false, // Structured logging handled by LoggingInterceptor
    maxParamLength: 200,
    bodyLimit: 6 * 1024 * 1024, // 6 MB cap (supports up to 5 MB CMS image uploads safely)
    requestTimeout: 30_000, // 30s request timeout
    trustProxy,
  });

  // Allow raw binary image uploads for Admin CMS media endpoints (magic-bytes + sharp decoded server-side)
  const fastifyInstance = fastifyAdapter.getInstance();
  for (const mime of ['image/jpeg', 'image/png', 'image/webp', 'image/avif']) {
    fastifyInstance.addContentTypeParser(
      mime,
      { parseAs: 'buffer', bodyLimit: 6 * 1024 * 1024 },
      (_req, body, done) => {
        done(null, body);
      },
    );
  }

  const app = await NestFactory.create<NestFastifyApplication>(
    AppModule,
    fastifyAdapter,
    { rawBody: true },
  );

  const configService = app.get(ConfigService);
  const port = configService.get<number>('PORT', 3000);
  const nodeEnv = configService.get<string>('NODE_ENV', 'development');
  const corsOrigin = configService.get<string>('CORS_ORIGIN', '');
  const enableSwagger = configService.get<boolean>('ENABLE_SWAGGER', false);
  const swaggerEnabled = shouldEnableSwagger(nodeEnv, enableSwagger);

  // Security & Compression Middleware
  await app.register(fastifyCookie);
  await app.register(fastifyCompress, {
    encodings: ['br', 'gzip', 'deflate'],
    threshold: 1024,
  });
  await app.register(helmet, buildHelmetOptions(swaggerEnabled));
  await app.register(cors, buildCorsOptions(corsOrigin, nodeEnv));

  // Local static media serving for CMS uploads when Cloudflare R2 is not configured
  const uploadsRoot = path.resolve(process.cwd(), 'public', 'uploads');
  fs.mkdirSync(uploadsRoot, { recursive: true });
  await app.register(fastifyStatic, {
    root: uploadsRoot,
    prefix: '/uploads/',
    decorateReply: false,
    setHeaders: (res) => {
      res.setHeader('Cross-Origin-Resource-Policy', 'cross-origin');
      res.setHeader('Cache-Control', 'public, max-age=31536000, immutable');
    },
  });

  // Global Validation & Exception Pipelines
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      forbidNonWhitelisted: true,
      transform: true,
      transformOptions: { enableImplicitConversion: true },
    }),
  );

  app.useGlobalFilters(new HttpExceptionFilter());
  app.useGlobalInterceptors(
    app.get(MetricsInterceptor),
    new LoggingInterceptor(),
    new TransformInterceptor(),
  );

  // Global API Prefix with health & metrics endpoint exclusions
  app.setGlobalPrefix('api/v1', {
    exclude: [
      'health/live',
      'health/ready',
      'health/liveness',
      'health/readiness',
      'metrics',
    ],
  });

  // Swagger Documentation Setup (disabled in production by default)
  if (swaggerEnabled) {
    const swaggerConfig = new DocumentBuilder()
      .setTitle('Deal One API (صفقة ون)')
      .setDescription(
        'Production Modular Monolith classifieds marketplace backend API for Egypt',
      )
      .setVersion('1.0.0')
      .addBearerAuth(
        { type: 'http', scheme: 'bearer', bearerFormat: 'JWT' },
        'BearerAuth',
      )
      .build();

    const document = SwaggerModule.createDocument(app, swaggerConfig);
    SwaggerModule.setup('api/docs', app, document);
    logger.log(
      `📚 OpenAPI Documentation available at http://0.0.0.0:${port}/api/docs`,
    );
  } else {
    logger.log('🔒 Swagger UI disabled in production environment');
  }

  // Enable Graceful Shutdown Hooks
  app.enableShutdownHooks();

  await app.listen(port, '0.0.0.0');
  logger.log(
    `🚀 Deal One Backend running on http://0.0.0.0:${port} (env=${nodeEnv}, trustProxy=${JSON.stringify(trustProxy)})`,
  );
}

bootstrap().catch((err) => {
  const logger = new Logger('Bootstrap');
  logger.error(`Fatal startup error: ${err?.message || err}`, err?.stack);
  process.exit(1);
});
