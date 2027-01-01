import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/fashion_accessories/presentation/providers/fashion_workspace_providers.dart';
import 'package:market_space/features/fashion_accessories/presentation/theme/fashion_dark_tokens.dart';

/// My Sizes & Fashion Preferences ("مقاساتي وتفضيلاتي").
/// Supports Men/Women/Kids/Shoes/Rings/Accessories across EU/UK/US/INTL
/// with brand-specific overrides and personalization toggle.
class MySizesAndPreferencesPage extends ConsumerWidget {
  final int initialTab;

  const MySizesAndPreferencesPage({super.key, this.initialTab = 0});

  Future<void> _showAddSizeSheet(BuildContext context, WidgetRef ref) async {
    String category = 'MEN_CLOTHING';
    String system = 'EU';
    final sizeCtrl = TextEditingController();
    final brandCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: FashionDarkTokens.surface,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'إضافة مقاس شخصي',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                dropdownColor: FashionDarkTokens.surfaceElevated,
                items: const [
                  DropdownMenuItem(
                    value: 'MEN_CLOTHING',
                    child: Text('ملابس رجالي'),
                  ),
                  DropdownMenuItem(
                    value: 'WOMEN_CLOTHING',
                    child: Text('ملابس حريمي'),
                  ),
                  DropdownMenuItem(
                    value: 'KIDS_CLOTHING',
                    child: Text('ملابس أطفال'),
                  ),
                  DropdownMenuItem(value: 'SHOES', child: Text('أحذية')),
                  DropdownMenuItem(value: 'RINGS', child: Text('خواتم')),
                  DropdownMenuItem(
                    value: 'ACCESSORIES',
                    child: Text('إكسسوارات'),
                  ),
                ],
                onChanged: (v) =>
                    setState(() => category = v ?? 'MEN_CLOTHING'),
                decoration: const InputDecoration(labelText: 'الفئة'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: system,
                dropdownColor: FashionDarkTokens.surfaceElevated,
                items: const [
                  DropdownMenuItem(value: 'EU', child: Text('EU')),
                  DropdownMenuItem(value: 'UK', child: Text('UK')),
                  DropdownMenuItem(value: 'US', child: Text('US')),
                  DropdownMenuItem(
                    value: 'INTL',
                    child: Text('International (S/M/L/XL)'),
                  ),
                ],
                onChanged: (v) => setState(() => system = v ?? 'EU'),
                decoration: const InputDecoration(labelText: 'نظام المقاس'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: sizeCtrl,
                decoration: const InputDecoration(
                  labelText: 'المقاس (مثال: 42 أو L)',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: brandCtrl,
                decoration: const InputDecoration(
                  labelText: 'العلامة التجارية (اختياري)',
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () async {
                  if (sizeCtrl.text.trim().isEmpty) return;
                  await ref
                      .read(fashionWorkspaceDataSourceProvider)
                      .addSizeProfile({
                        'category': category,
                        'sizeSystem': system,
                        'sizeValue': sizeCtrl.text.trim(),
                        if (brandCtrl.text.trim().isNotEmpty)
                          'brandName': brandCtrl.text.trim(),
                      });
                  ref.invalidate(fashionMySizesProvider);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text('حفظ المقاس'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncSizes = ref.watch(fashionMySizesProvider);
    final asyncPrefs = ref.watch(fashionPreferencesProvider);

    return DefaultTabController(
      length: 2,
      initialIndex: initialTab.clamp(0, 1).toInt(),
      child: Scaffold(
        backgroundColor: FashionDarkTokens.canvas,
        appBar: AppBar(
          title: const Text('مقاساتي وتفضيلاتي'),
          backgroundColor: FashionDarkTokens.surface,
          actions: [
            IconButton(
              icon: const Icon(Icons.add_circle_outline_rounded),
              tooltip: 'إضافة مقاس',
              onPressed: () => _showAddSizeSheet(context, ref),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'مقاساتي الشخصية'),
              Tab(text: 'تفضيلات الأزياء'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            asyncSizes.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Center(
                child: FilledButton(
                  onPressed: () => ref.invalidate(fashionMySizesProvider),
                  child: const Text('إعادة المحاولة'),
                ),
              ),
              data: (sizes) {
                if (sizes.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.straighten_rounded,
                          size: 56,
                          color: FashionDarkTokens.amber,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'لم تقم بحفظ مقاساتك الشخصية بعد',
                          style: TextStyle(color: Colors.white),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => _showAddSizeSheet(context, ref),
                          icon: const Icon(Icons.add),
                          label: const Text('إضافة مقاس'),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: sizes.length,
                  itemBuilder: (_, i) {
                    final s = sizes[i];
                    return Card(
                      color: FashionDarkTokens.surface,
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(
                          Icons.straighten,
                          color: FashionDarkTokens.amber,
                        ),
                        title: Text(
                          '${s['category']} — ${s['sizeValue']} (${s['sizeSystem']})',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: s['brandName'] != null
                            ? Text(
                                'العلامة: ${s['brandName']}',
                                style: const TextStyle(
                                  color: Colors.white60,
                                  fontSize: 12,
                                ),
                              )
                            : null,
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                          onPressed: () async {
                            await ref
                                .read(fashionWorkspaceDataSourceProvider)
                                .deleteSizeProfile('${s['id']}');
                            ref.invalidate(fashionMySizesProvider);
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            asyncPrefs.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => const Center(
                child: Text(
                  'تعذر تحميل التفضيلات',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
              data: (prefs) {
                final enabled = prefs['useForPersonalization'] == true;
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    SwitchListTile(
                      value: enabled,
                      activeThumbColor: FashionDarkTokens.amber,
                      title: const Text(
                        'استخدام المقاسات والتفضيلات لتحسين التوصيات',
                        style: TextStyle(color: Colors.white),
                      ),
                      onChanged: (val) async {
                        await ref
                            .read(fashionWorkspaceDataSourceProvider)
                            .updatePreferences({'useForPersonalization': val});
                        ref.invalidate(fashionPreferencesProvider);
                      },
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
