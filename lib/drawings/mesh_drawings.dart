import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vector_math/vector_math.dart' as vm;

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

  List<vm.Vector3> transformVertices(vm.Matrix4 model) {
    return vertices.map((v) => model.transformed3(v)).toList(growable: false);
  }
}

class MeshDrawing {
  MeshDrawing({required this.name, required this.mesh});

  final String name;
  final Mesh mesh;
}

class MeshDrawings {
  static final MeshDrawing cube = MeshDrawing(
    name: 'Cube',
    mesh: _buildCube(half: 80),
  );

  static final MeshDrawing car = MeshDrawing(name: 'Car', mesh: _buildCar());

  static final MeshDrawing clock = MeshDrawing(
    name: 'Clock',
    mesh: _buildClock(),
  );

  static final MeshDrawing laptop = MeshDrawing(
    name: 'Laptop',
    mesh: _buildLaptop(),
  );

  static List<MeshDrawing> get all => [car, clock, laptop, cube];

  static Mesh _buildCube({double half = 80}) {
    final double h = half;
    return Mesh(
      vertices: [
        vm.Vector3(-h, -h, -h),
        vm.Vector3(h, -h, -h),
        vm.Vector3(h, h, -h),
        vm.Vector3(-h, h, -h),
        vm.Vector3(-h, -h, h),
        vm.Vector3(h, -h, h),
        vm.Vector3(h, h, h),
        vm.Vector3(-h, h, h),
      ],
      edges: const [
        [0, 1],
        [1, 2],
        [2, 3],
        [3, 0],
        [4, 5],
        [5, 6],
        [6, 7],
        [7, 4],
        [0, 4],
        [1, 5],
        [2, 6],
        [3, 7],
      ],
      faces: const [
        Face([0, 1, 2, 3], Color.fromARGB(204, 104, 92, 191)),
        Face([5, 4, 7, 6], Color.fromARGB(204, 61, 158, 98)),
        Face([4, 0, 3, 7], Color.fromARGB(204, 179, 93, 74)),
        Face([1, 5, 6, 2], Color(0xCC2E6680)),
        Face([4, 5, 1, 0], Color(0xCC6FB0D0)),
        Face([3, 2, 6, 7], Color(0xCC1F4F66)),
      ],
    );
  }

  static Mesh _buildCar() {
    final List<vm.Vector3> vertices = [];
    final List<List<int>> edges = [];
    final List<Face> faces = [];

    _addBox(
      vertices: vertices,
      edges: edges,
      faces: faces,
      minX: -96,
      maxX: 96,
      minY: -6,
      maxY: 20,
      minZ: -46,
      maxZ: 46,
      color: const Color(0xFFC73737),
    );

    _addBox(
      vertices: vertices,
      edges: edges,
      faces: faces,
      minX: -72,
      maxX: 72,
      minY: -28,
      maxY: 6,
      minZ: -30,
      maxZ: 30,
      color: const Color(0xFFDE4A4A),
    );

    _addBox(
      vertices: vertices,
      edges: edges,
      faces: faces,
      minX: -44,
      maxX: 44,
      minY: -44,
      maxY: -16,
      minZ: -24,
      maxZ: 24,
      color: const Color(0xFFE96363),
    );

    _addBox(
      vertices: vertices,
      edges: edges,
      faces: faces,
      minX: -34,
      maxX: 34,
      minY: -30,
      maxY: -8,
      minZ: 30,
      maxZ: 42,
      color: const Color(0xFF8FC5E2),
    );

    _addBox(
      vertices: vertices,
      edges: edges,
      faces: faces,
      minX: -34,
      maxX: 34,
      minY: -30,
      maxY: -8,
      minZ: -42,
      maxZ: -30,
      color: const Color(0xFF8FC5E2),
    );

    for (final double wheelX in [-72, 72]) {
      for (final double wheelZ in [-34, 34]) {
        _addCylinderX(
          vertices: vertices,
          edges: edges,
          faces: faces,
          center: vm.Vector3(wheelX, 26, wheelZ),
          radius: 16,
          length: 16,
          segments: 18,
          color: const Color(0xFF2E333A),
        );

        _addCylinderX(
          vertices: vertices,
          edges: edges,
          faces: faces,
          center: vm.Vector3(wheelX, 26, wheelZ),
          radius: 7,
          length: 17.5,
          segments: 12,
          color: const Color(0xFFB4BCC5),
        );
      }
    }

    return Mesh(vertices: vertices, edges: edges, faces: faces);
  }

  static Mesh _buildClock() {
    final List<vm.Vector3> vertices = [];
    final List<List<int>> edges = [];
    final List<Face> faces = [];

    const int sides = 28;
    const double radius = 78;
    const double halfDepth = 12;
    const double frameInset = 10;

    for (int i = 0; i < sides; i++) {
      final double angle = -math.pi / 2 + i * (2 * math.pi / sides);
      final double x = math.cos(angle) * radius;
      final double y = math.sin(angle) * radius;
      vertices.add(vm.Vector3(x, y, -halfDepth));
    }

    for (int i = 0; i < sides; i++) {
      final double angle = -math.pi / 2 + i * (2 * math.pi / sides);
      final double x = math.cos(angle) * radius;
      final double y = math.sin(angle) * radius;
      vertices.add(vm.Vector3(x, y, halfDepth));
    }

    for (int i = 0; i < sides; i++) {
      final int next = (i + 1) % sides;
      edges.add([i, next]);
      edges.add([i + sides, next + sides]);
      edges.add([i, i + sides]);
      faces.add(
        Face([i, next, next + sides, i + sides], const Color(0xFF274A78)),
      );
    }

    final List<int> frontFace = List<int>.generate(sides, (i) => i);
    final List<int> backFace = List<int>.generate(
      sides,
      (i) => sides + (sides - 1 - i),
    );
    faces.add(Face(frontFace, const Color(0xFFE7EEF7)));
    faces.add(Face(backFace, const Color(0xFF5B8FD9)));

    _addBox(
      vertices: vertices,
      edges: edges,
      faces: faces,
      minX: -8,
      maxX: 10,
      minY: -12,
      maxY: 42,
      minZ: halfDepth + 1,
      maxZ: halfDepth + 5,
      color: const Color(0xFF2C3138),
    );

    _addBox(
      vertices: vertices,
      edges: edges,
      faces: faces,
      minX: -6,
      maxX: 50,
      minY: -6,
      maxY: 8,
      minZ: halfDepth + 6,
      maxZ: halfDepth + 9,
      color: const Color(0xFFB63A3A),
    );

    _addBox(
      vertices: vertices,
      edges: edges,
      faces: faces,
      minX: -6,
      maxX: 6,
      minY: -6,
      maxY: 6,
      minZ: halfDepth + 9,
      maxZ: halfDepth + 12,
      color: const Color(0xFFD8B25E),
    );

    for (int i = 0; i < 12; i++) {
      final double angle = -math.pi / 2 + i * (math.pi / 6);
      final double outerRadius = radius - 8;
      final double innerRadius = radius - frameInset - (i % 3 == 0 ? 10 : 4);

      final int start = vertices.length;
      final vm.Vector3 outer = vm.Vector3(
        math.cos(angle) * outerRadius,
        math.sin(angle) * outerRadius,
        halfDepth + 0.6,
      );
      final vm.Vector3 inner = vm.Vector3(
        math.cos(angle) * innerRadius,
        math.sin(angle) * innerRadius,
        halfDepth + 0.6,
      );

      vertices.addAll([
        outer + vm.Vector3(-1.8, -1.8, 0),
        outer + vm.Vector3(1.8, 1.8, 0),
        inner + vm.Vector3(1.8, 1.8, 0),
        inner + vm.Vector3(-1.8, -1.8, 0),
      ]);
      edges.addAll([
        [start, start + 1],
        [start + 1, start + 2],
        [start + 2, start + 3],
        [start + 3, start],
      ]);
      faces.add(
        Face([start, start + 1, start + 2, start + 3], const Color(0xFF6F6250)),
      );
    }

    return Mesh(vertices: vertices, edges: edges, faces: faces);
  }

  static Mesh _buildLaptop() {
    final List<vm.Vector3> vertices = [];
    final List<List<int>> edges = [];
    final List<Face> faces = [];

    _addBox(
      vertices: vertices,
      edges: edges,
      faces: faces,
      minX: -88,
      maxX: 88,
      minY: 24,
      maxY: 38,
      minZ: -58,
      maxZ: 62,
      color: const Color(0xFF798693),
    );

    _addBox(
      vertices: vertices,
      edges: edges,
      faces: faces,
      minX: -66,
      maxX: 66,
      minY: 10,
      maxY: 22,
      minZ: -46,
      maxZ: 50,
      color: const Color(0xFF515A66),
    );

    _addBox(
      vertices: vertices,
      edges: edges,
      faces: faces,
      minX: -6,
      maxX: 6,
      minY: 23,
      maxY: 27,
      minZ: -6,
      maxZ: 10,
      color: const Color(0xFFCFD7DC),
    );

    _addBox(
      vertices: vertices,
      edges: edges,
      faces: faces,
      minX: -72,
      maxX: 72,
      minY: -84,
      maxY: 18,
      minZ: 40,
      maxZ: 48,
      color: const Color(0xFF444C56),
    );

    _addBox(
      vertices: vertices,
      edges: edges,
      faces: faces,
      minX: -62,
      maxX: 62,
      minY: -74,
      maxY: 8,
      minZ: 31,
      maxZ: 39,
      color: const Color(0xFF6EB7E0),
    );

    _addBox(
      vertices: vertices,
      edges: edges,
      faces: faces,
      minX: -4,
      maxX: 4,
      minY: -86,
      maxY: -74,
      minZ: 40,
      maxZ: 48,
      color: const Color(0xFFB1BBC3),
    );

    return Mesh(vertices: vertices, edges: edges, faces: faces);
  }

  static void _addCylinderX({
    required List<vm.Vector3> vertices,
    required List<List<int>> edges,
    required List<Face> faces,
    required vm.Vector3 center,
    required double radius,
    required double length,
    required int segments,
    required Color color,
  }) {
    final int start = vertices.length;
    final double halfLen = length / 2;

    for (int i = 0; i < segments; i++) {
      final double angle = i * (2 * math.pi / segments);
      final double y = center.y + math.cos(angle) * radius;
      final double z = center.z + math.sin(angle) * radius;
      vertices.add(vm.Vector3(center.x - halfLen, y, z));
    }

    for (int i = 0; i < segments; i++) {
      final double angle = i * (2 * math.pi / segments);
      final double y = center.y + math.cos(angle) * radius;
      final double z = center.z + math.sin(angle) * radius;
      vertices.add(vm.Vector3(center.x + halfLen, y, z));
    }

    for (int i = 0; i < segments; i++) {
      final int next = (i + 1) % segments;
      final int left = start + i;
      final int leftNext = start + next;
      final int right = start + segments + i;
      final int rightNext = start + segments + next;

      edges.add([left, leftNext]);
      edges.add([right, rightNext]);
      edges.add([left, right]);
      faces.add(Face([left, leftNext, rightNext, right], color));
    }

    final List<int> leftCap = List<int>.generate(segments, (i) => start + i);
    final List<int> rightCap = List<int>.generate(
      segments,
      (i) => start + segments + (segments - 1 - i),
    );
    faces.add(Face(leftCap, color));
    faces.add(Face(rightCap, color));
  }

  static void _addBox({
    required List<vm.Vector3> vertices,
    required List<List<int>> edges,
    required List<Face> faces,
    required double minX,
    required double maxX,
    required double minY,
    required double maxY,
    required double minZ,
    required double maxZ,
    required Color color,
  }) {
    final int start = vertices.length;
    vertices.addAll([
      vm.Vector3(minX, minY, minZ),
      vm.Vector3(maxX, minY, minZ),
      vm.Vector3(maxX, maxY, minZ),
      vm.Vector3(minX, maxY, minZ),
      vm.Vector3(minX, minY, maxZ),
      vm.Vector3(maxX, minY, maxZ),
      vm.Vector3(maxX, maxY, maxZ),
      vm.Vector3(minX, maxY, maxZ),
    ]);

    edges.addAll([
      [start, start + 1],
      [start + 1, start + 2],
      [start + 2, start + 3],
      [start + 3, start],
      [start + 4, start + 5],
      [start + 5, start + 6],
      [start + 6, start + 7],
      [start + 7, start + 4],
      [start, start + 4],
      [start + 1, start + 5],
      [start + 2, start + 6],
      [start + 3, start + 7],
    ]);

    faces.addAll([
      Face([start, start + 1, start + 2, start + 3], color),
      Face([start + 5, start + 4, start + 7, start + 6], color),
      Face([start + 4, start, start + 3, start + 7], color),
      Face([start + 1, start + 5, start + 6, start + 2], color),
      Face([start + 4, start + 5, start + 1, start], color),
      Face([start + 3, start + 2, start + 6, start + 7], color),
    ]);
  }
}
