import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/seller_settings/application/providers/seller_settings_providers.dart';
import 'package:market_space/features/seller_settings/domain/entities/seller_settings_entities.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

/// Communication & Contact Privacy Settings Page.
class CommunicationSettingsPage extends ConsumerStatefulWidget {
  const CommunicationSettingsPage({super.key});

  @override
  ConsumerState<CommunicationSettingsPage> createState() =>
      _CommunicationSettingsPageState();
}

class _CommunicationSettingsPageState
    extends ConsumerState<CommunicationSettingsPage> {
  final _welcomeCtrl = TextEditingController();
  final _replyCtrl = TextEditingController();
  CommunicationSettingsEntity? _local;
  bool _initialized = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _welcomeCtrl.dispose();
    _replyCtrl.dispose();
    super.dispose();
  }

  void _init(CommunicationSettingsEntity loaded) {
    if (_initialized) return;
    _initialized = true;
    _local = loaded;
    _welcomeCtrl.text = loaded.autoWelcomeMessage ?? '';
  }

  Future<void> _save() async {
    final current = _local;
    if (_isSaving || current == null) return;
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    setState(() => _isSaving = true);
    try {
      final updated = await ref
          .read(sellerSettingsRepositoryProvider)
          .updateCommunicationSettings(
            current.copyWith(autoWelcomeMessage: _welcomeCtrl.text.trim()),
          );
      if (mounted) {
        setState(() => _local = updated);
        ref.invalidate(communicationSettingsProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isArabic
                  ? 'تم حفظ إعدادات التواصل بنجاح'
                  : 'Communication settings saved',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              ErrorPresenter.present(err, isArabic: isArabic).message,
            ),
            backgroundColor: DealOneTokens.dangerRed,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _addQuickReply() {
    final text = _replyCtrl.text.trim();
    if (text.isEmpty || _local == null) return;
    if (_local!.quickReplies.length >= 10) return;
    setState(() {
      _local = _local!.copyWith(quickReplies: [..._local!.quickReplies, text]);
      _replyCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final settingsAsync = ref.watch(communicationSettingsProvider);

    return Scaffold(
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        elevation: 0,
        title: Text(
          isArabic ? 'إعدادات التواصل' : 'Communication Settings',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: DealOneTokens.textPrimaryOf(context),
          ),
        ),
      ),
      body: settingsAsync.when(
        loading: () => const Center(child: AppLoadingIndicator()),
        error: (err, _) => DealOneErrorStateView(
          error: err,
          onRetry: () => ref.invalidate(communicationSettingsProvider),
        ),
        data: (loaded) {
          _init(loaded);
          final s = _local ?? loaded;
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              Material(
                color: DealOneTokens.cardSurfaceOf(context),
                shape: RoundedRectangleBorder(
                  borderRadius: AppRadii.lg,
                  side: BorderSide(color: DealOneTokens.cardBorderOf(context)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    SwitchListTile(
                      key: const Key('comm_allow_messages_switch'),
                      title: Text(
                        isArabic
                            ? 'استقبال رسائل المستخدمين'
                            : 'Allow Buyer Messages',
                      ),
                      value: s.allowMessages,
                      onChanged: (v) =>
                          setState(() => _local = s.copyWith(allowMessages: v)),
                    ),
                    SwitchListTile(
                      key: const Key('comm_show_phone_switch'),
                      title: Text(
                        isArabic ? 'إظهار رقم الهاتف' : 'Show Phone Number',
                      ),
                      value: s.showPhone,
                      onChanged: (v) =>
                          setState(() => _local = s.copyWith(showPhone: v)),
                    ),
                    SwitchListTile(
                      title: Text(
                        isArabic
                            ? 'إظهار وسائل التواصل على الإعلانات'
                            : 'Show Contact Details on Listings',
                      ),
                      value: s.showContactOnListings,
                      onChanged: (v) => setState(
                        () => _local = s.copyWith(showContactOnListings: v),
                      ),
                    ),
                    SwitchListTile(
                      title: Text(
                        isArabic
                            ? 'إظهار البريد الإلكتروني التجاري'
                            : 'Show Business Email',
                      ),
                      value: s.showEmail,
                      onChanged: (v) =>
                          setState(() => _local = s.copyWith(showEmail: v)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _welcomeCtrl,
                maxLines: 3,
                maxLength: 500,
                decoration: InputDecoration(
                  labelText: isArabic
                      ? 'رسالة ترحيب تلقائية في المحادثات'
                      : 'Auto Welcome Message',
                  border: const OutlineInputBorder(borderRadius: AppRadii.md),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                isArabic ? 'الردود السريعة (Quick Replies)' : 'Quick Replies',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: DealOneTokens.textPrimaryOf(context),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _replyCtrl,
                      decoration: InputDecoration(
                        hintText: isArabic
                            ? 'أضف رداً سريعاً...'
                            : 'Add a quick reply...',
                        isDense: true,
                        border: const OutlineInputBorder(
                          borderRadius: AppRadii.md,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: DealOneTokens.navy,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _addQuickReply,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              if (s.quickReplies.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: s.quickReplies
                      .map(
                        (r) => Chip(
                          label: Text(r),
                          onDeleted: () {
                            final next = List<String>.from(s.quickReplies)
                              ..remove(r);
                            setState(
                              () => _local = s.copyWith(quickReplies: next),
                            );
                          },
                        ),
                      )
                      .toList(),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('save_communication_settings_button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: DealOneTokens.navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadii.md,
                    ),
                  ),
                  onPressed: _isSaving ? null : _save,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(
                    isArabic ? 'حفظ الإعدادات' : 'Save Settings',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
