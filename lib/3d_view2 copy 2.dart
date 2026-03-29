import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vector_math/vector_math.dart' as vm;

// ---------------------------------------------------------------------------
// Mesh: reusable 3D shape definition
// ---------------------------------------------------------------------------

class Face {
  const Face(this.indices, this.color);

  final List<int> indices;
  final Color color;
}

class Mesh {
  const Mesh({
    required this.vertices,
    required this.edges,
    required this.faces,
  });

  final List<vm.Vector3> vertices;
  final List<List<int>> edges;
  final List<Face> faces;

  /// Returns a transformed copy of every vertex.
  List<vm.Vector3> transformVertices(vm.Matrix4 model) {
    return vertices.map((v) => model.transformed3(v)).toList(growable: false);
  }

  // --- Shape factories ---

  static Mesh cube({double half = 80}) {
    final double h = half;
    return Mesh(
      vertices: [
        vm.Vector3(-h, -h, -h), // 0 front-top-left
        vm.Vector3(h, -h, -h), //  1 front-top-right
        vm.Vector3(h, h, -h), //   2 front-bottom-right
        vm.Vector3(-h, h, -h), //  3 front-bottom-left
        vm.Vector3(-h, -h, h), //  4 back-top-left
        vm.Vector3(h, -h, h), //   5 back-top-right
        vm.Vector3(h, h, h), //    6 back-bottom-right
        vm.Vector3(-h, h, h), //   7 back-bottom-left
      ],
      edges: const [
        [0, 1], [1, 2], [2, 3], [3, 0], // front
        [4, 5], [5, 6], [6, 7], [7, 4], // back
        [0, 4], [1, 5], [2, 6], [3, 7], // connecting
      ],
      faces: const [
        Face([0, 1, 2, 3], Color.fromARGB(204, 104, 92, 191)), // front
        Face([5, 4, 7, 6], Color.fromARGB(204, 61, 158, 98)), // back
        Face([4, 0, 3, 7], Color.fromARGB(204, 179, 93, 74)), // left
        Face([1, 5, 6, 2], Color(0xCC2E6680)), // right
        Face([4, 5, 1, 0], Color(0xCC6FB0D0)), // top
        Face([3, 2, 6, 7], Color(0xCC1F4F66)), // bottom
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Transform & projection helpers
// ---------------------------------------------------------------------------

/// Builds a model matrix from quaternion orientation and uniform scale.
vm.Matrix4 buildModelMatrix({
  required vm.Quaternion orientation,
  required double scale,
}) {
  final vm.Matrix4 model = vm.Matrix4.identity();
  model.setFromTranslationRotationScale(
    vm.Vector3.zero(),
    orientation,
    vm.Vector3.all(scale),
  );
  return model;
}

/// Perspective-projects a world-space point onto the 2D canvas.
Offset perspectiveProject(vm.Vector3 v, Offset center, double focalLength) {
  final double denom = focalLength - v.z;
  final double scale = denom > 1 ? focalLength / denom : focalLength;
  return Offset(center.dx + v.x * scale, center.dy + v.y * scale);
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
  late vm.Quaternion _orientation;
  double _rollZ = 0.0;
  double _zoom = 1.0;
  bool _wireframe = false;

  // Momentum animation
  late AnimationController _momentumController;
  double _velocityYaw = 0;
  double _velocityPitch = 0;

  Offset? _lastPan;

  @override
  void initState() {
    super.initState();
    _orientation = _makeInitialOrientation();
    _momentumController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..addListener(_applyMomentum);
  }

  vm.Quaternion _makeInitialOrientation() {
    final vm.Quaternion yaw = vm.Quaternion.axisAngle(vm.Vector3(0, 1, 0), 0.6);
    final vm.Quaternion pitch = vm.Quaternion.axisAngle(
      vm.Vector3(1, 0, 0),
      0.4,
    );
    final vm.Quaternion q = yaw * pitch;
    q.normalize();
    return q;
  }

  @override
  void dispose() {
    _momentumController.dispose();
    super.dispose();
  }

  void _applyMomentum() {
    final double t = 1.0 - _momentumController.value;
    setState(() {
      final double yawStep = _velocityYaw * t * 0.016;
      final double pitchStep = _velocityPitch * t * 0.016;
      final vm.Quaternion qYaw = vm.Quaternion.axisAngle(
        vm.Vector3(0, 1, 0),
        yawStep,
      );
      final vm.Quaternion qPitch = vm.Quaternion.axisAngle(
        vm.Vector3(1, 0, 0),
        pitchStep,
      );
      _orientation = qYaw * qPitch * _orientation;
      _orientation.normalize();
    });
  }

  void _onPanStart(DragStartDetails d) {
    _momentumController.stop();
    _lastPan = d.localPosition;
  }

  void _onPanUpdate(DragUpdateDetails d) {
    final Offset prev = _lastPan ?? d.localPosition;
    final Offset delta = d.localPosition - prev;
    final double yawDelta = delta.dx * 0.007;
    final double pitchDelta = -delta.dy * 0.007;

    setState(() {
      final vm.Quaternion qYaw = vm.Quaternion.axisAngle(
        vm.Vector3(0, 1, 0),
        yawDelta,
      );
      final vm.Quaternion qPitch = vm.Quaternion.axisAngle(
        vm.Vector3(1, 0, 0),
        pitchDelta,
      );
      _orientation = qYaw * qPitch * _orientation;
      _orientation.normalize();
    });
    _velocityYaw = yawDelta / 0.016;
    _velocityPitch = pitchDelta / 0.016;
    _lastPan = d.localPosition;
  }

  void _onPanEnd(DragEndDetails d) {
    _lastPan = null;
    _momentumController.forward(from: 0);
  }

  void _resetView() {
    setState(() {
      _orientation = _makeInitialOrientation();
      _rollZ = 0.0;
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
                    orientation: _orientation,
                    rollZ: _rollZ,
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
                    value: _rollZ,
                    min: -math.pi,
                    max: math.pi,
                    onChanged: (v) => setState(() => _rollZ = v),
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
    required this.orientation,
    required this.rollZ,
    required this.zoom,
    required this.wireframe,
  });

  final vm.Quaternion orientation;
  final double rollZ;
  final double zoom;
  final bool wireframe;

  static const double _focalLength = 400;
  static final Mesh _mesh = Mesh.cube(half: 80);

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final vm.Quaternion rollQuat = vm.Quaternion.axisAngle(
      vm.Vector3(0, 0, 1),
      rollZ,
    );
    final vm.Quaternion finalOrientation = rollQuat * orientation;
    finalOrientation.normalize();

    // Build a single model matrix for all transforms.
    final vm.Matrix4 model = buildModelMatrix(
      orientation: finalOrientation,
      scale: zoom,
    );

    // Transform all vertices at once.
    final List<vm.Vector3> transformed = _mesh.transformVertices(model);

    // Project to 2D with perspective.
    final List<Offset> projected = transformed
        .map((v) => perspectiveProject(v, center, _focalLength))
        .toList(growable: false);

    // --- Solid mode: draw filled faces first ---
    final Set<int> visibleEdges = {};

    if (!wireframe) {
      final List<Face> sortedFaces = List<Face>.from(_mesh.faces)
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

      final vm.Vector3 light = vm.Vector3(0.3, -0.6, -0.7)..normalize();

      for (final face in sortedFaces) {
        final Offset a = projected[face.indices[0]];
        final Offset b = projected[face.indices[1]];
        final Offset c = projected[face.indices[2]];
        final double cross =
            (b.dx - a.dx) * (c.dy - a.dy) - (b.dy - a.dy) * (c.dx - a.dx);

        final idx = face.indices;
        // Keep edge overlay clean in solid mode by only drawing front-face edges.
        if (cross <= 0) {
          for (int i = 0; i < idx.length; i++) {
            final int from = idx[i];
            final int to = idx[(i + 1) % idx.length];
            final int lo = from < to ? from : to;
            final int hi = from < to ? to : from;
            visibleEdges.add(lo * 100 + hi);
          }
        }

        final Path path = Path()
          ..moveTo(projected[idx[0]].dx, projected[idx[0]].dy);
        for (int i = 1; i < idx.length; i++) {
          path.lineTo(projected[idx[i]].dx, projected[idx[i]].dy);
        }
        path.close();

        // Lighting via face-normal · light direction.
        final vm.Vector3 normal = (transformed[idx[1]] - transformed[idx[0]])
            .cross(transformed[idx[2]] - transformed[idx[0]]);
        normal.normalize();
        final double brightness = (normal.dot(light) * 0.5 + 0.5).clamp(
          0.3,
          1.0,
        );

        final Color base = face.color;
        final Color lit = Color.fromARGB(
          base.a.toInt(),
          (base.r * brightness).round().clamp(0, 255),
          (base.g * brightness).round().clamp(0, 255),
          (base.b * brightness).round().clamp(0, 255),
        );

        canvas.drawPath(path, Paint()..color = lit);
      }
    }

    // --- Edges ---
    final Paint edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0xFF7FC8E8);
    for (final edge in _mesh.edges) {
      if (!wireframe) {
        final int lo = edge[0] < edge[1] ? edge[0] : edge[1];
        final int hi = edge[0] < edge[1] ? edge[1] : edge[0];
        if (!visibleEdges.contains(lo * 100 + hi)) continue;
      }
      canvas.drawLine(projected[edge[0]], projected[edge[1]], edgePaint);
    }

    // --- Axis indicator ---
    _drawAxisIndicator(canvas, size, finalOrientation);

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

  void _drawAxisIndicator(Canvas canvas, Size size, vm.Quaternion orientation) {
    final Offset origin = Offset(54, size.height - 54);
    const double axisLen = 30;

    // Build a rotation-only matrix for axis display.
    final vm.Matrix4 rotOnly = buildModelMatrix(
      orientation: orientation,
      scale: 1,
    );

    final axes = <vm.Vector3>[
      vm.Vector3(axisLen, 0, 0),
      vm.Vector3(0, axisLen, 0),
      vm.Vector3(0, 0, axisLen),
    ];
    final colors = [Colors.red, Colors.green, Colors.blue];
    final labels = ['X', 'Y', 'Z'];

    for (int i = 0; i < 3; i++) {
      final vm.Vector3 tip = rotOnly.transformed3(axes[i]);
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
      old.orientation != orientation ||
      old.rollZ != rollZ ||
      old.zoom != zoom ||
      old.wireframe != wireframe;
}
