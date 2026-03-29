import 'package:flutter/material.dart';
import 'package:threed_app/3d_view2.dart';
import 'package:threed_app/drawings/mesh_drawings.dart';
import 'package:threed_app/one/one.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '3D Perspective Projection',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.cyan,
          brightness: Brightness.dark,
        ),
      ),
      // home: OneView(),
      home: PerspectiveCubeView(
        drawing: MeshDrawings.clock,
      ),
    );
  }
}
