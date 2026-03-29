import 'package:flutter/material.dart';
import 'package:threed_app/drawings/mesh_drawings.dart';
import 'package:vector_math/vector_math.dart' as vm;

class OneView extends StatefulWidget {
  const OneView({super.key});

  @override
  State<OneView> createState() => _OneViewState();
}

class _OneViewState extends State<OneView> with SingleTickerProviderStateMixin {
  late vm.Quaternion _orientation;
  late AnimationController _momentumController;

  double _zoom = 1.0;
  double _previousZoom = 1.0;
  Offset? _lastPan;
  double _velocityYaw = 0;
  double _velocityPitch = 0;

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

  void _onScaleStart(ScaleStartDetails details) {
    _momentumController.stop();
    _previousZoom = _zoom;
    _lastPan = details.localFocalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final Offset prev = _lastPan ?? details.localFocalPoint;
    final Offset delta = details.localFocalPoint - prev;
    final double yawDelta = delta.dx * 0.007;
    final double pitchDelta = -delta.dy * 0.007;
    final vm.Quaternion qYaw = vm.Quaternion.axisAngle(
      vm.Vector3(0, 1, 0),
      yawDelta,
    );
    final vm.Quaternion qPitch = vm.Quaternion.axisAngle(
      vm.Vector3(1, 0, 0),
      pitchDelta,
    );
    setState(() {
      _zoom = (_previousZoom * details.scale).clamp(0.5, 3.0);
      _orientation = qYaw * qPitch * _orientation;
      _orientation.normalize();
    });
    _velocityYaw = yawDelta / 0.016;
    _velocityPitch = pitchDelta / 0.016;
    _lastPan = details.localFocalPoint;
  }

  void _onScaleEnd(ScaleEndDetails details) {
    _lastPan = null;
    _zoom = _zoom.clamp(0.5, 3.0);
    _momentumController.forward(from: 0);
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
          child: CustomPaint(
            painter: _PerspectivePainter(
              drawing: MeshDrawings.cube,
              orientation: _orientation,
              zoom: _zoom,
            ),
          ),
        ),
      ),
    );
  }
}

class _PerspectivePainter extends CustomPainter {
  final MeshDrawing drawing;
  final vm.Quaternion orientation;
  final double zoom;

  const _PerspectivePainter({
    required this.drawing,
    required this.orientation,
    required this.zoom,
  });

  static const double _focalLength = 500;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);

    // Build a single model matrix for all transforms.
    final vm.Matrix4 model = buildModelMatrix(
      orientation: orientation,
      scale: zoom,
    );

    // Transform all vertices at once.
    final List<vm.Vector3> transformed = drawing.mesh.transformVertices(model);

    // Project to 2D with perspective.
    final List<Offset> projected = transformed
        .map((v) => perspectiveProject(v, center, _focalLength))
        .toList(growable: false);

    final Paint edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0xFF7FC8E8);
    for (final edge in drawing.mesh.edges) {
      //   if (!wireframe) {
      //     final int lo = edge[0] < edge[1] ? edge[0] : edge[1];
      //     final int hi = edge[0] < edge[1] ? edge[1] : edge[0];
      //     if (!visibleEdges.contains(lo * 100 + hi)) continue;
      //   }
      canvas.drawLine(projected[edge[0]], projected[edge[1]], edgePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return true; // Always repaint for demonstration purposes.
  }
}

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
