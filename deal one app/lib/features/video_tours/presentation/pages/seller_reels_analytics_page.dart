import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/video_tours/data/datasources/seller_reels_remote_datasource.dart';
import 'package:market_space/features/video_tours/presentation/widgets/reel_media_states.dart';

/// Premium Dark RTL Seller Reels Analytics Dashboard wired to real Backend aggregations.
class SellerReelsAnalyticsPage extends StatelessWidget {
  const SellerReelsAnalyticsPage({
    super.key,
    required this.analytics,
    required this.isLoading,
    required this.selectedPeriodDays,
    required this.onPeriodChanged,
    required this.onRefresh,
    this.errorMessage,
  });

  final SellerReelsAnalytics? analytics;
  final bool isLoading;
  final int selectedPeriodDays;
  final ValueChanged<int> onPeriodChanged;
  final Future<void> Function() onRefresh;
  final String? errorMessage;

  static const _periods = <int, String>{
    7: '7 أيام',
    30: '30 يوم',
    90: '90 يوم',
  };

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0D0D12),
        appBar: AppBar(
          backgroundColor: const Color(0xFF14141A),
          title: const Text('تحليلات الريلز'),
        ),
        body: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: _periods.entries.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: ChoiceChip(
                      label: Text(entry.value),
                      selected: selectedPeriodDays == entry.key,
                      onSelected: (_) => onPeriodChanged(entry.key),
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
      return ReelPlaybackError(message: errorMessage!, onRetry: onRefresh);
    }
    final data = analytics;
    if (data == null || data.totalReels == 0) {
      return ListView(
        children: const [
          SizedBox(height: 120),
          Icon(Icons.analytics_outlined, color: Colors.white38, size: 56),
          SizedBox(height: 12),
          Center(
            child: Text(
              'لا توجد بيانات تحليلات بعد',
              style: TextStyle(color: Colors.white70, fontSize: 15),
            ),
          ),
        ],
      );
    }

    final avgSeconds = (data.avgWatchDurationMs / 1000).toStringAsFixed(1);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _MetricCard(label: 'المشاهدات', value: '${data.views}'),
            _MetricCard(label: 'المشاهدات الفريدة', value: '${data.uniqueViews}'),
            _MetricCard(label: 'الإعجابات', value: '${data.likes}'),
            _MetricCard(label: 'الحفظ', value: '${data.saves}'),
            _MetricCard(label: 'المشاركات', value: '${data.shares}'),
            _MetricCard(label: 'التعليقات', value: '${data.comments}'),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF181822),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'مؤشرات التفاعل',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              _StatRow(
                label: 'معدل التفاعل (التفاعلات / المشاهدات)',
                value: '${data.engagementRatePct.toStringAsFixed(2)}%',
              ),
              const SizedBox(height: 8),
              _StatRow(
                label: 'متوسط مدة المشاهدة',
                value: '$avgSeconds ثانية',
              ),
              const SizedBox(height: 8),
              _StatRow(
                label: 'معدل إكمال الفيديو (مكتمل / جلسات المشاهدة)',
                value: '${data.completionRatePct.toStringAsFixed(2)}%',
              ),
              const SizedBox(height: 8),
              _StatRow(
                label: 'إجمالي / منشور / مراجعة / مرفوض',
                value:
                    '${data.totalReels} / ${data.publishedReels} / ${data.pendingReviewReels} / ${data.rejectedReels}',
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'أفضل الريلز أداءً',
          style: TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        if (data.topReels.isEmpty)
          const Text(
            'لا توجد فيديوهات مسجلة في هذه الفترة',
            style: TextStyle(color: Colors.white54, fontSize: 13),
          )
        else
          ...data.topReels.map(
            (reel) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF181822),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 56,
                      height: 76,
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
                        const SizedBox(height: 4),
                        Text(
                          'مشاهدات: ${reel.viewsCount} • إعجابات: ${reel.likesCount}',
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'معدل التفاعل: ${reel.engagementRatePct.toStringAsFixed(2)}%',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF181822),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(color: Colors.white60, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12.5),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
