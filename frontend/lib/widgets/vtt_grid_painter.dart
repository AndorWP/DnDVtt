import 'package:flutter/material.dart';
import '../models/token.dart';

class VttGridPainter extends CustomPainter {
  final double cellSize;
  final double offsetX;
  final double offsetY;
  final double gridOpacity;
  final List<Token> tokens;
  final String? selectedTokenId;

  VttGridPainter({
    required this.cellSize,
    this.offsetX = 0.0,
    this.offsetY = 0.0,
    this.gridOpacity = 0.35,
    required this.tokens,
    this.selectedTokenId,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Rácsháló megrajzolása eltolással és állítható átlátszósággal
    if (gridOpacity > 0.01 && cellSize >= 10) {
      final gridPaint = Paint()
        ..color = Colors.blueAccent.withValues(alpha: gridOpacity)
        ..strokeWidth = 1.5;

      final double startX = offsetX % cellSize;
      for (double x = startX; x <= size.width; x += cellSize) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      }

      final double startY = offsetY % cellSize;
      for (double y = startY; y <= size.height; y += cellSize) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
    }

    // 2. Tokenek kirajzolása (méretük automatikusan követi a cellSize-t)
    for (final token in tokens) {
      final isSelected = token.id == selectedTokenId;
      final radius = (cellSize / 2) * 0.8;

      final tokenPaint = Paint()
        ..color = token.color
        ..style = PaintingStyle.fill;
      canvas.drawCircle(token.position, radius, tokenPaint);

      if (isSelected) {
        final borderPaint = Paint()
          ..color = Colors.amber
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0;
        canvas.drawCircle(token.position, radius + 3, borderPaint);
      }

      final textPainter = TextPainter(
        text: TextSpan(
          text: token.name.isNotEmpty ? token.name[0].toUpperCase() : '?',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: (cellSize * 0.36).clamp(12.0, 64.0),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      textPainter.paint(
        canvas,
        Offset(
          token.position.dx - (textPainter.width / 2),
          token.position.dy - (textPainter.height / 2),
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant VttGridPainter oldDelegate) => true;
}