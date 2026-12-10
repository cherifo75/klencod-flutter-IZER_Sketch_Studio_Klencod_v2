import 'package:flutter/material.dart';

enum BrushTool {
  pen,
  marker,
  eraser,
  line,
  rect,
  circle,
}

enum CanvasThemePreset {
  whitePaper,
  warmParchment,
  darkStudio,
}

class StrokePoint {
  const StrokePoint({
    required this.offset,
    this.pressure = 1.0,
  });

  final Offset offset;
  final double pressure;
}

class SketchStroke {
  const SketchStroke({
    required this.points,
    required this.color,
    required this.strokeWidth,
    required this.tool,
    this.opacity = 1.0,
    this.startPoint,
    this.endPoint,
  });

  final List<StrokePoint> points;
  final Color color;
  final double strokeWidth;
  final BrushTool tool;
  final double opacity;
  final Offset? startPoint;
  final Offset? endPoint;

  SketchStroke copyWith({
    List<StrokePoint>? points,
    Color? color,
    double? strokeWidth,
    BrushTool? tool,
    double? opacity,
    Offset? startPoint,
    Offset? endPoint,
  }) {
    return SketchStroke(
      points: points ?? this.points,
      color: color ?? this.color,
      strokeWidth: strokeWidth ?? this.strokeWidth,
      tool: tool ?? this.tool,
      opacity: opacity ?? this.opacity,
      startPoint: startPoint ?? this.startPoint,
      endPoint: endPoint ?? this.endPoint,
    );
  }
}
