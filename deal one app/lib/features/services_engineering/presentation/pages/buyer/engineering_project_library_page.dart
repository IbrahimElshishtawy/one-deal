import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/features/services_engineering/application/providers/engineering_buyer_providers.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Engineering Project Library Screen (Phase 5).
///
/// Supports direct deep-link via `projectId` or project picker when opened
/// from the Buyer Drawer. Lists categorized, versioned, permission-scoped files.
class EngineeringProjectLibraryPage extends ConsumerStatefulWidget {
  final String? initialProjectId;

  const EngineeringProjectLibraryPage({
    super.key,
    this.initialProjectId,
  });

  @override
  ConsumerState<EngineeringProjectLibraryPage> createState() =>
      _EngineeringProjectLibraryPageState();
}

class _EngineeringProjectLibraryPageState
    extends ConsumerState<EngineeringProjectLibraryPage> {
  String? _selectedProjectId;
  String _selectedCategory = 'ALL';

  static const _categories = <(String, String, String)>[
    ('ALL', 'الكل', 'All'),
    ('ARCHITECTURAL', 'معماري', 'Architectural'),
    ('STRUCTURAL', 'إنشائي', 'Structural'),
    ('ELECTRICAL', 'كهرباء', 'Electrical'),
    ('MECHANICAL', 'ميكانيكا', 'Mechanical'),
    ('CAD', 'ملفات CAD', 'CAD'),
    ('PDF', 'ملفات PDF', 'PDF'),
    ('SITE_PHOTOS', 'صور الموقع', 'Site Photos'),
    ('INSPECTION_REPORT', 'تقارير المعاينة', 'Inspections'),
  ];

  @override
  void initState() {
    super.initState();
    _selectedProjectId = widget.initialProjectId;
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    if (_selectedProjectId == null) {
      final projectsAsync = ref.watch(engineeringProjectsProvider);
      return Scaffold(
        key: const Key('engineering_project_library_page'),
        backgroundColor: ServicesDarkTokens.canvas,
        drawer: const ServicesDrawer(),
        appBar: AppBar(
          backgroundColor: ServicesDarkTokens.surface,
          foregroundColor: ServicesDarkTokens.textPrimary,
          elevation: 0,
          title: Text(
            isArabic ? 'مكتبتي الهندسية' : 'My Engineering Library',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
        ),
        body: projectsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: ElevatedButton(
              onPressed: () => ref.invalidate(engineeringProjectsProvider),
              child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
            ),
          ),
          data: (projects) {
            if (projects.isEmpty) {
              return Center(
                child: Text(
                  isArabic
                      ? 'أنشئ مشروعاً هندسياً أولاً لعرض مكتبته'
                      : 'Create an engineering project first to view its library',
                  style: const TextStyle(
                    color: ServicesDarkTokens.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: projects.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, idx) {
                final p = projects[idx];
                return ListTile(
                  tileColor: ServicesDarkTokens.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: const BorderSide(color: ServicesDarkTokens.border),
                  ),
                  title: Text(
                    p.name,
                    style: const TextStyle(
                      color: ServicesDarkTokens.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.folder_open_rounded,
                    color: ServicesDarkTokens.amber,
                  ),
                  onTap: () => setState(() => _selectedProjectId = p.id),
                );
              },
            );
          },
        ),
      );
    }

    final projectId = _selectedProjectId!;
    final filesAsync = ref.watch(
      engineeringProjectLibraryProvider(
        (projectId: projectId, category: _selectedCategory),
      ),
    );

    return Scaffold(
      key: const Key('engineering_project_library_page'),
      backgroundColor: ServicesDarkTokens.canvas,
      drawer: const ServicesDrawer(),
      appBar: AppBar(
        backgroundColor: ServicesDarkTokens.surface,
        foregroundColor: ServicesDarkTokens.textPrimary,
        elevation: 0,
        title: Text(
          isArabic ? 'مكتبتي الهندسية' : 'Engineering Library',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 50,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                itemCount: _categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final (id, ar, en) = _categories[idx];
                  final selected = id == _selectedCategory;
                  return ChoiceChip(
                    key: Key('eng_lib_cat_$id'),
                    label: Text(isArabic ? ar : en),
                    selected: selected,
                    selectedColor: ServicesDarkTokens.amber,
                    backgroundColor: ServicesDarkTokens.surface,
                    labelStyle: TextStyle(
                      color: selected
                          ? Colors.black
                          : ServicesDarkTokens.textPrimary,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() => _selectedCategory = id),
                  );
                },
              ),
            ),
            Expanded(
              child: filesAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Center(
                  child: ElevatedButton(
                    onPressed: () => ref.invalidate(
                      engineeringProjectLibraryProvider(
                        (projectId: projectId, category: _selectedCategory),
                      ),
                    ),
                    child: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
                  ),
                ),
                data: (files) {
                  if (files.isEmpty) {
                    return Center(
                      child: Text(
                        isArabic
                            ? 'لا توجد ملفات هندسية في هذا التصنيف'
                            : 'No engineering files in this category',
                        style: const TextStyle(
                          color: ServicesDarkTokens.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: files.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final f = files[idx];
                      return Container(
                        key: Key('eng_lib_file_${f.id}'),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: ServicesDarkTokens.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: ServicesDarkTokens.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.insert_drive_file_outlined,
                              color: ServicesDarkTokens.amber,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    f.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: ServicesDarkTokens.textPrimary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'v${f.currentVersionNumber} • ${f.category} • ${f.visibility}',
                                    style: const TextStyle(
                                      color: ServicesDarkTokens.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
