import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../family/presentation/family_providers.dart';
import '../domain/whiteboard_stroke.dart';
import 'whiteboard_providers.dart';
import 'whiteboard_widget_preference.dart';

const _kWhiteboardColors = <String>[
  '#15211E', // ink
  '#C95F5F', // red
  '#3B82F6', // blue
  '#F5A623', // amber
  '#15976B', // green deep
  '#8B5CF6', // violet
];

class _MutableStroke {
  _MutableStroke({required this.color, required this.width})
    : points = <List<double>>[];

  final String color;
  final double width;
  final List<List<double>> points;

  WhiteboardStroke toStroke() =>
      WhiteboardStroke(color: color, width: width, points: points);
}

enum _ExpiryChoice { today, forever }

class WhiteboardScreen extends ConsumerStatefulWidget {
  const WhiteboardScreen({super.key});

  @override
  ConsumerState<WhiteboardScreen> createState() => _WhiteboardScreenState();
}

class _WhiteboardScreenState extends ConsumerState<WhiteboardScreen> {
  final List<_MutableStroke> _strokes = [];
  _MutableStroke? _activeStroke;

  String _selectedColor = _kWhiteboardColors.first;
  double _brushWidth = 4;
  bool _isEraser = false;
  _ExpiryChoice _expiryChoice = _ExpiryChoice.today;
  bool _isSaving = false;
  bool _initializedFromRemote = false;

  void _loadRemoteStrokes(List<WhiteboardStroke> remote) {
    if (_initializedFromRemote) return;
    _initializedFromRemote = true;
    setState(() {
      _strokes
        ..clear()
        ..addAll(
          remote.map(
            (s) => _MutableStroke(color: s.color, width: s.width)
              ..points.addAll(s.points),
          ),
        );
    });
  }

  void _onPanStart(DragStartDetails details) {
    final color = _isEraser ? '#FFFFFF' : _selectedColor;
    final width = _isEraser ? _brushWidth * 3 : _brushWidth;
    final stroke = _MutableStroke(color: color, width: width);
    final point = details.localPosition;
    stroke.points.add([point.dx, point.dy]);
    setState(() {
      _activeStroke = stroke;
      _strokes.add(stroke);
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final stroke = _activeStroke;
    if (stroke == null) return;
    final point = details.localPosition;
    setState(() {
      stroke.points.add([point.dx, point.dy]);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    _activeStroke = null;
  }

  Future<void> _clearCanvas() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear whiteboard?'),
        content: const Text(
          'This erases everything on the board for the whole family. You can still Save afterward if you change your mind before saving.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() {
      _strokes.clear();
      _activeStroke = null;
    });
  }

  Future<void> _save() async {
    final membership = ref.read(myMembershipProvider).valueOrNull;
    if (membership == null) return;

    setState(() => _isSaving = true);
    try {
      DateTime? expiresAt;
      if (_expiryChoice == _ExpiryChoice.today) {
        final now = DateTime.now();
        expiresAt = DateTime(now.year, now.month, now.day, 23, 59, 59);
      }
      await ref
          .read(whiteboardRepositoryProvider)
          .saveStrokes(
            membership.familyId,
            _strokes.map((s) => s.toStroke()).toList(),
            updatedBy: membership.id,
            expiresAt: expiresAt,
          );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Whiteboard saved.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save whiteboard: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strokesAsync = ref.watch(whiteboardStrokesStreamProvider);
    strokesAsync.whenData(_loadRemoteStrokes);

    final showOnHomepage =
        ref.watch(whiteboardWidgetPreferenceProvider).valueOrNull ?? false;

    return PremiumScaffold(
      appBar: AppBar(
        title: const Text('Family Whiteboard'),
        actions: [
          IconButton(
            onPressed: _strokes.isEmpty ? null : _clearCanvas,
            icon: const Icon(PhosphorIconsRegular.trash),
            tooltip: 'Clear',
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          children: [
            SwitchListTile(
              title: const Text('Show on homepage'),
              subtitle: const Text('Adds a whiteboard widget to the Dashboard'),
              value: showOnHomepage,
              onChanged: (value) => setWhiteboardWidgetEnabled(ref, value),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: PremiumListCard(
                  padding: EdgeInsets.zero,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: GestureDetector(
                      onPanStart: _onPanStart,
                      onPanUpdate: _onPanUpdate,
                      onPanEnd: _onPanEnd,
                      child: SizedBox(
                        width: double.infinity,
                        height: double.infinity,
                        child: CustomPaint(
                          painter: _WhiteboardPainter(_strokes),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _WhiteboardControls(
              selectedColor: _selectedColor,
              isEraser: _isEraser,
              brushWidth: _brushWidth,
              expiryChoice: _expiryChoice,
              isSaving: _isSaving,
              onColorSelected: (color) => setState(() {
                _selectedColor = color;
                _isEraser = false;
              }),
              onEraserToggled: () => setState(() => _isEraser = !_isEraser),
              onBrushWidthChanged: (value) =>
                  setState(() => _brushWidth = value),
              onExpiryChanged: (value) => setState(() => _expiryChoice = value),
              onSave: _isSaving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _WhiteboardPainter extends CustomPainter {
  _WhiteboardPainter(this.strokes);

  final List<_MutableStroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = _colorFromHex(stroke.color)
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      if (stroke.points.length == 1) {
        final p = stroke.points.first;
        canvas.drawCircle(Offset(p[0], p[1]), stroke.width / 2, paint);
        continue;
      }

      final path = Path()..moveTo(stroke.points.first[0], stroke.points.first[1]);
      for (final point in stroke.points.skip(1)) {
        path.lineTo(point[0], point[1]);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WhiteboardPainter oldDelegate) => true;
}

Color _colorFromHex(String hex) {
  final value = hex.replaceFirst('#', '');
  return Color(int.parse('FF$value', radix: 16));
}

class _WhiteboardControls extends StatelessWidget {
  const _WhiteboardControls({
    required this.selectedColor,
    required this.isEraser,
    required this.brushWidth,
    required this.expiryChoice,
    required this.isSaving,
    required this.onColorSelected,
    required this.onEraserToggled,
    required this.onBrushWidthChanged,
    required this.onExpiryChanged,
    required this.onSave,
  });

  final String selectedColor;
  final bool isEraser;
  final double brushWidth;
  final _ExpiryChoice expiryChoice;
  final bool isSaving;
  final ValueChanged<String> onColorSelected;
  final VoidCallback onEraserToggled;
  final ValueChanged<double> onBrushWidthChanged;
  final ValueChanged<_ExpiryChoice> onExpiryChanged;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: PremiumListCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ..._kWhiteboardColors.map(
                  (color) => Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: GestureDetector(
                      onTap: () => onColorSelected(color),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: _colorFromHex(color),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                (!isEraser && selectedColor == color)
                                    ? kinlyGreenDeep
                                    : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: onEraserToggled,
                  isSelected: isEraser,
                  selectedIcon: const Icon(
                    PhosphorIconsFill.eraser,
                    color: kinlyGreenDeep,
                  ),
                  icon: const Icon(PhosphorIconsRegular.eraser),
                  tooltip: 'Eraser',
                ),
              ],
            ),
            Row(
              children: [
                const Icon(
                  PhosphorIconsRegular.pencilLine,
                  size: 18,
                  color: kinlyMuted,
                ),
                Expanded(
                  child: Slider(
                    value: brushWidth,
                    min: 2,
                    max: 20,
                    onChanged: onBrushWidthChanged,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('Keep this drawing', style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            SegmentedButton<_ExpiryChoice>(
              segments: const [
                ButtonSegment(
                  value: _ExpiryChoice.today,
                  label: Text('Just for today'),
                ),
                ButtonSegment(
                  value: _ExpiryChoice.forever,
                  label: Text('Keep forever'),
                ),
              ],
              selected: {expiryChoice},
              onSelectionChanged: (selection) =>
                  onExpiryChanged(selection.first),
            ),
            const SizedBox(height: 14),
            PremiumActionButton(
              label: isSaving ? 'Saving...' : 'Save Whiteboard',
              icon: PhosphorIconsRegular.checkCircle,
              onPressed: onSave,
            ),
          ],
        ),
      ),
    );
  }
}
