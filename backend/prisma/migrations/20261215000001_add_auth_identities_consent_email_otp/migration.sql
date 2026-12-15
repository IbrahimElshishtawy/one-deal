-- Additive, backward-compatible migration for Deal One Auth Identities, Legal Consents, and Email Verification OTPs.
-- Rollback: DROP TABLE IF EXISTS "email_verification_otps", "user_legal_consents", "user_auth_identities";

CREATE TABLE IF NOT EXISTS "user_auth_identities" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "user_id" UUID NOT NULL,
    "provider" VARCHAR(30) NOT NULL,
    "provider_subject" VARCHAR(255) NOT NULL,
    "provider_email" VARCHAR(255),
    "is_private_relay" BOOLEAN NOT NULL DEFAULT false,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "user_auth_identities_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "user_auth_identities_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE UNIQUE INDEX IF NOT EXISTS "user_auth_identities_provider_provider_subject_key" ON "user_auth_identities"("provider", "provider_subject");
CREATE INDEX IF NOT EXISTS "user_auth_identities_user_id_idx" ON "user_auth_identities"("user_id");

CREATE TABLE IF NOT EXISTS "user_legal_consents" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "user_id" UUID NOT NULL,
    "terms_version" VARCHAR(30) NOT NULL,
    "privacy_version" VARCHAR(30) NOT NULL,
    "accepted_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "ip_address" VARCHAR(50),
    "user_agent" VARCHAR(500),

    CONSTRAINT "user_legal_consents_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "user_legal_consents_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE INDEX IF NOT EXISTS "user_legal_consents_user_id_accepted_at_idx" ON "user_legal_consents"("user_id", "accepted_at");

CREATE TABLE IF NOT EXISTS "email_verification_otps" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "user_id" UUID,
    "email" VARCHAR(255) NOT NULL,
    "code_hash" VARCHAR(255) NOT NULL,
    "attempts" SMALLINT NOT NULL DEFAULT 0,
    "is_consumed" BOOLEAN NOT NULL DEFAULT false,
    "expires_at" TIMESTAMPTZ NOT NULL,
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "email_verification_otps_pkey" PRIMARY KEY ("id")
);

CREATE INDEX IF NOT EXISTS "email_verification_otps_email_expires_at_is_consumed_idx" ON "email_verification_otps"("email", "expires_at", "is_consumed");
