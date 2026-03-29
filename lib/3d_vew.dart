import 'dart:math' as math;

import 'package:flutter/material.dart';

class CubeView extends StatefulWidget {
  const CubeView({super.key});

  @override
  State<CubeView> createState() => _CubeViewState();
}

class _CubeViewState extends State<CubeView> {
  // Start from a top-facing pose and a flattened cube (no visible depth).
  double _yaw = 0;
  double _pitch = 0;
  double _depthFactor = 0;

  Offset? _lastPanPosition;

  void _handlePanStart(DragStartDetails details) {
    _lastPanPosition = details.localPosition;
  }

  void _handlePanUpdate(DragUpdateDetails details) {
    final Offset current = details.localPosition;
    final Offset previous = _lastPanPosition ?? current;
    final Offset delta = current - previous;

    setState(() {
      _yaw += delta.dx * 0.01;
      _pitch -= delta.dy * 0.01;
      _pitch = _pitch.clamp(-1.4, 1.4);

      // Increase depth as interaction intensity increases.
      final double interactionEnergy = (delta.distance / 16).clamp(0, 1);
      _depthFactor = (_depthFactor + interactionEnergy * 0.14).clamp(0, 1);
    });

    _lastPanPosition = current;
  }

  void _handlePanEnd(DragEndDetails details) {
    _lastPanPosition = null;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: _handlePanStart,
      onPanUpdate: _handlePanUpdate,
      onPanEnd: _handlePanEnd,
      child: SizedBox.expand(
        child: CustomPaint(
          painter: CubePainter(
            yaw: _yaw,
            pitch: _pitch,
            depthFactor: _depthFactor,
          ),
        ),
      ),
    );
  }
}

class CubePainter extends CustomPainter {
  CubePainter({
    required this.yaw,
    required this.pitch,
    required this.depthFactor,
  });

  final double yaw;
  final double pitch;
  final double depthFactor;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);

    const double half = 55;
    final double zScale = depthFactor.clamp(0, 1);

    final List<_V3> vertices = <_V3>[
      _V3(-half, -half, -half * zScale),
      _V3(half, -half, -half * zScale),
      _V3(half, half, -half * zScale),
      _V3(-half, half, -half * zScale),
      _V3(-half, -half, half * zScale),
      _V3(half, -half, half * zScale),
      _V3(half, half, half * zScale),
      _V3(-half, half, half * zScale),
    ];

    final List<_V3> transformed = vertices
        .map((v) => _rotateY(_rotateX(v, pitch), yaw))
        .toList();
    final List<Offset> projected = transformed
        .map((v) => _project(v, center))
        .toList();

    final List<_Face> faces = <_Face>[
      _Face([0, 1, 2, 3], const Color(0xFF9CC5D9)),
      _Face([4, 5, 6, 7], const Color(0xFF6FA7C4)),
      _Face([0, 1, 5, 4], const Color(0xFF4D89A8)),
      _Face([3, 2, 6, 7], const Color(0xFF3D6E87)),
      _Face([1, 2, 6, 5], const Color(0xFF2F576B)),
      _Face([0, 3, 7, 4], const Color(0xFF84B5CF)),
    ];

    faces.sort((a, b) {
      double za = 0;
      double zb = 0;
      for (final int i in a.indexes) {
        za += transformed[i].z;
      }
      for (final int i in b.indexes) {
        zb += transformed[i].z;
      }
      return za.compareTo(zb);
    });

    for (final _Face face in faces) {
      final Path path = Path()
        ..moveTo(
          projected[face.indexes.first].dx,
          projected[face.indexes.first].dy,
        );
      for (final int i in face.indexes.skip(1)) {
        path.lineTo(projected[i].dx, projected[i].dy);
      }
      path.close();

      final Paint fill = Paint()
        ..style = PaintingStyle.fill
        ..color = face.color;
      canvas.drawPath(path, fill);

      final Paint stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF1F3644);
      canvas.drawPath(path, stroke);
    }
  }

  _V3 _rotateX(_V3 p, double angle) {
    final double c = _cos(angle);
    final double s = _sin(angle);
    return _V3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
  }

  _V3 _rotateY(_V3 p, double angle) {
    final double c = _cos(angle);
    final double s = _sin(angle);
    return _V3(p.x * c + p.z * s, p.y, -p.x * s + p.z * c);
  }

  Offset _project(_V3 p, Offset center) {
    return Offset(center.dx + p.x, center.dy + p.y);
  }

  double _sin(double v) => math.sin(v);
  double _cos(double v) => math.cos(v);

  @override
  bool shouldRepaint(covariant CubePainter oldDelegate) {
    return oldDelegate.yaw != yaw ||
        oldDelegate.pitch != pitch ||
        oldDelegate.depthFactor != depthFactor;
  }
}

class _V3 {
  const _V3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;
}

class _Face {
  const _Face(this.indexes, this.color);

  final List<int> indexes;
  final Color color;
}
