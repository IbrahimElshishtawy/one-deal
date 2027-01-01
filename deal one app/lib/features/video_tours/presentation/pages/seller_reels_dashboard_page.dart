import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/video_tours/data/datasources/seller_reels_remote_datasource.dart';
import 'package:market_space/features/video_tours/presentation/widgets/reel_media_states.dart';

/// Premium Dark RTL Seller Reels Dashboard wired to real Backend data.
class SellerReelsDashboardPage extends StatelessWidget {
  const SellerReelsDashboardPage({
    super.key,
    required this.reels,
    required this.isLoading,
    required this.onRefresh,
    this.errorMessage,
    this.onDeleteReel,
    this.onCreateReel,
    this.onOpenAnalytics,
    this.selectedStatus,
    this.onStatusChanged,
  });

  final List<SellerReelSummary> reels;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function() onRefresh;
  final ValueChanged<String>? onDeleteReel;
  final VoidCallback? onCreateReel;
  final VoidCallback? onOpenAnalytics;
  final String? selectedStatus;
  final ValueChanged<String?>? onStatusChanged;

  static const _statuses = <String?, String>{
    null: 'الكل',
    'APPROVED': 'منشور',
    'PENDING_REVIEW': 'قيد المراجعة',
    'REJECTED': 'مرفوض',
    'DRAFT': 'مسودة',
  };

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D0D12),
        appBar: AppBar(
          backgroundColor: const Color(0xFF14141A),
          title: const Text('إدارة الريلز'),
          actions: [
            if (onOpenAnalytics != null)
              IconButton(
                tooltip: 'تحليلات الريلز',
                onPressed: onOpenAnalytics,
                icon: const Icon(Icons.analytics_outlined),
              ),
            if (onCreateReel != null)
              IconButton(
                tooltip: 'إنشاء ريل',
                onPressed: onCreateReel,
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
          ],
        ),
        body: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: _statuses.entries.map((entry) {
                  final isSelected = selectedStatus == entry.key;
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(entry.value),
                      selected: isSelected,
                      onSelected: (_) => onStatusChanged?.call(entry.key),
                    ),
                  );
                }).toList(growable: false),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: onRefresh,
                child: _buildBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(child: ReelBufferingIndicator());
    }
    if (errorMessage != null && errorMessage!.isNotEmpty) {
      return ReelPlaybackError(
        message: errorMessage!,
        onRetry: onRefresh,
      );
    }
    if (reels.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 120),
          Icon(Icons.video_library_outlined, color: Colors.white38, size: 56),
          SizedBox(height: 12),
          Center(
            child: Text(
              'لا توجد فيديوهات ريلز حتى الآن',
              style: TextStyle(color: Colors.white70, fontSize: 15),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: reels.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, index) {
        final reel = reels[index];
        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: const Color(0xFF181822),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 64,
                  height: 88,
                  child: ReelPoster(thumbnailUrl: reel.thumbnailUrl),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reel.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${reel.sectionSlug} • ${reel.moderationStatus}',
                      style: const TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'مشاهدات: ${reel.viewsCount}  •  إعجابات: ${reel.likesCount}',
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (onDeleteReel != null)
                IconButton(
                  tooltip: 'حذف',
                  onPressed: () => onDeleteReel!(reel.id),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.redAccent,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
