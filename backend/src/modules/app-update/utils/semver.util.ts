import { BadRequestException } from '@nestjs/common';

export const SEMVER_REGEX = /^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$/;

export interface ParsedSemver {
  major: number;
  minor: number;
  patch: number;
}

export function parseSemver(version: string): ParsedSemver | null {
  if (typeof version !== 'string') return null;
  const trimmed = version.trim();
  const match = SEMVER_REGEX.exec(trimmed);
  if (!match) return null;
  return {
    major: Number.parseInt(match[1], 10),
    minor: Number.parseInt(match[2], 10),
    patch: Number.parseInt(match[3], 10),
  };
}

export function compareSemver(a: string, b: string): -1 | 0 | 1 {
  const parsedA = parseSemver(a);
  const parsedB = parseSemver(b);
  if (!parsedA || !parsedB) {
    throw new BadRequestException(
      `Invalid semantic version string: '${!parsedA ? a : b}'. Expected MAJOR.MINOR.PATCH.`,
    );
  }
  if (parsedA.major !== parsedB.major) {
    return parsedA.major > parsedB.major ? 1 : -1;
  }
  if (parsedA.minor !== parsedB.minor) {
    return parsedA.minor > parsedB.minor ? 1 : -1;
  }
  if (parsedA.patch !== parsedB.patch) {
    return parsedA.patch > parsedB.patch ? 1 : -1;
  }
  return 0;
}

export function compareVersionAndBuild(
  versionA: string,
  buildA: number,
  versionB: string,
  buildB: number,
): -1 | 0 | 1 {
  const semverCmp = compareSemver(versionA, versionB);
  if (semverCmp !== 0) return semverCmp;
  if (buildA === buildB) return 0;
  return buildA > buildB ? 1 : -1;
}
