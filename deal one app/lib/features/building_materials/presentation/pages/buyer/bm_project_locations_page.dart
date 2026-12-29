import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/building_materials/application/providers/bm_buyer_providers.dart';
import 'package:market_space/features/building_materials/domain/entities/bm_buyer_entities.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';

/// Page 2/23 — Project Locations Page (Full CRUD persisted to Backend `/users/me/settings`)
class BuildingMaterialsProjectLocationsPage extends ConsumerStatefulWidget {
  const BuildingMaterialsProjectLocationsPage({super.key});

  @override
  ConsumerState<BuildingMaterialsProjectLocationsPage> createState() =>
      _BuildingMaterialsProjectLocationsPageState();
}

class _BuildingMaterialsProjectLocationsPageState
    extends ConsumerState<BuildingMaterialsProjectLocationsPage> {
  String _query = '';

  Future<void> _openEditor({BmProjectLocation? existing}) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final govCtrl = TextEditingController(
      text: existing?.governorate ?? 'القاهرة',
    );
    final cityCtrl = TextEditingController(text: existing?.city ?? '');
    final addrCtrl = TextEditingController(text: existing?.address ?? '');
    final contactCtrl = TextEditingController(
      text: existing?.contactName ?? '',
    );
    final phoneCtrl = TextEditingController(text: existing?.contactPhone ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    var isDefault = existing?.isDefault ?? false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: MaterialsDarkTokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.viewInsetsOf(ctx).bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    existing == null
                        ? 'إضافة موقع مشروع جديد'
                        : 'تعديل موقع المشروع',
                    style: const TextStyle(
                      color: MaterialsDarkTokens.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _field(titleCtrl, 'اسم الموقع / المشروع *'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _field(govCtrl, 'المحافظة *')),
                      const SizedBox(width: 10),
                      Expanded(child: _field(cityCtrl, 'المدينة / الحي *')),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _field(addrCtrl, 'العنوان التفصيلي *'),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _field(contactCtrl, 'مسؤول الاستلام')),
                      const SizedBox(width: 10),
                      Expanded(child: _field(phoneCtrl, 'رقم الهاتف')),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _field(notesCtrl, 'ملاحظات التوصيل (اختياري)'),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: MaterialsDarkTokens.amber,
                    title: const Text(
                      'تعيين كموقع افتراضي للتوريد',
                      style: TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontSize: 13.5,
                      ),
                    ),
                    value: isDefault,
                    onChanged: (v) => setSheetState(() => isDefault = v),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: MaterialsDarkTokens.amber,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () {
                      if (titleCtrl.text.trim().isEmpty ||
                          addrCtrl.text.trim().isEmpty) {
                        return;
                      }
                      Navigator.of(ctx).pop(true);
                    },
                    child: const Text(
                      'حفظ الموقع',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (saved == true && mounted) {
      final loc = BmProjectLocation(
        id: existing?.id ?? 'loc_${DateTime.now().millisecondsSinceEpoch}',
        title: titleCtrl.text.trim(),
        governorate: govCtrl.text.trim(),
        city: cityCtrl.text.trim(),
        address: addrCtrl.text.trim(),
        contactName: contactCtrl.text.trim(),
        contactPhone: phoneCtrl.text.trim(),
        notes: notesCtrl.text.trim(),
        isDefault: isDefault,
      );
      try {
        await ref.read(bmProjectLocationsProvider.notifier).upsert(loc);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('تعذر حفظ الموقع. تحقق من الاتصال.')),
          );
        }
      }
    }
  }

  Widget _field(TextEditingController ctrl, String label) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(color: MaterialsDarkTokens.textPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: MaterialsDarkTokens.textSecondary,
          fontSize: 12.5,
        ),
        filled: true,
        fillColor: MaterialsDarkTokens.canvas,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asyncLocations = ref.watch(bmProjectLocationsProvider);

    return BmBuyerPageScaffold(
      title: 'عناوين مواقع المشاريع',
      subtitle: 'إدارة مواقع التوريد والاستلام الخاصة بمشاريعك',
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: MaterialsDarkTokens.amber,
        foregroundColor: Colors.black,
        onPressed: () => _openEditor(),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text(
          'إضافة موقع',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: BmSearchBar(
              hintText: 'ابحث باسم المشروع أو المدينة...',
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Expanded(
            child: asyncLocations.when(
              loading: () => const BmLoadingView(),
              error: (_, _) => BmErrorState(
                message: 'تعذر تحميل مواقع المشاريع.',
                onRetry: () =>
                    ref.read(bmProjectLocationsProvider.notifier).refresh(),
              ),
              data: (locations) {
                final filtered = _query.isEmpty
                    ? locations
                    : locations
                          .where(
                            (l) =>
                                l.title.contains(_query) ||
                                l.city.contains(_query) ||
                                l.governorate.contains(_query) ||
                                l.address.contains(_query),
                          )
                          .toList();
                if (filtered.isEmpty) {
                  return BmEmptyState(
                    icon: Icons.location_off_outlined,
                    title: 'لا توجد مواقع مشاريع مضافة',
                    subtitle:
                        'أضف عناوين مواقع مشاريعك لتسريع طلبات التسعير والتوريد.',
                    actionLabel: 'إضافة أول موقع',
                    onAction: () => _openEditor(),
                  );
                }
                return RefreshIndicator(
                  color: MaterialsDarkTokens.amber,
                  onRefresh: () =>
                      ref.read(bmProjectLocationsProvider.notifier).refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final loc = filtered[idx];
                      return BmSurfaceCard(
                        onTap: () => _openEditor(existing: loc),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_rounded,
                                  color: MaterialsDarkTokens.amber,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    loc.title,
                                    style: const TextStyle(
                                      color: MaterialsDarkTokens.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14.5,
                                    ),
                                  ),
                                ),
                                if (loc.isDefault)
                                  const BmStatusBadge(
                                    label: 'افتراضي',
                                    color: MaterialsDarkTokens.amber,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${loc.governorate} - ${loc.city} • ${loc.address}',
                              style: const TextStyle(
                                color: MaterialsDarkTokens.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                            if (loc.contactName.isNotEmpty ||
                                loc.contactPhone.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                'مسؤول الاستلام: ${loc.contactName} ${loc.contactPhone}',
                                style: const TextStyle(
                                  color: MaterialsDarkTokens.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () => _openEditor(existing: loc),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('تعديل'),
                                ),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    foregroundColor: Colors.redAccent,
                                  ),
                                  onPressed: () async {
                                    final ok = await showBmConfirmDialog(
                                      context,
                                      title: 'حذف الموقع',
                                      message:
                                          'هل أنت متأكد من حذف موقع "${loc.title}"؟',
                                      confirmLabel: 'حذف',
                                      isDestructive: true,
                                    );
                                    if (ok) {
                                      await ref
                                          .read(
                                            bmProjectLocationsProvider.notifier,
                                          )
                                          .remove(loc.id);
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 16,
                                  ),
                                  label: const Text('حذف'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
