import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/features/auth/domain/entities/auth_session.dart';
import 'package:market_space/features/auth/presentation/l10n/auth_l10n_extension.dart';
import 'package:market_space/features/auth/presentation/theme/auth_design_tokens.dart';
import 'package:market_space/features/auth/presentation/widgets/common/auth_primary_button.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';

/// Displays complete, versioned Deal One Terms & Conditions or Privacy Policy
/// inside the auth flow, fetching the latest version from `/api/v1/legal/*`
/// with a full built-in AR/EN fallback and an explicit "I have read" action.
class LegalDocumentPage extends ConsumerWidget {
  final LegalDocumentType documentType;

  const LegalDocumentPage({super.key, required this.documentType});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.authL10n;
    final isRtl = context.isRtl;
    final isTerms = documentType == LegalDocumentType.termsOfService;
    final docKey = isTerms ? 'terms' : 'privacy';
    final docAsync = ref.watch(legalDocumentProvider(docKey));

    final title = isTerms ? l10n.legalTermsTitle : l10n.legalPrivacyTitle;

    return Scaffold(
      backgroundColor: AuthDesignTokens.backgroundOf(context),
      appBar: AppBar(
        backgroundColor: AuthDesignTokens.backgroundOf(context),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () {
            if (context.canPop()) context.pop();
          },
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AuthDesignTokens.headingOf(context),
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: docAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => _LegalDocumentBody(
                version: 'v1.0',
                sections: _fallbackSections(isTerms: isTerms, isRtl: isRtl),
                isRtl: isRtl,
              ),
              data: (doc) {
                final rawBody = isRtl
                    ? (doc.bodyAr ?? doc.bodyEn ?? '')
                    : (doc.bodyEn ?? doc.bodyAr ?? '');
                final parsed = _parseMarkdownSections(rawBody);
                final sections = parsed.isNotEmpty
                    ? parsed
                    : _fallbackSections(isTerms: isTerms, isRtl: isRtl);
                return _LegalDocumentBody(
                  version: doc.version.isNotEmpty ? doc.version : 'v1.0',
                  sections: sections,
                  isRtl: isRtl,
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  List<_LegalSection> _parseMarkdownSections(String rawBody) {
    final normalized = rawBody.replaceAll('\r\n', '\n').trim();
    if (normalized.isEmpty) return const [];
    final sections = <_LegalSection>[];
    String heading = '';
    final buffer = StringBuffer();

    void flush() {
      final text = buffer.toString().trim();
      if (heading.isNotEmpty && text.isNotEmpty) {
        sections.add(_LegalSection(heading: heading, body: text));
      }
      buffer.clear();
    }

    for (final line in normalized.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.startsWith('## ') || trimmed.startsWith('# ')) {
        flush();
        heading = trimmed.replaceFirst(RegExp(r'^#+\s*'), '');
      } else {
        buffer.writeln(line);
      }
    }
    flush();
    return sections;
  }

  List<_LegalSection> _fallbackSections({
    required bool isTerms,
    required bool isRtl,
  }) {
    if (isTerms) {
      return isRtl
          ? const [
              _LegalSection(
                heading: '1. الغرض من التطبيق ونطاق المنصة',
                body:
                    'منصة ديل ون (Deal One) هي منصة سوق إلكتروني تتيح للمشترين والبائعين استكشاف المنتجات والخدمات والعقارات والتواصل المباشر لإتمام الصفقات بأمان.',
              ),
              _LegalSection(
                heading: '2. تسجيل الحساب والتحقق من الهوية',
                body:
                    'يجب تقديم اسم عرض حقيقي ورقم هاتف صالح يتم التحقق من ملكيته عبر رمز تحقق (OTP). يُحظر إنشاء حسابات مكررة أو انتحال هوية الغير.',
              ),
              _LegalSection(
                heading: '3. قواعد الإعلانات والأنشطة المحظورة والاحتيال',
                body:
                    'يلتزم البائع بدقة الأوصاف والأسعار، وتُحظر السلع غير المشروعة أو المقلدة أو أي محاولات احتيال أو إساءة استخدام. تحتفظ المنصة بحق إزالة المحتوى المخالف أو تعليق الحساب.',
              ),
              _LegalSection(
                heading: '4. الملكية الفكرية وتحديد المسؤولية والتواصل',
                body:
                    'يحتفظ المستخدم بملكية محتواه، بينما تعود حقوق المنصة لديل ون. للاستفسار: support@dealone.app.',
              ),
            ]
          : const [
              _LegalSection(
                heading: '1. Application Purpose & Scope',
                body:
                    'Deal One is an online marketplace enabling buyers and sellers to discover products, services, and real estate and communicate directly.',
              ),
              _LegalSection(
                heading: '2. Account Registration & Verification',
                body:
                    'You must provide a real display name and a valid phone number verified via OTP. Duplicate accounts and impersonation are prohibited.',
              ),
              _LegalSection(
                heading: '3. Listing Rules, Prohibited Activities & Fraud',
                body:
                    'Sellers must provide accurate listings. Illegal, counterfeit, or fraudulent activity is strictly prohibited and may result in content removal or account suspension.',
              ),
              _LegalSection(
                heading: '4. Intellectual Property, Liability & Contact',
                body:
                    'You retain ownership of your content while Deal One owns platform IP. Contact: support@dealone.app.',
              ),
            ];
    }

    return isRtl
        ? const [
            _LegalSection(
              heading: '1. المعلومات التي نجمعها',
              body:
                  'نجمع رقم الهاتف بصيغته القياسية (E.164)، والبريد الإلكتروني عند تقديمه، ومعرفات مزودي المصادقة (Google/Apple)، ومعلومات الملف الشخصي الأساسية.',
            ),
            _LegalSection(
              heading: '2. الجلسات والأجهزة وأمن البيانات',
              body:
                  'تحتفظ ديل ون بسجلات جلسات المصادقة اللازمة لإبقاء حسابك مسجل الدخول وإدارة أجهزتك وحماية حسابك. لا نخزن كلمات المرور بصيغة نصية ولا نحتفظ بجميع بياناتك بشكل دائم.',
            ),
            _LegalSection(
              heading: '3. معالجو البيانات وحذف الحساب وحقوقك',
              body:
                  'نستخدم مزودين معتمدين لتسليم رموز واتساب (WhatsApp OTP) والمصادقة. يمكنك طلب حذف حسابك في أي وقت عبر الإعدادات أو عبر support@dealone.app.',
            ),
          ]
        : const [
            _LegalSection(
              heading: '1. Information We Collect',
              body:
                  'We collect your normalized E.164 phone number, email address when provided, authentication provider identifiers (Google/Apple), and basic profile details.',
            ),
            _LegalSection(
              heading: '2. Sessions, Devices & Security',
              body:
                  'Deal One maintains necessary authentication session records to keep your account signed in, manage active devices, and protect your account. Passwords are never stored in plain text and user data is not retained permanently.',
            ),
            _LegalSection(
              heading: '3. Third-Party Processors, Account Deletion & Rights',
              body:
                  'We use authorized processors for WhatsApp OTP delivery and authentication. You may request account deletion anytime via Settings or support@dealone.app.',
            ),
          ];
  }
}

class _LegalDocumentBody extends StatelessWidget {
  final String version;
  final List<_LegalSection> sections;
  final bool isRtl;

  const _LegalDocumentBody({
    required this.version,
    required this.sections,
    required this.isRtl,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AuthDesignTokens.horizontalPadding,
            AuthDesignTokens.spaceSm,
            AuthDesignTokens.horizontalPadding,
            AuthDesignTokens.spaceSm,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AuthDesignTokens.infoTintOf(context),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isRtl ? 'الإصدار $version' : 'Version $version',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AuthDesignTokens.linkOf(context),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(AuthDesignTokens.horizontalPadding),
            itemCount: sections.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final section = sections[index];
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AuthDesignTokens.surfaceOf(context),
                  borderRadius: BorderRadius.circular(
                    AuthDesignTokens.cardRadius,
                  ),
                  border: Border.all(
                    color: AuthDesignTokens.borderOf(context),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.heading,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AuthDesignTokens.headingOf(context),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      section.body,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.65,
                        color: AuthDesignTokens.bodyOf(context),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AuthDesignTokens.horizontalPadding,
            AuthDesignTokens.spaceSm,
            AuthDesignTokens.horizontalPadding,
            AuthDesignTokens.spaceBase,
          ),
          child: AuthPrimaryButton(
            key: const Key('legal_document_confirm_read_button'),
            label: isRtl ? 'قرأت وأوافق' : 'I have read and understood',
            onPressed: () {
              if (context.canPop()) context.pop(true);
            },
          ),
        ),
      ],
    );
  }
}

class _LegalSection {
  final String heading;
  final String body;

  const _LegalSection({required this.heading, required this.body});
}
