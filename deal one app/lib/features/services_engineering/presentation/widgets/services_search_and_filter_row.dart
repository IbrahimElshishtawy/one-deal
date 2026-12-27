import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/services_engineering/presentation/theme/services_dark_tokens.dart';

/// Module 2: Dark Search Field + High-Contrast Amber "تصفية" Filter Button.
class ServicesSearchAndFilterRow extends StatefulWidget {
  final String initialQuery;
  final int activeFilterCount;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onFilterTap;

  const ServicesSearchAndFilterRow({
    super.key,
    required this.initialQuery,
    required this.activeFilterCount,
    required this.onSearchChanged,
    required this.onFilterTap,
  });

  @override
  State<ServicesSearchAndFilterRow> createState() =>
      _ServicesSearchAndFilterRowState();
}

class _ServicesSearchAndFilterRowState
    extends State<ServicesSearchAndFilterRow> {
  late final TextEditingController _controller;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
  }

  @override
  void didUpdateWidget(covariant ServicesSearchAndFilterRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuery != oldWidget.initialQuery &&
        widget.initialQuery != _controller.text) {
      _controller.text = widget.initialQuery;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _handleChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) widget.onSearchChanged(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: ServicesDarkTokens.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: ServicesDarkTokens.border),
              ),
              child: TextField(
                controller: _controller,
                onChanged: _handleChanged,
                textInputAction: TextInputAction.search,
                style: const TextStyle(
                  color: ServicesDarkTokens.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: 'ابحث عن خدمة، كهربائي، أو فني تكييفات...',
                  hintStyle: const TextStyle(
                    color: ServicesDarkTokens.textMuted,
                    fontSize: 12.5,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: ServicesDarkTokens.textMuted,
                    size: 20,
                  ),
                  suffixIcon: _controller.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: ServicesDarkTokens.textMuted,
                            size: 18,
                          ),
                          onPressed: () {
                            _controller.clear();
                            widget.onSearchChanged('');
                            setState(() {});
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Material(
                color: ServicesDarkTokens.amber,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: widget.onFilterTap,
                  borderRadius: BorderRadius.circular(12),
                  child: const SizedBox(
                    height: 46,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.tune_rounded,
                            color: Color(0xFF111317),
                            size: 18,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'تصفية',
                            style: TextStyle(
                              color: Color(0xFF111317),
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.activeFilterCount > 0)
                PositionedDirectional(
                  top: -5,
                  end: -5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    decoration: BoxDecoration(
                      color: ServicesDarkTokens.canvas,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: ServicesDarkTokens.amber,
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '${widget.activeFilterCount}',
                        style: const TextStyle(
                          color: ServicesDarkTokens.amber,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
