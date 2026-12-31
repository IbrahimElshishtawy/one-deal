export const CANONICAL_REEL_SECTIONS = [
  'real-estate',
  'home-appliances',
  'cars',
  'services',
  'building-materials',
  'fashion',
] as const;

export type CanonicalReelSection = (typeof CANONICAL_REEL_SECTIONS)[number];

export const STREAM_UID_REGEX = /^[a-zA-Z0-9_-]{6,128}$/;

export const REEL_UPLOAD_TOKEN_TTL_SECONDS = 3600;
