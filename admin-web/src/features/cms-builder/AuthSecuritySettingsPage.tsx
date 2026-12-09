import React, { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Save, ShieldAlert, Lock, KeyRound, Clock } from 'lucide-react';
import { apiClient } from '../../core/api/client';
import { PermissionGate } from '../../core/auth/PermissionGate';
import {
  Button,
  Card,
  ErrorState,
  Input,
  LoadingState,
  Textarea,
} from '../../components/ui';
import { useToast } from '../../components/ToastContext';

interface AuthPolicy {
  registrationEnabled: boolean;
  phoneOtpLoginEnabled: boolean;
  passwordLoginEnabled: boolean;
  emailVerificationRequired: boolean;
  phoneVerificationRequired: boolean;
  socialLoginGoogleEnabled: boolean;
  socialLoginAppleEnabled: boolean;
  passwordMinLength: number;
  passwordRequireUppercase: boolean;
  passwordRequireLowercase: boolean;
  passwordRequireNumber: boolean;
  passwordRequireSymbol: boolean;
  accessTokenTtlMinutes: number;
  refreshTokenTtlDays: number;
  maxActiveSessionsPerUser: number;
  maxFailedLoginAttempts: number;
  lockoutDurationMinutes: number;
  authMaintenanceMode: boolean;
  authMaintenanceMessageAr: string;
  authMaintenanceMessageEn: string;
  securityNotificationsEnabled: boolean;
  discloseBlockReasonToUser: boolean;
  defaultSuspensionReasonAr: string;
  defaultSuspensionReasonEn: string;
  supportContactEmail: string;
  supportContactPhone: string;
  supportContactUrl: string;
}

export function AuthSecuritySettingsPage() {
  const qc = useQueryClient();
  const { notify } = useToast();
  const [form, setForm] = useState<AuthPolicy | null>(null);

  const policyQuery = useQuery({
    queryKey: ['admin-auth-policy'],
    queryFn: ({ signal }) =>
      apiClient.get<AuthPolicy>('/admin/auth-policy', undefined, { signal }),
  });

  useEffect(() => {
    if (policyQuery.data) {
      setForm(policyQuery.data);
    }
  }, [policyQuery.data]);

  const saveMutation = useMutation({
    mutationFn: (payload: AuthPolicy) =>
      apiClient.put<AuthPolicy>('/admin/auth-policy', payload),
    onSuccess: (updated) => {
      qc.setQueryData(['admin-auth-policy'], updated);
      notify('Authentication policy saved and enforced immediately on backend');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  if (policyQuery.isLoading || !form) return <LoadingState />;
  if (policyQuery.isError)
    return (
      <ErrorState
        message={(policyQuery.error as Error).message}
        onRetry={() => policyQuery.refetch()}
      />
    );

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight">
            Authentication &amp; Security Policy
          </h1>
          <p className="text-sm text-muted-foreground">
            All rules configured here are validated and enforced directly by the
            NestJS backend and cached in Redis with instant invalidation.
          </p>
        </div>
        <PermissionGate permission="settings.update">
          <Button
            disabled={saveMutation.isPending}
            onClick={() => saveMutation.mutate(form)}
          >
            <Save className="me-1.5 h-4 w-4" />
            Save &amp; Enforce Policy
          </Button>
        </PermissionGate>
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        {/* Registration & Login Methods */}
        <Card className="space-y-4 p-5">
          <div className="flex items-center gap-2 font-semibold">
            <KeyRound className="h-4 w-4 text-primary" />
            Registration &amp; Login Methods
          </div>
          <div className="space-y-3 text-sm">
            {[
              ['registrationEnabled', 'Allow new user registration'],
              ['phoneOtpLoginEnabled', 'Enable Phone OTP authentication'],
              ['passwordLoginEnabled', 'Enable Password authentication'],
              ['phoneVerificationRequired', 'Require phone verification'],
              ['emailVerificationRequired', 'Require email verification before login'],
              ['socialLoginGoogleEnabled', 'Enable Google social login (when configured)'],
              ['socialLoginAppleEnabled', 'Enable Apple social login (when configured)'],
              ['securityNotificationsEnabled', 'Send security alert notifications'],
            ].map(([key, label]) => (
              <label key={key} className="flex items-center justify-between gap-3">
                <span>{label}</span>
                <input
                  type="checkbox"
                  checked={Boolean(form[key as keyof AuthPolicy])}
                  onChange={(e) =>
                    setForm({ ...form, [key]: e.target.checked })
                  }
                  className="h-4 w-4 accent-primary"
                />
              </label>
            ))}
          </div>
        </Card>

        {/* Password Policy */}
        <Card className="space-y-4 p-5">
          <div className="flex items-center gap-2 font-semibold">
            <Lock className="h-4 w-4 text-primary" />
            Password Policy
          </div>
          <div>
            <label className="text-xs font-semibold">
              Minimum Password Length (6–128)
            </label>
            <Input
              type="number"
              min={6}
              max={128}
              value={form.passwordMinLength}
              onChange={(e) =>
                setForm({ ...form, passwordMinLength: Number(e.target.value) })
              }
            />
          </div>
          <div className="space-y-2.5 text-sm">
            {[
              ['passwordRequireUppercase', 'Require uppercase letter (A–Z)'],
              ['passwordRequireLowercase', 'Require lowercase letter (a–z)'],
              ['passwordRequireNumber', 'Require numeric digit (0–9)'],
              ['passwordRequireSymbol', 'Require special symbol (!@#$)'],
            ].map(([key, label]) => (
              <label key={key} className="flex items-center justify-between gap-3">
                <span>{label}</span>
                <input
                  type="checkbox"
                  checked={Boolean(form[key as keyof AuthPolicy])}
                  onChange={(e) =>
                    setForm({ ...form, [key]: e.target.checked })
                  }
                  className="h-4 w-4 accent-primary"
                />
              </label>
            ))}
          </div>
        </Card>

        {/* Sessions, Tokens & Brute-Force Lockout */}
        <Card className="space-y-4 p-5">
          <div className="flex items-center gap-2 font-semibold">
            <Clock className="h-4 w-4 text-primary" />
            Tokens, Sessions &amp; Lockout Protection
          </div>
          <div className="grid gap-3 sm:grid-cols-2">
            <div>
              <label className="text-xs font-semibold">
                Access Token TTL (minutes)
              </label>
              <Input
                type="number"
                min={5}
                max={120}
                value={form.accessTokenTtlMinutes}
                onChange={(e) =>
                  setForm({
                    ...form,
                    accessTokenTtlMinutes: Number(e.target.value),
                  })
                }
              />
            </div>
            <div>
              <label className="text-xs font-semibold">
                Refresh Token TTL (days)
              </label>
              <Input
                type="number"
                min={1}
                max={90}
                value={form.refreshTokenTtlDays}
                onChange={(e) =>
                  setForm({
                    ...form,
                    refreshTokenTtlDays: Number(e.target.value),
                  })
                }
              />
            </div>
            <div>
              <label className="text-xs font-semibold">
                Max Active Sessions / User
              </label>
              <Input
                type="number"
                min={1}
                max={20}
                value={form.maxActiveSessionsPerUser}
                onChange={(e) =>
                  setForm({
                    ...form,
                    maxActiveSessionsPerUser: Number(e.target.value),
                  })
                }
              />
            </div>
            <div>
              <label className="text-xs font-semibold">
                Max Failed Login Attempts
              </label>
              <Input
                type="number"
                min={3}
                max={20}
                value={form.maxFailedLoginAttempts}
                onChange={(e) =>
                  setForm({
                    ...form,
                    maxFailedLoginAttempts: Number(e.target.value),
                  })
                }
              />
            </div>
            <div className="sm:col-span-2">
              <label className="text-xs font-semibold">
                Temporary Lockout Duration (minutes)
              </label>
              <Input
                type="number"
                min={1}
                max={1440}
                value={form.lockoutDurationMinutes}
                onChange={(e) =>
                  setForm({
                    ...form,
                    lockoutDurationMinutes: Number(e.target.value),
                  })
                }
              />
            </div>
          </div>
        </Card>

        {/* Maintenance & Suspension Disclosure */}
        <Card className="space-y-4 p-5">
          <div className="flex items-center gap-2 font-semibold">
            <ShieldAlert className="h-4 w-4 text-destructive" />
            Maintenance Mode &amp; Account Suspension Policy
          </div>
          <label className="flex items-center justify-between gap-3 rounded-lg border border-destructive/30 bg-destructive/5 p-3 text-sm font-medium">
            <span>Enable Authentication Maintenance Mode (503)</span>
            <input
              type="checkbox"
              checked={form.authMaintenanceMode}
              onChange={(e) =>
                setForm({ ...form, authMaintenanceMode: e.target.checked })
              }
              className="h-4 w-4 accent-destructive"
            />
          </label>
          <div className="grid gap-3 sm:grid-cols-2">
            <div>
              <label className="text-xs font-semibold">
                Maintenance Message (EN)
              </label>
              <Textarea
                rows={2}
                value={form.authMaintenanceMessageEn}
                onChange={(e) =>
                  setForm({ ...form, authMaintenanceMessageEn: e.target.value })
                }
              />
            </div>
            <div>
              <label className="text-xs font-semibold">
                Maintenance Message (AR)
              </label>
              <Textarea
                dir="rtl"
                rows={2}
                value={form.authMaintenanceMessageAr}
                onChange={(e) =>
                  setForm({ ...form, authMaintenanceMessageAr: e.target.value })
                }
              />
            </div>
          </div>
          <label className="flex items-center justify-between gap-3 text-sm">
            <span>Disclose block/suspension reason to affected user</span>
            <input
              type="checkbox"
              checked={form.discloseBlockReasonToUser}
              onChange={(e) =>
                setForm({
                  ...form,
                  discloseBlockReasonToUser: e.target.checked,
                })
              }
              className="h-4 w-4 accent-primary"
            />
          </label>
          <div className="grid gap-3 sm:grid-cols-3">
            <div>
              <label className="text-xs font-semibold">Support Email</label>
              <Input
                value={form.supportContactEmail}
                onChange={(e) =>
                  setForm({ ...form, supportContactEmail: e.target.value })
                }
              />
            </div>
            <div>
              <label className="text-xs font-semibold">Support Phone</label>
              <Input
                value={form.supportContactPhone}
                onChange={(e) =>
                  setForm({ ...form, supportContactPhone: e.target.value })
                }
              />
            </div>
            <div>
              <label className="text-xs font-semibold">Support URL</label>
              <Input
                value={form.supportContactUrl}
                onChange={(e) =>
                  setForm({ ...form, supportContactUrl: e.target.value })
                }
              />
            </div>
          </div>
        </Card>
      </div>
    </div>
  );
}
