import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/update/app_update_policy.dart';
import 'package:market_space/core/update/app_update_service.dart';

class UpdateDialog extends StatefulWidget {
  final AppUpdatePolicy policy;
  final AppVersion? installedVersion;
  final Future<UpdateFlowResult> Function() onUpdateNow;
  final Future<void> Function() onLater;

  const UpdateDialog({
    super.key,
    required this.policy,
    this.installedVersion,
    required this.onUpdateNow,
    required this.onLater,
  });

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _isUpdating = false;
  String? _feedbackMessage;

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';

  Future<void> _handleUpdateNow() async {
    setState(() {
      _isUpdating = true;
      _feedbackMessage = null;
    });
    final result = await widget.onUpdateNow();
    if (!mounted) return;
    setState(() {
      _isUpdating = false;
    });
    if (result == UpdateFlowResult.storeOpened ||
        result == UpdateFlowResult.completed) {
      Navigator.of(context).pop();
      return;
    }
    if (result == UpdateFlowResult.storeUrlUnavailable) {
      setState(() {
        _feedbackMessage = _isArabic
            ? 'رابط المتجر غير متاح حالياً.'
            : 'Store link is currently unavailable.';
      });
    } else if (result == UpdateFlowResult.cancelled) {
      setState(() {
        _feedbackMessage = _isArabic
            ? 'تم إلغاء التحديث.'
            : 'Update was cancelled.';
      });
    } else if (result == UpdateFlowResult.failed) {
      setState(() {
        _feedbackMessage = _isArabic
            ? 'تعذر بدء التحديث. يرجى المحاولة لاحقاً.'
            : 'Unable to start update. Please try again later.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.system_update_rounded,
              color: colorScheme.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.policy.updateTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.installedVersion != null
                      ? 'v${widget.installedVersion!.semanticString} → v${widget.policy.latestVersion}'
                      : 'v${widget.policy.latestVersion}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.policy.updateMessage,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          if (widget.policy.releaseNotes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.5,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                widget.policy.releaseNotes,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
          if (_feedbackMessage != null) ...[
            const SizedBox(height: 12),
            Text(
              _feedbackMessage!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.error,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isUpdating
              ? null
              : () async {
                  await widget.onLater();
                  if (context.mounted) {
                    Navigator.of(context).pop();
                  }
                },
          child: Text(_isArabic ? 'لاحقاً' : 'Later'),
        ),
        FilledButton(
          onPressed: _isUpdating ? null : _handleUpdateNow,
          child: _isUpdating
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_isArabic ? 'تحديث الآن' : 'Update Now'),
        ),
      ],
    );
  }
}
