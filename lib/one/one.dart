import 'package:flutter/material.dart';

class OneView extends StatefulWidget {
  const OneView({super.key});

  @override
  State<OneView> createState() => _OneViewState();
}

class _OneViewState extends State<OneView> {
  double _zoom = 1.0;
  double _previousZoom = 1.0;
    Offset? _lastPan;

  void _onScaleStart(ScaleStartDetails details) {
    _previousZoom = _zoom;
    _lastPan = details.localFocalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final Offset prev = _lastPan ?? details.localFocalPoint;
    final Offset delta = details.localFocalPoint - prev;
    setState(() {
      _zoom = (_previousZoom * details.scale).clamp(0.5, 3.0);
    });
  }

  void _onScaleEnd(ScaleEndDetails details) {
    setState(() {
      _zoom = _zoom.clamp(0.5, 3.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1923),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onScaleUpdate: _onScaleUpdate,
        onScaleEnd: _onScaleEnd,
        onScaleStart: _onScaleStart,
        child: SizedBox.expand(
          child: CustomPaint(painter: _PerspectivePainter()),
        ),
      ),
    );
  }
}

class _PerspectivePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
     final Offset center = Offset(size.width / 2, size.height / 2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true; // Always repaint for demonstration purposes.
  }
}
