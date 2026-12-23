import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/presentation/pages/appliances_store_profile_page.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Department-aware Business / Store Profile dispatcher (`/stores/:sectionSlug/:accountId`).
/// - Routes `home-appliances` to the dedicated [AppliancesStoreProfilePage].
/// - Renders an isolated, department-scoped Business Profile for all other
///   active departments (`real-estate`, `services`, `building-materials`, `cars`,
///   `fashion`, and future departments) using `GET /home/sections/:sectionSlug/stores/:accountId`.
class DepartmentStoreProfilePage extends ConsumerStatefulWidget {
  final String sectionSlug;
  final String accountId;

  const DepartmentStoreProfilePage({
    super.key,
    required this.sectionSlug,
    required this.accountId,
  });

  @override
  ConsumerState<DepartmentStoreProfilePage> createState() =>
      _DepartmentStoreProfilePageState();
}

class _DepartmentStoreProfilePageState
    extends ConsumerState<DepartmentStoreProfilePage> {
  Map<String, dynamic>? _store;
  List<Map<String, dynamic>> _items = const [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.sectionSlug != 'home-appliances') {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final res = await ref.read(apiClientProvider).get(
        '/home/sections/${widget.sectionSlug}/stores/${widget.accountId}',
        queryParameters: {'page': 1, 'limit': 24},
      );
      final raw = res.data is Map
          ? Map<String, dynamic>.from(res.data as Map)
          : const <String, dynamic>{};
      final data = raw['data'] is Map
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : raw;
      if (!mounted) return;
      setState(() {
        _store = data['store'] is Map
            ? Map<String, dynamic>.from(data['store'] as Map)
            : null;
        _items = (data['items'] as List? ?? const [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.sectionSlug == 'home-appliances') {
      return AppliancesStoreProfilePage(accountId: widget.accountId);
    }

    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final storeName = _store?['displayName']?.toString() ??
        (isArabic ? 'الملف التجاري' : 'Business Profile');
    final logoUrl = _store?['logoUrl']?.toString();
    final desc = _store?['description']?.toString();
    final isVerified = _store?['isVerified'] == true;
    final count = (_store?['listingsCount'] as num?)?.toInt() ?? _items.length;

    return Scaffold(
      key: Key('department_store_profile_${widget.sectionSlug}'),
      backgroundColor: DealOneTokens.pageBgOf(context),
      appBar: AppBar(
        backgroundColor: DealOneTokens.cardSurfaceOf(context),
        foregroundColor: DealOneTokens.textPrimaryOf(context),
        elevation: 0,
        title: Text(
          storeName,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      body: _isLoading && _store == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _store == null
              ? Center(
                  child: FilledButton(
                    onPressed: _load,
                    child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: DealOneTokens.cardSurfaceOf(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: DealOneTokens.dividerOf(context),
                          ),
                        ),
                        child: Row(
                          children: [
                            ClipOval(
                              child: logoUrl != null &&
                                      logoUrl.trim().isNotEmpty
                                  ? AppNetworkImage(
                                      imageUrl: logoUrl,
                                      width: 56,
                                      height: 56,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      width: 56,
                                      height: 56,
                                      color: DealOneTokens.inputFillOf(context),
                                      child: const Icon(
                                        Icons.storefront_rounded,
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          storeName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                            color: DealOneTokens.textPrimaryOf(
                                              context,
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (isVerified) ...[
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.verified_rounded,
                                          size: 16,
                                          color: Color(0xFF38BDF8),
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (desc != null &&
                                      desc.trim().isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      desc,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: DealOneTokens.textSecondaryOf(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 6),
                                  Text(
                                    isArabic
                                        ? '$count عنصر منشور في هذا القسم'
                                        : '$count published items in this department',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: DealOneTokens.textSecondaryOf(
                                        context,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (_items.isEmpty)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              isArabic
                                  ? 'لا توجد عناصر منشورة في هذا القسم حالياً'
                                  : 'No published items in this department',
                              style: TextStyle(
                                color: DealOneTokens.textSecondaryOf(context),
                              ),
                            ),
                          ),
                        )
                      else
                        ..._items.map((item) {
                          final price = (item['price'] as num?)?.toDouble() ?? 0;
                          final currency = item['currency']?.toString() ?? 'EGP';
                          final thumb = item['thumbnailUrl']?.toString();
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Material(
                              color: DealOneTokens.cardSurfaceOf(context),
                              borderRadius: BorderRadius.circular(14),
                              child: InkWell(
                                onTap: () =>
                                    context.push('/listings/${item['id']}'),
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: DealOneTokens.dividerOf(context),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: thumb != null &&
                                                thumb.trim().isNotEmpty
                                            ? AppNetworkImage(
                                                imageUrl: thumb,
                                                width: 64,
                                                height: 64,
                                                fit: BoxFit.cover,
                                              )
                                            : Container(
                                                width: 64,
                                                height: 64,
                                                color: DealOneTokens.inputFillOf(
                                                  context,
                                                ),
                                                child: const Icon(
                                                  Icons.image_outlined,
                                                ),
                                              ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item['title']?.toString() ?? '',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13.5,
                                                color:
                                                    DealOneTokens.textPrimaryOf(
                                                      context,
                                                    ),
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${price.toStringAsFixed(0)} $currency',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13,
                                                color: DealOneTokens
                                                    .primaryAccentOf(context),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(Icons.chevron_right_rounded),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
    );
  }
}
