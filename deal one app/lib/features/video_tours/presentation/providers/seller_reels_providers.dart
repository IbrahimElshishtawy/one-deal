import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/video_tours/data/datasources/seller_reels_remote_datasource.dart';
import 'package:market_space/features/video_tours/presentation/pages/seller_reels_dashboard_page.dart';

final sellerReelsRemoteDataSourceProvider =
    Provider<SellerReelsRemoteDataSource>(
      (ref) => SellerReelsRemoteDataSource(
        apiClient: ref.watch(apiClientProvider),
      ),
    );

/// Stateful Riverpod container that connects [SellerReelsDashboardPage] to the
/// real `/api/v1/seller/reels` backend endpoints with proper error mapping.
class SellerReelsDashboardContainer extends ConsumerStatefulWidget {
  const SellerReelsDashboardContainer({
    super.key,
    this.initialSectionSlug,
    this.initialStatus,
  });

  final String? initialSectionSlug;
  final String? initialStatus;

  @override
  ConsumerState<SellerReelsDashboardContainer> createState() =>
      _SellerReelsDashboardContainerState();
}

class _SellerReelsDashboardContainerState
    extends ConsumerState<SellerReelsDashboardContainer> {
  List<SellerReelSummary> _reels = const [];
  bool _isLoading = true;
  String? _errorMessage;
  String? _selectedStatus;

  @override
  void initState() {
    super.initState();
    _selectedStatus = widget.initialStatus;
    _load();
  }

  String _mapError(Object error) {
    if (error is DioException) {
      final code = error.response?.statusCode;
      if (code == 401) return 'يرجى تسجيل الدخول للمتابعة.';
      if (code == 403) return 'ليس لديك صلاحية للوصول إلى إدارة الريلز.';
      if (code == 404) return 'الخدمة غير متاحة حالياً.';
      if (code != null && code >= 500) {
        return 'حدث خطأ في الخادم. يرجى المحاولة لاحقاً.';
      }
    }
    return 'تعذّر تحميل فيديوهات الريلز. يرجى المحاولة مرة أخرى.';
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final items = await ref
          .read(sellerReelsRemoteDataSourceProvider)
          .listSellerReels(
            sectionSlug: widget.initialSectionSlug,
            moderationStatus: _selectedStatus,
          );
      if (!mounted) return;
      setState(() {
        _reels = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _mapError(e);
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteReel(String reelId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: const Color(0xFF181822),
          title: const Text('حذف الريل'),
          content: const Text(
            'هل أنت متأكد من حذف هذا الفيديو؟ لا يمكن التراجع عن هذا الإجراء.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.redAccent,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(sellerReelsRemoteDataSourceProvider).deleteReel(reelId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم حذف الريل بنجاح.')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_mapError(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SellerReelsDashboardPage(
      reels: _reels,
      isLoading: _isLoading,
      errorMessage: _errorMessage,
      selectedStatus: _selectedStatus,
      onRefresh: _load,
      onDeleteReel: _deleteReel,
      onCreateReel: () async {
        final slug = widget.initialSectionSlug;
        final uri = slug != null && slug.isNotEmpty
            ? '/seller/reels/create?sectionSlug=$slug'
            : '/seller/reels/create';
        final created = await context.push<bool>(uri);
        if (created == true) {
          await _load();
        }
      },
      onStatusChanged: (status) {
        setState(() => _selectedStatus = status);
        _load();
      },
    );
  }
}
