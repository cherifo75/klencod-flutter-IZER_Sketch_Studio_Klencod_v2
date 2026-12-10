import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'sketch_models.dart';

class SketchCanvasPainter extends CustomPainter {
  SketchCanvasPainter({
    required this.strokes,
    required this.activeStroke,
    required this.backgroundColor,
    required this.showGrid,
  });

  final List<SketchStroke> strokes;
  final SketchStroke? activeStroke;
  final Color backgroundColor;
  final bool showGrid;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = backgroundColor;
    canvas.drawRect(Offset.zero & size, bgPaint);

    if (showGrid) {
      _drawGrid(canvas, size);
    }

    canvas.saveLayer(Offset.zero & size, Paint());
    for (final stroke in strokes) {
      _drawStroke(canvas, stroke);
    }
    if (activeStroke != null) {
      _drawStroke(canvas, activeStroke!);
    }
    canvas.restore();
  }

  void _drawGrid(Canvas canvas, Size size) {
    const double step = 28.0;
    final bool isDark = backgroundColor.computeLuminance() < 0.35;
    final gridPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.06)
          : Colors.black.withValues(alpha: 0.06)
      ..strokeWidth = 1.0;

    for (double x = 0; x <= size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y <= size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
  }

  void _drawStroke(Canvas canvas, SketchStroke stroke) {
    if (stroke.tool == BrushTool.line ||
        stroke.tool == BrushTool.rect ||
        stroke.tool == BrushTool.circle) {
      final start = stroke.startPoint;
      final end = stroke.endPoint;
      if (start == null || end == null) return;

      final shapePaint = Paint()
        ..color = stroke.color.withValues(alpha: stroke.opacity.clamp(0.05, 1.0))
        ..strokeWidth = stroke.strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      if (stroke.tool == BrushTool.line) {
        canvas.drawLine(start, end, shapePaint);
      } else if (stroke.tool == BrushTool.rect) {
        canvas.drawRect(Rect.fromPoints(start, end), shapePaint);
      } else if (stroke.tool == BrushTool.circle) {
        canvas.drawOval(Rect.fromPoints(start, end), shapePaint);
      }
      return;
    }

    if (stroke.points.isEmpty) return;

    final isEraser = stroke.tool == BrushTool.eraser;
    final isMarker = stroke.tool == BrushTool.marker;
    final effectiveAlpha = isEraser
        ? 1.0
        : (isMarker
            ? (stroke.opacity * 0.45).clamp(0.1, 0.75)
            : stroke.opacity.clamp(0.05, 1.0));
    final effectiveWidth = isMarker ? stroke.strokeWidth * 2.1 : stroke.strokeWidth;

    final paint = Paint()
      ..color = isEraser
          ? Colors.transparent
          : stroke.color.withValues(alpha: effectiveAlpha)
      ..blendMode = isEraser ? BlendMode.clear : BlendMode.srcOver
      ..strokeWidth = effectiveWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (stroke.points.length == 1) {
      final pt = stroke.points.first.offset;
      final dotPaint = Paint()
        ..color = isEraser
            ? Colors.transparent
            : stroke.color.withValues(alpha: effectiveAlpha)
        ..blendMode = isEraser ? BlendMode.clear : BlendMode.srcOver
        ..style = PaintingStyle.fill;
      canvas.drawCircle(pt, math.max(1.0, effectiveWidth / 2), dotPaint);
      return;
    }

    final path = Path();
    path.moveTo(stroke.points.first.offset.dx, stroke.points.first.offset.dy);

    for (int i = 1; i < stroke.points.length - 1; i++) {
      final p0 = stroke.points[i].offset;
      final p1 = stroke.points[i + 1].offset;
      final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
    }

    final last = stroke.points.last.offset;
    path.lineTo(last.dx, last.dy);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant SketchCanvasPainter oldDelegate) {
    return oldDelegate.strokes != strokes ||
        oldDelegate.activeStroke != activeStroke ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.showGrid != showGrid;
  }
}
