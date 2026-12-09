import React from 'react';
import { AlertTriangle, CheckCircle2, Smartphone, Info } from 'lucide-react';
import { Card } from '../../components/ui';

export function NativeBrandingPage() {
  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold tracking-tight">
          Native Branding &amp; Splash Configuration
        </h1>
        <p className="text-sm text-muted-foreground">
          Reference overview of compiled native splash assets vs. remotely
          configurable Deal One application experiences.
        </p>
      </div>

      <Card className="border-amber-500/40 bg-amber-500/5 p-5">
        <div className="flex items-start gap-3">
          <AlertTriangle className="mt-0.5 h-5 w-5 shrink-0 text-amber-600" />
          <div className="space-y-1 text-sm">
            <h2 className="font-semibold text-foreground">
              Native Platform Limitation — App Store Build Required
            </h2>
            <p className="text-muted-foreground">
              Android 12+ SplashScreen drawables, Pre-Android 12{' '}
              <code>launch_background.xml</code> bitmaps, and iOS{' '}
              <code>LaunchScreen.storyboard</code> /{' '}
              <code>LaunchImage.imageset</code> assets are compiled into the
              native binary by the OS before Flutter starts. They{' '}
              <strong>cannot be remotely replaced over the air</strong> on
              already installed apps. Updating native splash artwork requires
              building and shipping a new mobile release.
            </p>
          </div>
        </div>
      </Card>

      <div className="grid gap-6 lg:grid-cols-2">
        <Card className="space-y-3 p-5">
          <div className="flex items-center gap-2 font-semibold">
            <Smartphone className="h-4 w-4 text-primary" />
            Requires New Mobile Build (Compiled Native Assets)
          </div>
          <ul className="space-y-2 text-sm text-muted-foreground">
            <li>
              • <strong>Source Artwork:</strong>{' '}
              <code>deal one app/assets/image/logo.png</code>
            </li>
            <li>
              • <strong>Android 12+ (API 31+):</strong>{' '}
              <code>drawable-*/android12splash.png</code> (54% circular safe-zone)
              + <code>values-v31/styles.xml</code> &amp;{' '}
              <code>values-night-v31/styles.xml</code>
            </li>
            <li>
              • <strong>Android Pre-12:</strong>{' '}
              <code>drawable-*/splash_logo.png</code> +{' '}
              <code>drawable/launch_background.xml</code> &amp;{' '}
              <code>drawable-night/launch_background.xml</code>
            </li>
            <li>
              • <strong>iOS Launch Screen:</strong>{' '}
              <code>LaunchImage.imageset</code> (@1x/@2x/@3x) +{' '}
              <code>LaunchScreen.storyboard</code>
            </li>
            <li>
              • <strong>App Launcher Icon &amp; Bundle Name</strong>
            </li>
          </ul>
        </Card>

        <Card className="space-y-3 p-5">
          <div className="flex items-center gap-2 font-semibold">
            <CheckCircle2 className="h-4 w-4 text-emerald-600" />
            Remotely Configurable Live (No App Update Required)
          </div>
          <ul className="space-y-2 text-sm text-muted-foreground">
            <li>
              • <strong>Onboarding Slides &amp; Background Images:</strong>{' '}
              Managed in <em>Onboarding Management</em>
            </li>
            <li>
              • <strong>Home Screen Widgets, Order &amp; Layouts:</strong>{' '}
              Managed in <em>Home Screen Builder</em>
            </li>
            <li>
              • <strong>Quick Shortcuts &amp; Promotional Banners:</strong>{' '}
              Managed in <em>Shortcuts</em> &amp; <em>Promotional Banners</em>
            </li>
            <li>
              • <strong>Theme Colors, Texts &amp; Emergency Switches:</strong>{' '}
              Managed in <em>Application Appearance</em>
            </li>
            <li>
              • <strong>Auth Registration, Lockout &amp; Security Policy:</strong>{' '}
              Managed in <em>Authentication &amp; Security</em>
            </li>
          </ul>
          <div className="flex items-center gap-2 rounded-lg bg-muted/60 p-3 text-xs text-muted-foreground">
            <Info className="h-4 w-4 shrink-0" />
            All remote changes invalidate Redis caches immediately upon publish.
          </div>
        </Card>
      </div>
    </div>
  );
}
