import * as crypto from 'crypto';
import * as zlib from 'zlib';
import { Readable } from 'stream';
import { BadRequestException, PayloadTooLargeException } from '@nestjs/common';

export const MAX_IMAGE_BYTES = 15 * 1024 * 1024; // 15 MB decompressed cap
export const MAX_VIDEO_BYTES = 60 * 1024 * 1024; // 60 MB decompressed cap

/**
 * Computes SHA-256 hex digest of a Buffer for cryptographic integrity verification.
 */
export function sha256Hex(buffer: Buffer): string {
  return crypto.createHash('sha256').update(buffer).digest('hex');
}

/**
 * Verifies actual binary file magic bytes against the declared MIME type.
 * Prevents MIME spoofing, polyglot HTML/SVG uploads, and corrupted payloads.
 */
export function verifyMagicBytes(buffer: Buffer, declaredMime: string): boolean {
  if (!buffer || buffer.length < 12) return false;

  switch (declaredMime.toLowerCase()) {
    case 'image/jpeg':
      // JPEG SOI marker: FF D8 FF
      return buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff;

    case 'image/png':
      // PNG signature: 89 50 4E 47 0D 0A 1A 0A
      return (
        buffer[0] === 0x89 &&
        buffer[1] === 0x50 &&
        buffer[2] === 0x4e &&
        buffer[3] === 0x47 &&
        buffer[4] === 0x0d &&
        buffer[5] === 0x0a &&
        buffer[6] === 0x1a &&
        buffer[7] === 0x0a
      );

    case 'image/webp':
      // RIFF....WEBP
      return (
        buffer.subarray(0, 4).toString('ascii') === 'RIFF' &&
        buffer.subarray(8, 12).toString('ascii') === 'WEBP'
      );

    case 'video/mp4':
    case 'video/quicktime':
      // ISO Base Media File Format: bytes 4..8 == 'ftyp'
      return buffer.subarray(4, 8).toString('ascii') === 'ftyp';

    case 'video/webm':
      // EBML / Matroska header: 1A 45 DF A3
      return (
        buffer[0] === 0x1a &&
        buffer[1] === 0x45 &&
        buffer[2] === 0xdf &&
        buffer[3] === 0xa3
      );

    default:
      return false;
  }
}

/**
 * Safely decompresses a GZip buffer with strict zip-bomb byte-limit protection.
 * Runs asynchronously on libuv threadpool so the Node event loop stays non-blocking.
 */
export function safeGunzipWithLimit(
  compressed: Buffer,
  maxDecompressedBytes: number,
): Promise<Buffer> {
  return new Promise((resolve, reject) => {
    const gunzip = zlib.createGunzip();
    const chunks: Buffer[] = [];
    let totalBytes = 0;
    let settled = false;

    const fail = (err: Error) => {
      if (settled) return;
      settled = true;
      gunzip.destroy();
      reject(err);
    };

    gunzip.on('data', (chunk: Buffer) => {
      totalBytes += chunk.length;
      if (totalBytes > maxDecompressedBytes) {
        fail(
          new PayloadTooLargeException(
            `Decompressed media exceeds maximum allowed size (${Math.round(maxDecompressedBytes / (1024 * 1024))} MB)`,
          ),
        );
        return;
      }
      chunks.push(chunk);
    });

    gunzip.on('end', () => {
      if (settled) return;
      settled = true;
      resolve(Buffer.concat(chunks, totalBytes));
    });

    gunzip.on('error', () => {
      fail(new BadRequestException('Invalid or corrupted gzip media payload'));
    });

    Readable.from(compressed).pipe(gunzip);
  });
}

/**
 * Losslessly compresses a Buffer using async zlib.gzip (level 6 balances CPU & ratio).
 */
export function gzipBufferAsync(raw: Buffer, level = 6): Promise<Buffer> {
  return new Promise((resolve, reject) => {
    zlib.gzip(raw, { level }, (err, result) => {
      if (err) reject(err);
      else resolve(result);
    });
  });
}
