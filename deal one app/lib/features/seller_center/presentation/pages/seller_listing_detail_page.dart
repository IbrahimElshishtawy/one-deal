import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/conversations/domain/entities/conversation_entity.dart';
import 'package:market_space/features/seller_center/application/providers/listing_feedback_providers.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/application/providers/property_workspace_providers.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/domain/entities/property_workspace_models.dart';
import 'package:market_space/features/seller_center/presentation/controllers/seller_listing_action_handler.dart';
import 'package:market_space/features/seller_center/presentation/widgets/interested_customers_sheets.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_states_widgets.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';

/// Enterprise Seller Property Workspace backed by:
/// - `GET /seller-center/listings/:id/workspace`
/// - `GET /seller-center/listings/:id/interested`
/// - `POST /seller-center/listings/:id/outreach`
/// - `POST /seller-center/listings/:id/close-deal`
class SellerListingDetailPage extends ConsumerStatefulWidget {
  final String listingId;
  final int initialTab;

  const SellerListingDetailPage({
    super.key,
    required this.listingId,
    this.initialTab = 0,
  });

  @override
  ConsumerState<SellerListingDetailPage> createState() =>
      _SellerListingDetailPageState();
}

class _SellerListingDetailPageState
    extends ConsumerState<SellerListingDetailPage>
    with SingleTickerProviderStateMixin {
  static const _bg = Color(0xFF111315);
  static const _surface = Color(0xFF1A1D21);
  static const _border = Color(0xFF2A2F36);
  static const _primary = Color(0xFFF59E0B);
  static const _secondary = Color(0xFF3B82F6);
  static const _textPrimary = Color(0xFFF9FAFB);
  static const _textSecondary = Color(0xFF9CA3AF);
  static const _success = Color(0xFF22C55E);
  static const _error = Color(0xFFEF4444);

  late final TabController _tabController;
  int _interestedSubSection = 0; // 0: favorites, 1: inquiries, 2: viewings

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _refreshAll() {
    ref.invalidate(propertyWorkspaceProvider(widget.listingId));
    ref.invalidate(propertyInterestedProvider(widget.listingId));
    ref.invalidate(sellerListingDetailProvider(widget.listingId));
  }

  String _fmtDate(dynamic raw) {
    if (raw == null) return '-';
    final dt = raw is DateTime ? raw : DateTime.tryParse(raw.toString());
    if (dt == null) return '-';
    final l = dt.toLocal();
    return '${l.year}/${l.month.toString().padLeft(2, '0')}/${l.day.toString().padLeft(2, '0')}';
  }

  String _kindLabel(String? kind, bool ar) {
    switch (kind) {
      case 'rent':
        return ar ? 'إيجار' : 'Rent';
      case 'sale':
        return ar ? 'بيع' : 'Sale';
      default:
        return ar ? 'مشروع / عقار' : (kind ?? 'Property');
    }
  }

  String _statusLabel(Map<String, dynamic> l, bool ar) {
    if (l['isAdminSuspended'] == true) return ar ? 'موقوف إدارياً' : 'Suspended';
    final avail = l['availabilityStatus']?.toString();
    if (avail == 'sold') return ar ? 'تم البيع' : 'Sold';
    if (avail == 'rented') return ar ? 'تم التأجير' : 'Rented';
    final pub = l['publicationStatus']?.toString();
    if (pub == 'published') return ar ? 'نشط' : 'Published';
    if (pub == 'hidden') return ar ? 'متوقف مؤقتاً' : 'Paused';
    if (pub == 'expired') return ar ? 'منتهي' : 'Expired';
    if (pub == 'archived') return ar ? 'مؤرشف' : 'Archived';
    final mod = l['moderationStatus']?.toString();
    if (mod == 'pending') return ar ? 'قيد المراجعة' : 'Pending';
    if (mod == 'rejected') return ar ? 'مرفوض' : 'Rejected';
    return ar ? 'مسودة' : 'Draft';
  }

  Color _statusColor(Map<String, dynamic> l) {
    if (l['isAdminSuspended'] == true || l['moderationStatus'] == 'rejected') {
      return _error;
    }
    final avail = l['availabilityStatus']?.toString();
    if (avail == 'sold' || avail == 'rented') return _secondary;
    if (l['publicationStatus'] == 'published') return _success;
    return _primary;
  }

  Future<void> _openEdit() async {
    await context.push(RouteNames.sellerListingEditFor(widget.listingId));
    _refreshAll();
  }

  Future<void> _openMedia() async {
    await context.push(RouteNames.sellerListingMediaFor(widget.listingId));
    _refreshAll();
  }

  Future<void> _openViewings({String initialStatus = 'pending'}) async {
    await context.push(
      RouteNames.sellerListingViewingsFor(
        widget.listingId,
        initialStatus: initialStatus,
      ),
    );
    _refreshAll();
  }

  Future<void> _showWorkspaceOverflowMenu(bool ar) async {
    final picked = await showModalBottomSheet<MyAdAction>(
      context: context,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: _border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              key: const Key('workspace_menu_pause'),
              leading: const Icon(
                Icons.pause_circle_outline_rounded,
                color: Color(0xFFCBD5E1),
              ),
              title: Text(
                ar ? 'إيقاف مؤقت' : 'Pause',
                style: const TextStyle(
                  color: _textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => Navigator.pop(ctx, MyAdAction.pause),
            ),
            ListTile(
              key: const Key('workspace_menu_duplicate'),
              leading: const Icon(
                Icons.copy_rounded,
                color: _textPrimary,
              ),
              title: Text(
                ar ? 'نسخ كمسودة' : 'Duplicate as Draft',
                style: const TextStyle(
                  color: _textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => Navigator.pop(ctx, MyAdAction.duplicateAsDraft),
            ),
            ListTile(
              key: const Key('workspace_menu_archive'),
              leading: const Icon(
                Icons.archive_outlined,
                color: Color(0xFFCBD5E1),
              ),
              title: Text(
                ar ? 'أرشفة' : 'Archive',
                style: const TextStyle(
                  color: _textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => Navigator.pop(ctx, MyAdAction.archive),
            ),
            ListTile(
              key: const Key('workspace_menu_delete'),
              leading: const Icon(
                Icons.delete_outline_rounded,
                color: _error,
              ),
              title: Text(
                ar ? 'حذف' : 'Delete',
                style: const TextStyle(
                  color: _error,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onTap: () => Navigator.pop(ctx, MyAdAction.delete),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    await _runLegacyAction(picked);
  }

  Future<void> _openBuyerPreview() async {
    await context.push('/listings/${widget.listingId}');
  }

  Future<void> _runLegacyAction(MyAdAction action) async {
    final detail =
        await ref.read(sellerListingDetailProvider(widget.listingId).future);
    if (!mounted) return;
    final handler = SellerListingActionHandler(context: context, ref: ref);
    final outcome = await handler.handle(detail.listing, action);
    if (!mounted) return;
    if (outcome == SellerListingActionOutcome.deleted) {
      context.pop(true);
    } else if (outcome == SellerListingActionOutcome.updated) {
      _refreshAll();
    }
  }

  ConversationEntity _buildSellerConversationEntity(
    PropertyWorkspaceEntity ws, {
    required String conversationId,
    required String buyerUserId,
    required String buyerDisplayName,
    String? buyerAvatarUrl,
    String? lastMessageText,
    DateTime? lastMessageAt,
  }) {
    final listing = ws.listing;
    final rawPrice = listing['price'];
    final price = rawPrice is num
        ? rawPrice.toDouble()
        : (double.tryParse(rawPrice?.toString() ?? '') ?? 0.0);
    String? thumb = listing['thumbnailUrl']?.toString();
    if ((thumb == null || thumb.trim().isEmpty) && listing['media'] is List) {
      final mediaList = listing['media'] as List;
      if (mediaList.isNotEmpty && mediaList.first is Map) {
        thumb = (mediaList.first as Map)['url']?.toString();
      }
    }
    return ConversationEntity(
      id: conversationId,
      listingId: widget.listingId,
      buyerUserId: buyerUserId,
      sellerAccountId: listing['sellerAccountId']?.toString() ?? '',
      counterpartName: buyerDisplayName,
      counterpartAvatarUrl: buyerAvatarUrl,
      isSellerContext: true,
      canShowPhone: false,
      canMarkDeal: ws.lifecycle.canMarkSoldOrRented,
      listingKind: listing['listingKind']?.toString(),
      currency: listing['currency']?.toString() ?? 'EGP',
      lastMessageText: lastMessageText,
      lastMessageAt: lastMessageAt,
      listing: ConversationListingPreview(
        id: widget.listingId,
        title: listing['title']?.toString() ?? '',
        price: price,
        imageUrl: thumb,
      ),
    );
  }

  void _openDirectChat(
    PropertyWorkspaceEntity ws, {
    required String conversationId,
    required String buyerUserId,
    required String buyerDisplayName,
    String? buyerAvatarUrl,
    String? lastMessageText,
    DateTime? lastMessageAt,
  }) {
    final trimmedId = conversationId.trim();
    if (trimmedId.isEmpty) return;
    final entity = _buildSellerConversationEntity(
      ws,
      conversationId: trimmedId,
      buyerUserId: buyerUserId,
      buyerDisplayName: buyerDisplayName,
      buyerAvatarUrl: buyerAvatarUrl,
      lastMessageText: lastMessageText,
      lastMessageAt: lastMessageAt,
    );
    context.push('${RouteNames.conversations}/$trimmedId', extra: entity);
  }

  Future<void> _showOutreachSheet(
    PropertyWorkspaceEntity ws,
    InterestedFavoriteItem fav,
    bool ar,
    String currency,
  ) async {
    final convId = await FavoriteOutreachBottomSheet.show(
      context,
      favorite: fav,
      currency: currency,
      isArabic: ar,
      onSubmit: ({
        required String message,
        double? offerPrice,
        required String idempotencyKey,
      }) async {
        final repo = ref.read(sellerCenterRepositoryProvider);
        return repo.initiatePropertyOutreach(
          widget.listingId,
          buyerUserId: fav.buyerUserId,
          message: message,
          offerPrice: offerPrice,
          idempotencyKey: idempotencyKey,
        );
      },
    );
    if (convId == null || !mounted) return;
    _refreshAll();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ar ? 'تم إرسال الرسالة وفتح المحادثة' : 'Message sent & chat opened',
        ),
      ),
    );
    if (convId.trim().isNotEmpty) {
      _openDirectChat(
        ws,
        conversationId: convId,
        buyerUserId: fav.buyerUserId,
        buyerDisplayName: fav.buyerDisplayName,
        buyerAvatarUrl: fav.buyerAvatarUrl,
      );
    }
  }

  Future<void> _showCloseDealDialog(
    PropertyWorkspaceEntity ws,
    bool ar,
  ) async {
    final isRent = ws.listing['listingKind'] == 'rent';
    final currency = ws.listing['currency']?.toString() ?? 'EGP';
    final priceCtrl = TextEditingController(
      text: (ws.listing['price'] ?? '').toString(),
    );
    final buyerNameCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    var viaDealOne = true;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: _surface,
          title: Text(
            isRent
                ? (ar ? 'تأكيد إتمام التأجير' : 'Mark as Rented')
                : (ar ? 'تأكيد إتمام البيع' : 'Mark as Sold'),
            style: const TextStyle(color: _textPrimary),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ar
                      ? 'هل تمت الصفقة عبر Deal One أم خارج المنصة؟'
                      : 'Was this deal closed via Deal One or outside the platform?',
                  style: const TextStyle(color: _textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 10),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: true,
                      label: Text(ar ? 'عبر Deal One' : 'Via Deal One'),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text(ar ? 'خارج المنصة' : 'Outside'),
                    ),
                  ],
                  selected: {viaDealOne},
                  onSelectionChanged: (s) =>
                      setModalState(() => viaDealOne = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: _textPrimary),
                  decoration: InputDecoration(
                    labelText: ar
                        ? 'السعر النهائي ($currency)'
                        : 'Final Price ($currency)',
                    labelStyle: const TextStyle(color: _textSecondary),
                    enabledBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: _border),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: buyerNameCtrl,
                  style: const TextStyle(color: _textPrimary),
                  decoration: InputDecoration(
                    labelText: ar
                        ? 'اسم المشتري / المستأجر (اختياري)'
                        : 'Buyer / Tenant Name (optional)',
                    labelStyle: const TextStyle(color: _textSecondary),
                    enabledBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: _border),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  style: const TextStyle(color: _textPrimary),
                  decoration: InputDecoration(
                    labelText: ar ? 'ملاحظات (اختياري)' : 'Notes (optional)',
                    labelStyle: const TextStyle(color: _textSecondary),
                    enabledBorder: const OutlineInputBorder(
                      borderSide: BorderSide(color: _border),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ar ? 'إلغاء' : 'Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: _success),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ar ? 'تأكيد الإتمام' : 'Confirm'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;
    final finalPrice = double.tryParse(priceCtrl.text.trim()) ??
        (ws.listing['price'] as num?)?.toDouble() ??
        0;
    try {
      final repo = ref.read(sellerCenterRepositoryProvider);
      final result = await repo.closePropertyDeal(
        widget.listingId,
        dealType: isRent ? 'rent' : 'sale',
        viaDealOne: viaDealOne,
        finalPrice: finalPrice,
        buyerName: buyerNameCtrl.text.trim(),
        notes: notesCtrl.text.trim(),
      );
      if (!mounted) return;
      _refreshAll();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: _success,
          content: Text(
            ar
                ? 'تم تسجيل الصفقة بنجاح — مرجع المعاملة: ${result.transactionId.substring(0, 8)}'
                : 'Deal recorded — TX: ${result.transactionId.substring(0, 8)}',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: _error,
          content: Text(ErrorPresenter.present(e, isArabic: ar).message),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ar = Directionality.of(context) == TextDirection.rtl;
    final wsAsync = ref.watch(propertyWorkspaceProvider(widget.listingId));
    final bottomSafe = DealOneBottomNavTokens.safeScrollBottomPadding(context);

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        foregroundColor: _textPrimary,
        elevation: 0,
        title: Text(
          ar ? 'مساحة عمل العقار' : 'Property Workspace',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            tooltip: ar ? 'معاينة كمشتري' : 'Preview as Buyer',
            icon: const Icon(Icons.visibility_outlined),
            onPressed: _openBuyerPreview,
          ),
          IconButton(
            tooltip: ar ? 'تحديث' : 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _refreshAll,
          ),
          IconButton(
            tooltip: ar ? 'المزيد' : 'More',
            icon: const Icon(Icons.more_vert_rounded),
            onPressed: () => _showWorkspaceOverflowMenu(ar),
          ),
        ],
      ),
      body: wsAsync.when(
        loading: () => const ListingLoadingWidget(itemCount: 3),
        error: (err, _) => ListingErrorWidget(
          message: ErrorPresenter.present(err, isArabic: ar).message,
          onRetry: _refreshAll,
        ),
        data: (ws) => RefreshIndicator(
          onRefresh: () async => _refreshAll(),
          child: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeaderCard(ws, ar),
                      if (ws.alerts.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        _buildSmartAlerts(ws, ar),
                      ],
                      const SizedBox(height: 12),
                      _buildKpiGrid(ws, ar),
                    ],
                  ),
                ),
              ),
              SliverPersistentHeader(
                pinned: true,
                delegate: _TabBarDelegate(
                  TabBar(
                    controller: _tabController,
                    indicatorColor: _primary,
                    labelColor: _primary,
                    unselectedLabelColor: _textSecondary,
                    tabs: [
                      Tab(
                        text: ar
                            ? 'المهتمون (${ws.tabs.interestedCount})'
                            : 'Interested (${ws.tabs.interestedCount})',
                      ),
                      Tab(
                        text: ar
                            ? 'التعليقات (${ws.tabs.commentsCount + ws.tabs.reviewsCount})'
                            : 'Reviews (${ws.tabs.commentsCount + ws.tabs.reviewsCount})',
                      ),
                      Tab(text: ar ? 'التفاصيل' : 'Details'),
                    ],
                  ),
                ),
              ),
            ],
            body: TabBarView(
              controller: _tabController,
              children: [
                _buildInterestedTab(ws, ar, bottomSafe),
                _buildCommentsAndReviewsTab(ws, ar, bottomSafe),
                _buildDetailsTab(ws, ar, bottomSafe),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: wsAsync.maybeWhen(
        data: (ws) => _buildActionBar(ws, ar),
        orElse: () => null,
      ),
    );
  }

  Widget _buildHeaderCard(PropertyWorkspaceEntity ws, bool ar) {
    final l = ws.listing;
    final thumb = l['thumbnailUrl']?.toString();
    final location = [
      l['districtName'],
      l['cityName'],
      l['governorateName'],
    ].where((e) => e != null && e.toString().trim().isNotEmpty).join(' • ');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 82,
              height: 82,
              child: thumb != null && thumb.isNotEmpty
                  ? AppNetworkImage(imageUrl: thumb, fit: BoxFit.cover)
                  : Container(
                      color: _bg,
                      child: const Icon(
                        Icons.home_work_outlined,
                        color: _textSecondary,
                      ),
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _statusColor(l).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _statusLabel(l, ar),
                        style: TextStyle(
                          color: _statusColor(l),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _secondary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _kindLabel(l['listingKind']?.toString(), ar),
                        style: const TextStyle(
                          color: _secondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  l['title']?.toString() ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${l['price'] ?? 0} ${l['currency'] ?? 'EGP'}',
                  style: const TextStyle(
                    color: _primary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (location.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  ar
                      ? 'نُشر: ${_fmtDate(l['createdAt'])}  •  ينتهي: ${_fmtDate(l['expiresAt'])}'
                      : 'Published: ${_fmtDate(l['createdAt'])}  •  Expires: ${_fmtDate(l['expiresAt'])}',
                  style: const TextStyle(color: _textSecondary, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmartAlerts(PropertyWorkspaceEntity ws, bool ar) {
    return Column(
      children: ws.alerts.take(3).map((alert) {
        final color = alert.severity == 'error'
            ? _error
            : (alert.severity == 'warning' ? _primary : _secondary);
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              final isMediaAlert = alert.actionType == 'media' ||
                  alert.code.toLowerCase().contains('photo') ||
                  alert.code.toLowerCase().contains('media') ||
                  alert.titleAr.contains('صور');
              if (isMediaAlert) {
                _openMedia();
                return;
              }
              switch (alert.actionType) {
                case 'edit':
                  _openEdit();
                  break;
                case 'renew':
                  _runLegacyAction(MyAdAction.renew);
                  break;
                case 'open_inquiries':
                  setState(() => _interestedSubSection = 1);
                  _tabController.animateTo(0);
                  break;
                case 'open_viewings':
                  _openViewings(initialStatus: 'pending');
                  break;
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: color.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Icon(Icons.tips_and_updates_outlined, color: color, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      ar ? alert.titleAr : alert.titleEn,
                      style: const TextStyle(
                        color: _textPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: color, size: 18),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildKpiGrid(PropertyWorkspaceEntity ws, bool ar) {
    final k = ws.kpis;
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 2.15,
      children: [
        _kpiCard(
          icon: Icons.visibility_outlined,
          label: ar ? 'المشاهدات' : 'Views',
          value: '${k.viewsCount}',
          color: _secondary,
          onTap: () => _tabController.animateTo(2),
        ),
        _kpiCard(
          icon: Icons.favorite_border_rounded,
          label: ar ? 'المفضلة' : 'Favorites',
          value: '${k.favoritesCount}',
          color: _error,
          onTap: () {
            setState(() => _interestedSubSection = 0);
            _tabController.animateTo(0);
          },
        ),
        _kpiCard(
          icon: Icons.chat_bubble_outline_rounded,
          label: ar ? 'الاستفسارات' : 'Inquiries',
          value: '${k.inquiriesCount}',
          color: _primary,
          onTap: () {
            setState(() => _interestedSubSection = 1);
            _tabController.animateTo(0);
          },
        ),
        _kpiCard(
          icon: Icons.phone_in_talk_outlined,
          label: ar ? 'كشف الرقم' : 'Contact Reveals',
          value: '${k.contactRevealsCount}',
          color: _success,
          onTap: () {
            setState(() => _interestedSubSection = 2);
            _tabController.animateTo(0);
          },
        ),
      ],
    );
  }

  Widget _kpiCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: _border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      color: _textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _textSecondary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInterestedTab(
    PropertyWorkspaceEntity ws,
    bool ar,
    double bottomSafe,
  ) {
    final interestedAsync =
        ref.watch(propertyInterestedProvider(widget.listingId));
    final currency = ws.listing['currency']?.toString() ?? 'EGP';

    return interestedAsync.when(
      loading: () => const ListingLoadingWidget(itemCount: 3),
      error: (err, _) => ListingErrorWidget(
        message: ErrorPresenter.present(err, isArabic: ar).message,
        onRetry: () =>
            ref.invalidate(propertyInterestedProvider(widget.listingId)),
      ),
      data: (data) => ListView(
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottomSafe + 24),
        children: [
          SegmentedButton<int>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: 0,
                label: Text(
                  ar
                      ? 'المفضلة (${data.favorites.length})'
                      : 'Favorites (${data.favorites.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              ButtonSegment(
                value: 1,
                label: Text(
                  ar
                      ? 'الاستفسارات (${data.inquiries.length})'
                      : 'Inquiries (${data.inquiries.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              ButtonSegment(
                value: 2,
                label: Text(
                  ar
                      ? 'المعاينات (${data.individualBookings.length + data.openHouseBookings.length})'
                      : 'Viewings (${data.individualBookings.length + data.openHouseBookings.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            selected: {_interestedSubSection},
            onSelectionChanged: (s) =>
                setState(() => _interestedSubSection = s.first),
          ),
          const SizedBox(height: 14),
          if (_interestedSubSection == 0)
            ..._buildFavoritesSection(ws, data.favorites, ar, currency),
          if (_interestedSubSection == 1)
            ..._buildInquiriesSection(ws, data.inquiries, ar),
          if (_interestedSubSection == 2)
            ..._buildViewingsSection(
              ws,
              data.individualBookings,
              data.openHouseBookings,
              data.inquiries,
              ar,
            ),
        ],
      ),
    );
  }

  List<Widget> _buildFavoritesSection(
    PropertyWorkspaceEntity ws,
    List<InterestedFavoriteItem> items,
    bool ar,
    String currency,
  ) {
    if (items.isEmpty) {
      return [
        _emptyBox(
          ar ? 'لا يوجد مهتمون في المفضلة بعد' : 'No favorites yet',
          Icons.favorite_border_rounded,
        ),
      ];
    }
    return items.map((fav) {
      void handleTap() {
        if (fav.canInitiateOutreach) {
          _showOutreachSheet(ws, fav, ar, currency);
        } else if (fav.conversationId != null &&
            fav.conversationId!.trim().isNotEmpty) {
          _openDirectChat(
            ws,
            conversationId: fav.conversationId!,
            buyerUserId: fav.buyerUserId,
            buyerDisplayName: fav.buyerDisplayName,
            buyerAvatarUrl: fav.buyerAvatarUrl,
          );
        }
      }

      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: _surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: _border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: Key('favorite_card_${fav.id}'),
            onTap: (fav.canInitiateOutreach ||
                    (fav.conversationId != null &&
                        fav.conversationId!.trim().isNotEmpty))
                ? handleTap
                : null,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: _bg,
                    child: Text(
                      fav.buyerDisplayName.isNotEmpty
                          ? fav.buyerDisplayName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: _primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fav.buyerDisplayName,
                          style: const TextStyle(
                            color: _textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          ar
                              ? 'أضاف للمفضلة: ${_fmtDate(fav.favoritedAt)}'
                              : 'Favorited: ${_fmtDate(fav.favoritedAt)}',
                          style: const TextStyle(
                            color: _textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (fav.canInitiateOutreach)
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: _primary,
                        foregroundColor: _bg,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: handleTap,
                      child: Text(ar ? 'إرسال عرض' : 'Send Offer'),
                    )
                  else if (fav.conversationId != null &&
                      fav.conversationId!.trim().isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: handleTap,
                      icon: const Icon(Icons.chat_bubble_outline, size: 16),
                      label: Text(ar ? 'المحادثة' : 'Chat'),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildInquiriesSection(
    PropertyWorkspaceEntity ws,
    List<InterestedInquiryItem> items,
    bool ar,
  ) {
    if (items.isEmpty) {
      return [
        _emptyBox(
          ar ? 'لا توجد استفسارات بعد' : 'No inquiries yet',
          Icons.chat_bubble_outline_rounded,
        ),
      ];
    }
    return items.map((inq) {
      final unanswered = inq.replyStatus == 'unanswered';
      void openChat() => _openDirectChat(
            ws,
            conversationId: inq.conversationId,
            buyerUserId: inq.buyerUserId,
            buyerDisplayName: inq.buyerDisplayName,
            buyerAvatarUrl: inq.buyerAvatarUrl,
            lastMessageText: inq.lastMessageText,
            lastMessageAt: inq.lastMessageAt,
          );

      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: _surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: unanswered ? _primary.withValues(alpha: 0.6) : _border,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: Key('inquiry_card_${inq.conversationId}'),
            onTap: openChat,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: _bg,
                    child: Text(
                      inq.buyerDisplayName.isNotEmpty
                          ? inq.buyerDisplayName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: _primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                inq.buyerDisplayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: _textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: (unanswered ? _primary : _success)
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                unanswered
                                    ? (ar ? 'بانتظار الرد' : 'Unanswered')
                                    : (ar ? 'تم الرد' : 'Replied'),
                                style: TextStyle(
                                  color: unanswered ? _primary : _success,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          inq.lastMessageText,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _textSecondary,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _fmtDate(inq.lastMessageAt),
                          style: const TextStyle(
                            color: _textSecondary,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    key: Key('inquiry_chat_icon_${inq.conversationId}'),
                    tooltip: ar ? 'فتح المحادثة' : 'Open Chat',
                    icon: const Icon(
                      Icons.chat_bubble_outline,
                      color: _secondary,
                    ),
                    onPressed: openChat,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildViewingsSection(
    PropertyWorkspaceEntity ws,
    List<InterestedViewingItem> individual,
    List<InterestedViewingItem> openHouse,
    List<InterestedInquiryItem> inquiries,
    bool ar,
  ) {
    if (individual.isEmpty && openHouse.isEmpty) {
      return [
        _emptyBox(
          ar ? 'لا توجد حجوزات معاينة بعد' : 'No viewing bookings yet',
          Icons.event_outlined,
        ),
      ];
    }
    return [
      if (individual.isNotEmpty) ...[
        Text(
          ar ? 'معاينات فردية' : 'Individual Bookings',
          style: const TextStyle(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        ...individual.map((v) => _viewingCard(ws, v, inquiries, ar)),
      ],
      if (openHouse.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text(
          ar ? 'معاينات جماعية (Open House)' : 'Open House Viewings',
          style: const TextStyle(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        ...openHouse.map((v) => _viewingCard(ws, v, inquiries, ar)),
      ],
    ];
  }

  Widget _viewingCard(
    PropertyWorkspaceEntity ws,
    InterestedViewingItem v,
    List<InterestedInquiryItem> inquiries,
    bool ar,
  ) {
    InterestedInquiryItem? existingInquiry;
    for (final inq in inquiries) {
      if (inq.buyerUserId == v.buyerUserId &&
          inq.conversationId.trim().isNotEmpty) {
        existingInquiry = inq;
        break;
      }
    }

    Future<void> updateViewingStatus(
      String nextStatus,
      String successMessage,
    ) async {
      await ref
          .read(sellerBookingsProvider.notifier)
          .updateBookingStatus(v.id, nextStatus);
      _refreshAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(successMessage)),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: _surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: _border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('viewing_card_${v.id}'),
          onTap: () => ViewingActionBottomSheet.show(
            context,
            viewing: v,
            isArabic: ar,
            formattedDate: _fmtDate(v.scheduledAt),
            onAccept: v.type == 'individual'
                ? () => updateViewingStatus(
                      'confirmed',
                      ar ? 'تم قبول طلب المعاينة' : 'Viewing request accepted',
                    )
                : null,
            onReject: v.type == 'individual'
                ? () => updateViewingStatus(
                      'rejected',
                      ar ? 'تم رفض طلب المعاينة' : 'Viewing request rejected',
                    )
                : null,
            onSuggestAnotherTime: () {
              context.push('/seller-center/listings/${widget.listingId}/viewings');
            },
            onOpenChat: () {
              if (existingInquiry != null) {
                _openDirectChat(
                  ws,
                  conversationId: existingInquiry.conversationId,
                  buyerUserId: v.buyerUserId,
                  buyerDisplayName: v.buyerDisplayName,
                  buyerAvatarUrl: v.buyerAvatarUrl,
                  lastMessageText: existingInquiry.lastMessageText,
                  lastMessageAt: existingInquiry.lastMessageAt,
                );
              } else {
                context.push(RouteNames.conversations);
              }
            },
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(Icons.event_available_rounded, color: _secondary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        v.buyerDisplayName,
                        style: const TextStyle(
                          color: _textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_fmtDate(v.scheduledAt)}  •  ${v.status}',
                        style: const TextStyle(
                          color: _textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      if (v.rejectionReason != null &&
                          v.rejectionReason!.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            v.rejectionReason!,
                            style: const TextStyle(
                              color: _error,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: _textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCommentsAndReviewsTab(
    PropertyWorkspaceEntity ws,
    bool ar,
    double bottomSafe,
  ) {
    final commentsAsync = ref.watch(listingCommentsProvider(widget.listingId));
    final reviewsAsync = ref.watch(listingReviewsProvider(widget.listingId));

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 14, 16, bottomSafe + 24),
      children: [
        Text(
          ar ? 'التعليقات والأسئلة' : 'Comments & Q&A',
          style: const TextStyle(
            color: _textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        commentsAsync.when(
          loading: () => const ListingLoadingWidget(itemCount: 2),
          error: (e, _) => ListingErrorWidget(
            message: ErrorPresenter.present(e, isArabic: ar).message,
            onRetry: () =>
                ref.invalidate(listingCommentsProvider(widget.listingId)),
          ),
          data: (page) {
            if (page.items.isEmpty) {
              return _emptyBox(
                ar ? 'لا توجد تعليقات على هذا العقار بعد' : 'No comments yet',
                Icons.chat_bubble_outline_rounded,
              );
            }
            return Column(
              children: page.items.map((c) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: c.isPinned
                          ? _primary.withValues(alpha: 0.6)
                          : _border,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              c.authorDisplayName,
                              style: const TextStyle(
                                color: _textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (c.isPinned)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _primary.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                ar ? 'مثبت' : 'Pinned',
                                style: const TextStyle(
                                  color: _primary,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          IconButton(
                            tooltip: c.isPinned
                                ? (ar ? 'إلغاء التثبيت' : 'Unpin')
                                : (ar ? 'تثبيت' : 'Pin'),
                            icon: Icon(
                              c.isPinned
                                  ? Icons.push_pin_rounded
                                  : Icons.push_pin_outlined,
                              color: c.isPinned ? _primary : _textSecondary,
                              size: 18,
                            ),
                            onPressed: () async {
                              await ref
                                  .read(listingFeedbackActionsProvider)
                                  .pinComment(
                                    widget.listingId,
                                    c.id,
                                    !c.isPinned,
                                  );
                            },
                          ),
                        ],
                      ),
                      Text(
                        c.body,
                        style: const TextStyle(
                          color: _textPrimary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _fmtDate(c.createdAt),
                            style: const TextStyle(
                              color: _textSecondary,
                              fontSize: 11,
                            ),
                          ),
                          TextButton(
                            onPressed: () => _showSellerReplyDialog(c.id, ar),
                            child: Text(ar ? 'رد البائع' : 'Seller Reply'),
                          ),
                        ],
                      ),
                      for (final r in c.replies)
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: _bg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: _border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.isSellerReply
                                    ? (ar ? 'رد البائع' : 'Seller Reply')
                                    : r.authorDisplayName,
                                style: const TextStyle(
                                  color: _primary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                r.body,
                                style: const TextStyle(
                                  color: _textPrimary,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 18),
        Text(
          ar ? 'التقييمات الموثقة' : 'Verified Reviews',
          style: const TextStyle(
            color: _textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        reviewsAsync.when(
          loading: () => const ListingLoadingWidget(itemCount: 2),
          error: (e, _) => ListingErrorWidget(
            message: ErrorPresenter.present(e, isArabic: ar).message,
            onRetry: () =>
                ref.invalidate(listingReviewsProvider(widget.listingId)),
          ),
          data: (page) {
            if (page.items.isEmpty) {
              return _emptyBox(
                ar
                    ? 'لا توجد تقييمات موثقة بعد — تظهر التقييمات فقط بعد معاينة مكتملة أو صفقة موثقة.'
                    : 'No verified reviews yet — reviews require a completed viewing or verified deal.',
                Icons.verified_user_outlined,
              );
            }
            return Column(
              children: [
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _border),
                  ),
                  child: Row(
                    children: [
                      Text(
                        page.summary.averageRating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: _primary,
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          ar
                              ? '${page.summary.totalReviews} تقييم موثق'
                              : '${page.summary.totalReviews} verified reviews',
                          style: const TextStyle(color: _textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
                ...page.items.map(
                  (r) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              r.reviewerDisplayName,
                              style: const TextStyle(
                                color: _textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '★ ${r.rating}/5',
                              style: const TextStyle(
                                color: _primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        if (r.comment != null && r.comment!.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            r.comment!,
                            style: const TextStyle(color: _textPrimary),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  Future<void> _showSellerReplyDialog(String commentId, bool ar) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _surface,
        title: Text(
          ar ? 'إضافة رد البائع' : 'Add Seller Reply',
          style: const TextStyle(color: _textPrimary),
        ),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          style: const TextStyle(color: _textPrimary),
          decoration: InputDecoration(
            hintText: ar ? 'اكتب ردك هنا...' : 'Write your reply...',
            hintStyle: const TextStyle(color: _textSecondary),
            enabledBorder: const OutlineInputBorder(
              borderSide: BorderSide(color: _border),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ar ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _primary),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ar ? 'إرسال' : 'Send'),
          ),
        ],
      ),
    );
    if (ok != true || ctrl.text.trim().length < 2 || !mounted) return;
    await ref
        .read(listingFeedbackActionsProvider)
        .replyToComment(widget.listingId, commentId, ctrl.text.trim());
  }

  Widget _buildDetailsTab(
    PropertyWorkspaceEntity ws,
    bool ar,
    double bottomSafe,
  ) {
    final l = ws.listing;
    final attrs = Map<String, dynamic>.from(l['attributes'] as Map? ?? {});
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottomSafe + 24),
      children: [
        _detailCard(
          ar ? 'نسبة اكتمال البيانات' : 'Data Completeness',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${ws.kpis.completenessScore}%',
                    style: const TextStyle(
                      color: _primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _openEdit,
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(ar ? 'تعديل العقار' : 'Edit Property'),
                  ),
                ],
              ),
              LinearProgressIndicator(
                value: ws.kpis.completenessScore / 100.0,
                backgroundColor: _border,
                color: _primary,
              ),
            ],
          ),
        ),
        if ((l['description']?.toString() ?? '').trim().isNotEmpty)
          _detailCard(
            ar ? 'الوصف' : 'Description',
            child: Text(
              l['description'].toString(),
              style: const TextStyle(color: _textPrimary, height: 1.5),
            ),
          ),
        if (attrs.isNotEmpty)
          _detailCard(
            ar ? 'المواصفات والمميزات' : 'Specifications',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: attrs.entries.map((e) {
                return Chip(
                  backgroundColor: _bg,
                  side: const BorderSide(color: _border),
                  label: Text(
                    '${e.key}: ${e.value}',
                    style: const TextStyle(color: _textPrimary, fontSize: 12),
                  ),
                );
              }).toList(),
            ),
          ),
        _detailCard(
          ar ? 'التواريخ' : 'Dates',
          child: Column(
            children: [
              _kvRow(ar ? 'تاريخ الإنشاء' : 'Created', _fmtDate(l['createdAt'])),
              _kvRow(ar ? 'آخر تحديث' : 'Updated', _fmtDate(l['updatedAt'])),
              _kvRow(ar ? 'تاريخ الانتهاء' : 'Expires', _fmtDate(l['expiresAt'])),
            ],
          ),
        ),
      ],
    );
  }

  Widget _detailCard(String title, {required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _textSecondary,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  Widget _kvRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(color: _textSecondary, fontSize: 13)),
          Text(
            v,
            style: const TextStyle(
              color: _textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyBox(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        children: [
          Icon(icon, color: _textSecondary, size: 34),
          const SizedBox(height: 10),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: _textSecondary, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBar(PropertyWorkspaceEntity ws, bool ar) {
    final isRent = ws.listing['listingKind'] == 'rent';
    return Container(
      color: _surface,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (ws.lifecycle.canEdit)
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _primary,
                    foregroundColor: _bg,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: _openEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(ar ? 'تعديل العقار' : 'Edit Property'),
                ),
              ),
            if (ws.lifecycle.canEdit && ws.lifecycle.canMarkSoldOrRented)
              const SizedBox(width: 10),
            if (ws.lifecycle.canMarkSoldOrRented)
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _success,
                    side: const BorderSide(color: _success),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () => _showCloseDealDialog(ws, ar),
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(
                    isRent
                        ? (ar ? 'تم التأجير' : 'Mark Rented')
                        : (ar ? 'تم البيع' : 'Mark Sold'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  _TabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: const Color(0xFF111315),
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) => false;
}
