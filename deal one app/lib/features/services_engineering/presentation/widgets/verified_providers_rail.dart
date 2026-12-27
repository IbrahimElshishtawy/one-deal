import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';
import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Module 4: "فنيون وشركات موثقة" Horizontal Story-style Verified Providers Rail.
class VerifiedProvidersRail extends StatelessWidget {
  final List<VerifiedServiceProvider> providers;
  final VoidCallback onAllProvidersTap;
  final ValueChanged<VerifiedServiceProvider> onProviderTap;

  const VerifiedProvidersRail({
    super.key,
    required this.providers,
    required this.onAllProvidersTap,
    required this.onProviderTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'فنيون وشركات موثقة',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: ServicesDarkTokens.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onAllProvidersTap,
                  style: TextButton.styleFrom(
                    foregroundColor: ServicesDarkTokens.amber,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'عرض الكل',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 98,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: providers.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _AllProvidersCircleItem(onTap: onAllProvidersTap);
                }
                final provider = providers[index - 1];
                return _ProviderAvatarItem(
                  provider: provider,
                  onTap: () => onProviderTap(provider),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AllProvidersCircleItem extends StatelessWidget {
  final VoidCallback onTap;

  const _AllProvidersCircleItem({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ServicesDarkTokens.surface,
                border: Border.all(
                  color: ServicesDarkTokens.amber,
                  width: 1.8,
                ),
              ),
              child: const Icon(
                Icons.grid_view_rounded,
                color: ServicesDarkTokens.textSecondary,
                size: 26,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'الكل',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: ServicesDarkTokens.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProviderAvatarItem extends StatelessWidget {
  final VerifiedServiceProvider provider;
  final VoidCallback onTap;

  const _ProviderAvatarItem({
    required this.provider,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 72,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 66,
              height: 64,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ServicesDarkTokens.amber,
                        width: 1.8,
                      ),
                    ),
                    child: ClipOval(
                      child: provider.avatarUrl != null &&
                              provider.avatarUrl!.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: provider.avatarUrl!,
                              fit: BoxFit.cover,
                              placeholder: (_, _) =>
                                  _ProviderPlaceholder(name: provider.name),
                              errorWidget: (_, _, _) =>
                                  _ProviderPlaceholder(name: provider.name),
                            )
                          : _ProviderPlaceholder(name: provider.name),
                    ),
                  ),
                  if (provider.isVerified)
                    PositionedDirectional(
                      bottom: 0,
                      end: 0,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: ServicesDarkTokens.verifiedBlue,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: ServicesDarkTokens.canvas,
                            width: 1.8,
                          ),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              provider.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: ServicesDarkTokens.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProviderPlaceholder extends StatelessWidget {
  final String name;

  const _ProviderPlaceholder({required this.name});

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty ? name.trim().characters.first : 'ف';
    return Container(
      color: ServicesDarkTokens.surfaceElevated,
      alignment: Alignment.center,
      child: Text(
        initial,
        style: const TextStyle(
          color: ServicesDarkTokens.amber,
          fontSize: 20,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
