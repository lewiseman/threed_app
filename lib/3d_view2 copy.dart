import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A 3D vector.
class Vec3 {
  const Vec3(this.x, this.y, this.z);

  final double x;
  final double y;
  final double z;

  Vec3 operator +(Vec3 o) => Vec3(x + o.x, y + o.y, z + o.z);
  Vec3 operator -(Vec3 o) => Vec3(x - o.x, y - o.y, z - o.z);
  Vec3 operator *(double s) => Vec3(x * s, y * s, z * s);

  double dot(Vec3 o) => x * o.x + y * o.y + z * o.z;

  Vec3 cross(Vec3 o) =>
      Vec3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);

  double get length => math.sqrt(x * x + y * y + z * z);

  Vec3 get normalized {
    final double l = length;
    return l == 0 ? this : Vec3(x / l, y / l, z / l);
  }
}

/// Rotates [v] around the X axis by [angle] radians.
Vec3 rotateX(Vec3 v, double angle) {
  final double c = math.cos(angle);
  final double s = math.sin(angle);
  return Vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c);
}

/// Rotates [v] around the Y axis by [angle] radians.
Vec3 rotateY(Vec3 v, double angle) {
  final double c = math.cos(angle);
  final double s = math.sin(angle);
  return Vec3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c);
}

/// Rotates [v] around the Z axis by [angle] radians.
Vec3 rotateZ(Vec3 v, double angle) {
  final double c = math.cos(angle);
  final double s = math.sin(angle);
  return Vec3(v.x * c - v.y * s, v.x * s + v.y * c, v.z);
}

/// Projects a 3D point onto a 2D plane using perspective projection.
///
/// [focalLength] controls the strength of the perspective effect.
/// Points with z >= [focalLength] are clamped to avoid division by zero.
Offset perspectiveProject(Vec3 v, Offset center, double focalLength) {
  // Camera looks down the +Z axis; objects at z=0 are in front.
  final double denom = focalLength - v.z;
  final double scale = denom > 1 ? focalLength / denom : focalLength;
  return Offset(center.dx + v.x * scale, center.dy + v.y * scale);
}

class _Face {
  const _Face(this.indices, this.color);

  final List<int> indices;
  final Color color;
}

// ---------------------------------------------------------------------------
// Widget
// ---------------------------------------------------------------------------

class PerspectiveCubeView extends StatefulWidget {
  const PerspectiveCubeView({super.key});

  @override
  State<PerspectiveCubeView> createState() => _PerspectiveCubeViewState();
}

class _PerspectiveCubeViewState extends State<PerspectiveCubeView>
    with SingleTickerProviderStateMixin {
  double _rotX = 0.4; // pitch
  double _rotY = 0.6; // yaw
  double _rotZ = 0.0; // roll
  double _zoom = 1.0;
  bool _wireframe = false;

  // Momentum animation
  late AnimationController _momentumController;
  double _velocityX = 0;
  double _velocityY = 0;

  Offset? _lastPan;

  @override
  void initState() {
    super.initState();
    _momentumController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..addListener(_applyMomentum);
  }

  @override
  void dispose() {
    _momentumController.dispose();
    super.dispose();
  }

  void _applyMomentum() {
    final double t = 1.0 - _momentumController.value;
    setState(() {
      _rotY += _velocityX * t * 0.016;
      _rotX -= _velocityY * t * 0.016;
      _rotX = _rotX.clamp(-math.pi / 2, math.pi / 2);
    });
  }

  void _onPanStart(DragStartDetails d) {
    _momentumController.stop();
    _lastPan = d.localPosition;
  }

  void _onPanUpdate(DragUpdateDetails d) {
    final Offset prev = _lastPan ?? d.localPosition;
    final Offset delta = d.localPosition - prev;
    setState(() {
      _rotY += delta.dx * 0.007;
      _rotX -= delta.dy * 0.007;
      _rotX = _rotX.clamp(-math.pi / 2, math.pi / 2);
    });
    _velocityX = delta.dx * 0.007 / 0.016;
    _velocityY = delta.dy * 0.007 / 0.016;
    _lastPan = d.localPosition;
  }

  void _onPanEnd(DragEndDetails d) {
    _lastPan = null;
    _momentumController.forward(from: 0);
  }

  void _resetView() {
    setState(() {
      _rotX = 0.4;
      _rotY = 0.6;
      _rotZ = 0.0;
      _zoom = 1.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1923),
      body: Column(
        children: [
          // Canvas area
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: _onPanStart,
              onPanUpdate: _onPanUpdate,
              onPanEnd: _onPanEnd,
              child: SizedBox.expand(
                child: CustomPaint(
                  painter: _PerspectiveCubePainter(
                    rotX: _rotX,
                    rotY: _rotY,
                    rotZ: _rotZ,
                    zoom: _zoom,
                    wireframe: _wireframe,
                  ),
                ),
              ),
            ),
          ),

          // Controls
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Z-rotation slider
                  _buildSlider(
                    label: 'Roll (Z)',
                    value: _rotZ,
                    min: -math.pi,
                    max: math.pi,
                    onChanged: (v) => setState(() => _rotZ = v),
                  ),
                  const SizedBox(height: 4),
                  // Zoom slider
                  _buildSlider(
                    label: 'Zoom',
                    value: _zoom,
                    min: 0.3,
                    max: 3.0,
                    onChanged: (v) => setState(() => _zoom = v),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 12,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () =>
                            setState(() => _wireframe = !_wireframe),
                        icon: Icon(
                          _wireframe ? Icons.grid_4x4 : Icons.view_in_ar,
                          size: 18,
                        ),
                        label: Text(_wireframe ? 'Wireframe' : 'Solid'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: _resetView,
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Reset'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 64,
          child: Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ),
        Expanded(
          child: Slider(value: value, min: min, max: max, onChanged: onChanged),
        ),
        SizedBox(
          width: 48,
          child: Text(
            value.toStringAsFixed(2),
            style: const TextStyle(color: Colors.white54, fontSize: 12),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _PerspectiveCubePainter extends CustomPainter {
  _PerspectiveCubePainter({
    required this.rotX,
    required this.rotY,
    required this.rotZ,
    required this.zoom,
    required this.wireframe,
  });

  final double rotX;
  final double rotY;
  final double rotZ;
  final double zoom;
  final bool wireframe;

  static const double _cubeHalf = 80;
  static const double _focalLength = 400;

  // Unit cube vertices scaled by _cubeHalf.
  static const List<Vec3> _baseVertices = [
    Vec3(-_cubeHalf, -_cubeHalf, -_cubeHalf), // 0 front-top-left
    Vec3(_cubeHalf, -_cubeHalf, -_cubeHalf), //  1 front-top-right
    Vec3(_cubeHalf, _cubeHalf, -_cubeHalf), //   2 front-bottom-right
    Vec3(-_cubeHalf, _cubeHalf, -_cubeHalf), //  3 front-bottom-left
    Vec3(-_cubeHalf, -_cubeHalf, _cubeHalf), //  4 back-top-left
    Vec3(_cubeHalf, -_cubeHalf, _cubeHalf), //   5 back-top-right
    Vec3(_cubeHalf, _cubeHalf, _cubeHalf), //    6 back-bottom-right
    Vec3(-_cubeHalf, _cubeHalf, _cubeHalf), //   7 back-bottom-left
  ];

  // Edges (vertex index pairs).
  static const List<List<int>> _edges = [
    [0, 1], [1, 2], [2, 3], [3, 0], // front
    [4, 5], [5, 6], [6, 7], [7, 4], // back
    [0, 4], [1, 5], [2, 6], [3, 7], // sides
  ];

  // Faces with winding-order and colours.
  static final List<_Face> _faces = [
    _Face([0, 1, 2, 3], const Color(0xCC5C9EBF)), // front
    _Face([5, 4, 7, 6], const Color(0xCC3D7A9E)), // back
    _Face([4, 0, 3, 7], const Color(0xCC4A8DB3)), // left
    _Face([1, 5, 6, 2], const Color(0xCC2E6680)), // right
    _Face([4, 5, 1, 0], const Color(0xCC6FB0D0)), // top
    _Face([3, 2, 6, 7], const Color(0xCC1F4F66)), // bottom
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);

    // Transform vertices: scale → rotate X → rotate Y → rotate Z.
    final List<Vec3> transformed = _baseVertices.map((v) {
      Vec3 p = v * zoom;
      p = rotateX(p, rotX);
      p = rotateY(p, rotY);
      p = rotateZ(p, rotZ);
      return p;
    }).toList();

    // Project to 2D with perspective.
    final List<Offset> projected = transformed
        .map((v) => perspectiveProject(v, center, _focalLength))
        .toList();

    // --- Solid mode: draw filled faces first ---
    // Track which edges belong to visible faces for solid mode.
    final Set<String> visibleEdges = {};

    if (!wireframe) {
      final List<_Face> sortedFaces = List<_Face>.from(_faces)
        ..sort((a, b) {
          double avgZa = 0, avgZb = 0;
          for (final i in a.indices) {
            avgZa += transformed[i].z;
          }
          for (final i in b.indices) {
            avgZb += transformed[i].z;
          }
          return avgZb.compareTo(avgZa);
        });

      for (final face in sortedFaces) {
        final Offset a = projected[face.indices[0]];
        final Offset b = projected[face.indices[1]];
        final Offset c = projected[face.indices[2]];
        final double cross =
            (b.dx - a.dx) * (c.dy - a.dy) - (b.dy - a.dy) * (c.dx - a.dx);
        if (cross > 0) continue;

        // Mark this face's edges as visible.
        final idx = face.indices;
        for (int i = 0; i < idx.length; i++) {
          final int from = idx[i];
          final int to = idx[(i + 1) % idx.length];
          final int lo = from < to ? from : to;
          final int hi = from < to ? to : from;
          visibleEdges.add('$lo-$hi');
        }

        final Path path = Path()
          ..moveTo(
            projected[face.indices[0]].dx,
            projected[face.indices[0]].dy,
          );
        for (int i = 1; i < face.indices.length; i++) {
          path.lineTo(
            projected[face.indices[i]].dx,
            projected[face.indices[i]].dy,
          );
        }
        path.close();

        final Vec3 v0 = transformed[face.indices[0]];
        final Vec3 v1 = transformed[face.indices[1]];
        final Vec3 v2 = transformed[face.indices[2]];
        final Vec3 normal = (v1 - v0).cross(v2 - v0).normalized;
        const Vec3 light = Vec3(0.3, -0.6, -0.7);
        final double brightness = (normal.dot(light.normalized) * 0.5 + 0.5)
            .clamp(0.3, 1.0);

        final Color baseColor = face.color;
        final Color litColor = Color.fromARGB(
          baseColor.a.toInt(),
          (baseColor.r * brightness).round().clamp(0, 255),
          (baseColor.g * brightness).round().clamp(0, 255),
          (baseColor.b * brightness).round().clamp(0, 255),
        );

        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.fill
            ..color = litColor,
        );
      }
    }

    // --- Edges ---
    final Paint edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0xFF7FC8E8);
    for (final edge in _edges) {
      if (!wireframe) {
        // In solid mode, only draw edges of front-facing faces.
        final int lo = edge[0] < edge[1] ? edge[0] : edge[1];
        final int hi = edge[0] < edge[1] ? edge[1] : edge[0];
        if (!visibleEdges.contains('$lo-$hi')) continue;
      }
      canvas.drawLine(projected[edge[0]], projected[edge[1]], edgePaint);
    }

    // --- Draw axis indicator in bottom-left corner ---
    _drawAxisIndicator(canvas, size);

    // --- Info text ---
    final textPainter = TextPainter(
      text: TextSpan(
        text:
            'Perspective Projection  ·  focal length $_focalLength\n'
            'Drag to rotate (X/Y)  ·  Slider for Z-roll & zoom',
        style: const TextStyle(color: Colors.white38, fontSize: 11),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width - 32);
    textPainter.paint(canvas, const Offset(16, 16));
  }

  void _drawAxisIndicator(Canvas canvas, Size size) {
    final Offset origin = Offset(54, size.height - 54);
    const double axisLen = 30;

    final axes = <Vec3>[
      Vec3(axisLen, 0, 0),
      Vec3(0, axisLen, 0),
      Vec3(0, 0, axisLen),
    ];
    final colors = [Colors.red, Colors.green, Colors.blue];
    final labels = ['X', 'Y', 'Z'];

    for (int i = 0; i < 3; i++) {
      Vec3 tip = rotateX(axes[i], rotX);
      tip = rotateY(tip, rotY);
      tip = rotateZ(tip, rotZ);
      final Offset end = Offset(origin.dx + tip.x, origin.dy - tip.y);

      canvas.drawLine(
        origin,
        end,
        Paint()
          ..color = colors[i]
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );

      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            color: colors[i],
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(end.dx + 2, end.dy - 12));
    }
  }

  @override
  bool shouldRepaint(covariant _PerspectiveCubePainter old) =>
      old.rotX != rotX ||
      old.rotY != rotY ||
      old.rotZ != rotZ ||
      old.zoom != zoom ||
      old.wireframe != wireframe;
}
