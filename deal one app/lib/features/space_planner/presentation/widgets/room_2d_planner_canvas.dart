import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/space_planner/domain/models/space_planner_models.dart';

/// Interactive 2D Top-View Room Planner Canvas.
/// Coordinates are stored in real-world centimeters (3D-compatible).
class Room2dPlannerCanvas extends StatefulWidget {
  final SpaceRoomModel room;
  final Future<RoomLayoutModel> Function(
    int expectedVersion,
    List<RoomElementModel> elements,
  ) onSaveLayout;
  final void Function(String query)? onFindMatchingProducts;

  const Room2dPlannerCanvas({
    super.key,
    required this.room,
    required this.onSaveLayout,
    this.onFindMatchingProducts,
  });

  @override
  State<Room2dPlannerCanvas> createState() => _Room2dPlannerCanvasState();
}

class _Room2dPlannerCanvasState extends State<Room2dPlannerCanvas>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static const double _pxPerCm = 0.7;

  late int _version;
  late List<RoomElementModel> _elements;
  final List<List<RoomElementModel>> _undoStack = [];
  final List<List<RoomElementModel>> _redoStack = [];

  String? _selectedId;
  bool _snapToGrid = true;
  bool _isSaving = false;
  DateTime? _lastSavedAt;
  Timer? _autosaveTimer;

  @override
  void initState() {
    super.initState();
    _version = widget.room.layout?.version ?? 1;
    _elements = List.of(widget.room.layout?.elements ?? const []);
    _lastSavedAt = widget.room.layout?.lastSavedAt;
  }

  @override
  void dispose() {
    _autosaveTimer?.cancel();
    super.dispose();
  }

  void _pushUndo() {
    _undoStack.add(List.of(_elements));
    if (_undoStack.length > 30) _undoStack.removeAt(0);
    _redoStack.clear();
  }

  void _scheduleAutosave() {
    _autosaveTimer?.cancel();
    _autosaveTimer = Timer(const Duration(seconds: 2), _saveNow);
  }

  Future<void> _saveNow() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final saved = await widget.onSaveLayout(_version, _elements);
      if (mounted) {
        setState(() {
          _version = saved.version;
          _lastSavedAt = saved.lastSavedAt ?? DateTime.now();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذر حفظ المخطط (تعارض نسخة أو اتصال): $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _addPreset(String type, String label, double wCm, double dCm) {
    _pushUndo();
    final el = RoomElementModel(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      objectType: type,
      label: label,
      posXCm: (widget.room.widthCm / 2) - (wCm / 2),
      posYCm: (widget.room.lengthCm / 2) - (dCm / 2),
      widthCm: wCm,
      depthCm: dCm,
      layerOrder: _elements.length,
    );
    setState(() {
      _elements = [..._elements, el];
      _selectedId = el.id;
    });
    _scheduleAutosave();
  }

  void _rotateSelected() {
    if (_selectedId == null) return;
    _pushUndo();
    setState(() {
      _elements = _elements.map((e) {
        if (e.id != _selectedId) return e;
        return e.copyWith(rotationDeg: (e.rotationDeg + 45) % 360);
      }).toList();
    });
    _scheduleAutosave();
  }

  void _deleteSelected() {
    if (_selectedId == null) return;
    _pushUndo();
    setState(() {
      _elements = _elements.where((e) => e.id != _selectedId).toList();
      _selectedId = null;
    });
    _scheduleAutosave();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final canvasW = widget.room.widthCm * _pxPerCm;
    final canvasH = widget.room.lengthCm * _pxPerCm;

    return Column(
      children: [
        // Top Toolbar
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              FilledButton.tonalIcon(
                onPressed: _isSaving ? null : _saveNow,
                icon: _isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined, size: 18),
                label: Text(_isSaving ? 'جاري الحفظ...' : 'حفظ (v$_version)'),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: 'تراجع',
                onPressed: _undoStack.isEmpty
                    ? null
                    : () {
                        _redoStack.add(List.of(_elements));
                        setState(() => _elements = _undoStack.removeLast());
                        _scheduleAutosave();
                      },
                icon: const Icon(Icons.undo_rounded),
              ),
              IconButton(
                tooltip: 'إعادة',
                onPressed: _redoStack.isEmpty
                    ? null
                    : () {
                        _undoStack.add(List.of(_elements));
                        setState(() => _elements = _redoStack.removeLast());
                        _scheduleAutosave();
                      },
                icon: const Icon(Icons.redo_rounded),
              ),
              FilterChip(
                label: Text(
                  'الشبكة',
                  style: TextStyle(
                    color: _snapToGrid
                        ? theme.colorScheme.onPrimary
                        : theme.colorScheme.onSurface,
                  ),
                ),
                checkmarkColor: theme.colorScheme.onPrimary,
                selected: _snapToGrid,
                onSelected: (v) => setState(() => _snapToGrid = v),
              ),
              const SizedBox(width: 8),
              if (_selectedId != null) ...[
                if (widget.onFindMatchingProducts != null)
                  FilledButton.tonalIcon(
                    onPressed: () {
                      final sel = _elements.firstWhere(
                        (e) => e.id == _selectedId,
                        orElse: () => _elements.first,
                      );
                      widget.onFindMatchingProducts!(sel.label);
                    },
                    icon: const Icon(Icons.search_rounded, size: 18),
                    label: const Text('منتجات مشابهة'),
                  ),
                IconButton(
                  tooltip: 'تدوير 45°',
                  onPressed: _rotateSelected,
                  icon: const Icon(Icons.rotate_right_rounded),
                ),
                IconButton(
                  tooltip: 'حذف العنصر',
                  onPressed: _deleteSelected,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ],
          ),
        ),
        if (_lastSavedAt != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'آخر حفظ: ${_lastSavedAt!.hour.toString().padLeft(2, '0')}:${_lastSavedAt!.minute.toString().padLeft(2, '0')} • الأبعاد: ${(widget.room.widthCm / 100).toStringAsFixed(1)}م × ${(widget.room.lengthCm / 100).toStringAsFixed(1)}م',
              style: theme.textTheme.bodySmall,
            ),
          ),
        // Interactive 2D Canvas
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: InteractiveViewer(
              minScale: 0.4,
              maxScale: 3.0,
              boundaryMargin: const EdgeInsets.all(80),
              child: Center(
                child: RepaintBoundary(
                  child: SizedBox(
                    width: canvasW,
                    height: canvasH,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        CustomPaint(
                          size: Size(canvasW, canvasH),
                          painter: _RoomGridPainter(
                            pxPerCm: _pxPerCm,
                            gridCm: 50,
                            borderColor: theme.colorScheme.primary,
                            gridColor: theme.colorScheme.outlineVariant
                                .withValues(alpha: 0.35),
                          ),
                        ),
                        ..._elements.map((el) {
                          final isSelected = el.id == _selectedId;
                          return Positioned(
                            left: el.posXCm * _pxPerCm,
                            top: el.posYCm * _pxPerCm,
                            child: GestureDetector(
                              onTap: () => setState(() => _selectedId = el.id),
                              onPanStart: (_) {
                                _pushUndo();
                                setState(() => _selectedId = el.id);
                              },
                              onPanUpdate: (details) {
                                final dxCm = details.delta.dx / _pxPerCm;
                                final dyCm = details.delta.dy / _pxPerCm;
                                var nx = (el.posXCm + dxCm)
                                    .clamp(0.0, math.max(0.0, widget.room.widthCm - el.widthCm))
                                    .toDouble();
                                var ny = (el.posYCm + dyCm)
                                    .clamp(0.0, math.max(0.0, widget.room.lengthCm - el.depthCm))
                                    .toDouble();
                                if (_snapToGrid) {
                                  nx = (nx / 10).round() * 10.0;
                                  ny = (ny / 10).round() * 10.0;
                                }
                                setState(() {
                                  _elements = _elements
                                      .map((item) => item.id == el.id
                                          ? item.copyWith(posXCm: nx, posYCm: ny)
                                          : item)
                                      .toList();
                                });
                              },
                              onPanEnd: (_) => _scheduleAutosave(),
                              child: Transform.rotate(
                                angle: el.rotationDeg * math.pi / 180,
                                child: Container(
                                  width: el.widthCm * _pxPerCm,
                                  height: el.depthCm * _pxPerCm,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? theme.colorScheme.primaryContainer
                                        : theme.colorScheme.secondaryContainer
                                            .withValues(alpha: 0.85),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: isSelected
                                          ? theme.colorScheme.primary
                                          : theme.colorScheme.outline,
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: Text(
                                    el.label,
                                    textAlign: TextAlign.center,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: isSelected
                                          ? theme.colorScheme.onPrimaryContainer
                                          : theme.colorScheme.onSecondaryContainer,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Bottom Furniture & Appliances Palette
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Row(
            children: [
              _PresetChip('كنبة', () => _addPreset('SOFA', 'كنبة', 220, 95)),
              _PresetChip('سرير', () => _addPreset('BED', 'سرير', 180, 200)),
              _PresetChip('دولاب', () => _addPreset('WARDROBE', 'دولاب', 200, 60)),
              _PresetChip('ترابيزة', () => _addPreset('TABLE', 'ترابيزة', 120, 70)),
              _PresetChip('تلفزيون', () => _addPreset('TV', 'تلفزيون', 140, 35)),
              _PresetChip('ثلاجة', () => _addPreset('FRIDGE', 'ثلاجة', 75, 75)),
              _PresetChip('غسالة', () => _addPreset('WASHER', 'غسالة', 60, 60)),
              _PresetChip('سجادة', () => _addPreset('CARPET', 'سجادة', 200, 150)),
            ],
          ),
        ),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PresetChip(this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: ActionChip(
        avatar: const Icon(Icons.add_rounded, size: 16),
        label: Text(label),
        onPressed: onTap,
      ),
    );
  }
}

class _RoomGridPainter extends CustomPainter {
  final double pxPerCm;
  final int gridCm;
  final Color borderColor;
  final Color gridColor;

  _RoomGridPainter({
    required this.pxPerCm,
    required this.gridCm,
    required this.borderColor,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    final step = gridCm * pxPerCm;
    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final wallPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawRect(Offset.zero & size, wallPaint);
  }

  @override
  bool shouldRepaint(covariant _RoomGridPainter oldDelegate) => false;
}
