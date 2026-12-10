import 'package:flutter/material.dart';
import 'gallery_exporter.dart';
import 'sketch_models.dart';
import 'sketch_painter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const IzerSketchApp());
}

class IzerSketchApp extends StatelessWidget {
  const IzerSketchApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: MaterialApp(
        title: 'IZER Sketch Studio',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF0A0F19),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF3B82F6),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        home: const SketchStudioPage(),
      ),
    );
  }
}

class SketchStudioPage extends StatefulWidget {
  const SketchStudioPage({super.key});

  @override
  State<SketchStudioPage> createState() => _SketchStudioPageState();
}

class _SketchStudioPageState extends State<SketchStudioPage> {
  final GlobalKey _canvasKey = GlobalKey();
  final List<SketchStroke> _strokes = <SketchStroke>[];
  final List<SketchStroke> _undoneStrokes = <SketchStroke>[];
  SketchStroke? _activeStroke;

  BrushTool _selectedTool = BrushTool.pen;
  Color _selectedColor = const Color(0xFF111827);
  double _strokeWidth = 5.0;
  double _opacity = 1.0;
  CanvasThemePreset _themePreset = CanvasThemePreset.whitePaper;
  bool _showGrid = false;
  bool _isSaving = false;

  static const List<Color> _paletteColors = <Color>[
    Color(0xFF111827),
    Color(0xFFFFFFFF),
    Color(0xFFEF4444),
    Color(0xFFF97316),
    Color(0xFFEAB308),
    Color(0xFF22C55E),
    Color(0xFF06B6D4),
    Color(0xFF2563EB),
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF78350F),
  ];

  Color get _canvasBackgroundColor {
    switch (_themePreset) {
      case CanvasThemePreset.whitePaper:
        return Colors.white;
      case CanvasThemePreset.warmParchment:
        return const Color(0xFFFBF5E6);
      case CanvasThemePreset.darkStudio:
        return const Color(0xFF111622);
    }
  }

  void _onPanStart(DragStartDetails details) {
    final pt = details.localPosition;
    setState(() {
      _undoneStrokes.clear();
      if (_selectedTool == BrushTool.line ||
          _selectedTool == BrushTool.rect ||
          _selectedTool == BrushTool.circle) {
        _activeStroke = SketchStroke(
          points: <StrokePoint>[StrokePoint(offset: pt)],
          color: _selectedColor,
          strokeWidth: _strokeWidth,
          tool: _selectedTool,
          opacity: _opacity,
          startPoint: pt,
          endPoint: pt,
        );
      } else {
        _activeStroke = SketchStroke(
          points: <StrokePoint>[StrokePoint(offset: pt)],
          color: _selectedColor,
          strokeWidth: _strokeWidth,
          tool: _selectedTool,
          opacity: _opacity,
        );
      }
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final current = _activeStroke;
    if (current == null) return;
    final pt = details.localPosition;

    setState(() {
      if (current.tool == BrushTool.line ||
          current.tool == BrushTool.rect ||
          current.tool == BrushTool.circle) {
        _activeStroke = current.copyWith(endPoint: pt);
      } else {
        final updatedPoints = List<StrokePoint>.from(current.points)
          ..add(StrokePoint(offset: pt));
        _activeStroke = current.copyWith(points: updatedPoints);
      }
    });
  }

  void _onPanEnd(DragEndDetails details) {
    final completed = _activeStroke;
    if (completed == null) return;
    setState(() {
      _strokes.add(completed);
      _activeStroke = null;
    });
  }

  void _undo() {
    if (_strokes.isEmpty) return;
    setState(() {
      _undoneStrokes.add(_strokes.removeLast());
    });
  }

  void _redo() {
    if (_undoneStrokes.isEmpty) return;
    setState(() {
      _strokes.add(_undoneStrokes.removeLast());
    });
  }

  Future<void> _confirmClearCanvas() async {
    if (_strokes.isEmpty && _activeStroke == null) return;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('مسح لوحة الرسم'),
        content: const Text('هل تريد مسح جميع الخطوط والرسومات الحالية؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('مسح الكل'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      setState(() {
        _strokes.clear();
        _undoneStrokes.clear();
        _activeStroke = null;
      });
    }
  }

  Future<void> _saveDrawing() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final message = await GalleryExporter.exportBoundaryToGallery(_canvasKey);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر الحفظ: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'IZER Sketch Studio',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'تراجع',
            onPressed: _strokes.isEmpty ? null : _undo,
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            tooltip: 'إعادة',
            onPressed: _undoneStrokes.isEmpty ? null : _redo,
            icon: const Icon(Icons.redo),
          ),
          IconButton(
            tooltip: 'الشبكة',
            onPressed: () => setState(() => _showGrid = !_showGrid),
            icon: Icon(
              _showGrid ? Icons.grid_on : Icons.grid_off,
              color: _showGrid ? const Color(0xFF60A5FA) : null,
            ),
          ),
          IconButton(
            tooltip: 'مسح الكل',
            onPressed: _strokes.isEmpty ? null : _confirmClearCanvas,
            icon: const Icon(Icons.delete_outline),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: FilledButton.icon(
              onPressed: _isSaving ? null : _saveDrawing,
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_alt, size: 18),
              label: Text(_isSaving ? 'جارٍ الحفظ' : 'حفظ'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildTopSettingsBar(),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: const Color(0xFF253248), width: 1.5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: RepaintBoundary(
                    key: _canvasKey,
                    child: GestureDetector(
                      onPanStart: _onPanStart,
                      onPanUpdate: _onPanUpdate,
                      onPanEnd: _onPanEnd,
                      child: CustomPaint(
                        painter: SketchCanvasPainter(
                          strokes: _strokes,
                          activeStroke: _activeStroke,
                          backgroundColor: _canvasBackgroundColor,
                          showGrid: _showGrid,
                        ),
                        size: Size.infinite,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          _buildColorPalette(),
          _buildBottomToolsBar(),
        ],
      ),
    );
  }

  Widget _buildTopSettingsBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF121A2B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF22304A)),
      ),
      child: Row(
        children: [
          const Icon(Icons.line_weight, size: 18, color: Color(0xFF93C5FD)),
          const SizedBox(width: 6),
          Text('${_strokeWidth.round()}px', style: const TextStyle(fontSize: 12)),
          Expanded(
            child: Slider(
              value: _strokeWidth,
              min: 1.0,
              max: 32.0,
              onChanged: (v) => setState(() => _strokeWidth = v),
            ),
          ),
          const Icon(Icons.opacity, size: 18, color: Color(0xFF93C5FD)),
          const SizedBox(width: 4),
          SizedBox(
            width: 84,
            child: Slider(
              value: _opacity,
              min: 0.15,
              max: 1.0,
              onChanged: (v) => setState(() => _opacity = v),
            ),
          ),
          PopupMenuButton<CanvasThemePreset>(
            tooltip: 'لون الورقة',
            icon: const Icon(Icons.layers_outlined, size: 20),
            onSelected: (preset) => setState(() => _themePreset = preset),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: CanvasThemePreset.whitePaper,
                child: Text('ورقة بيضاء'),
              ),
              PopupMenuItem(
                value: CanvasThemePreset.warmParchment,
                child: Text('ورقة دافئة'),
              ),
              PopupMenuItem(
                value: CanvasThemePreset.darkStudio,
                child: Text('لوحة داكنة'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildColorPalette() {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: _paletteColors.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final color = _paletteColors[index];
          final selected = color.toARGB32() == _selectedColor.toARGB32() &&
              _selectedTool != BrushTool.eraser;
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedColor = color;
                if (_selectedTool == BrushTool.eraser) {
                  _selectedTool = BrushTool.pen;
                }
              });
            },
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? const Color(0xFF60A5FA) : Colors.white24,
                  width: selected ? 3 : 1.5,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBottomToolsBar() {
    const tools = <(BrushTool, IconData, String)>[
      (BrushTool.pen, Icons.edit, 'قلم'),
      (BrushTool.marker, Icons.brush, 'تظليل'),
      (BrushTool.eraser, Icons.auto_fix_normal, 'ممحاة'),
      (BrushTool.line, Icons.show_chart, 'خط'),
      (BrushTool.rect, Icons.crop_square, 'مستطيل'),
      (BrushTool.circle, Icons.circle_outlined, 'دائرة'),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
      decoration: const BoxDecoration(
        color: Color(0xFF121A2B),
        border: Border(top: BorderSide(color: Color(0xFF22304A))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: tools.map((entry) {
          final tool = entry.$1;
          final icon = entry.$2;
          final label = entry.$3;
          final active = _selectedTool == tool;
          return InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() => _selectedTool = tool),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: active ? const Color(0xFF1E3A8A) : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: active ? const Color(0xFF93C5FD) : Colors.white70,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: active ? FontWeight.bold : FontWeight.normal,
                      color: active ? Colors.white : Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}