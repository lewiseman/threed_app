# PerspectiveCubeView Deep Dive

This guide explains exactly how your 3D viewer works and how to build one yourself from zero.

It is based on:

- `lib/3d_view2.dart`
- `lib/drawings/mesh_drawings.dart`

You can read this top-to-bottom as a tutorial and then use the final checklist to reimplement it independently.

---

## 1) Mental model: what this widget actually is

`PerspectiveCubeView` is a custom software 3D renderer drawn inside Flutter's 2D canvas.

It is **not** using OpenGL/Metal/SceneKit/Flame.

Pipeline:

1. Start with a 3D mesh (vertices, faces, edges).
2. Apply model transform (rotation + zoom).
3. Project transformed 3D points to 2D screen coordinates.
4. Draw filled polygons in sorted order.
5. Draw visible edges.
6. Draw UI controls and axis helper.

So the widget is a tiny 3D engine built using:

- Flutter widgets for interaction/UI
- vector_math quaternions/matrices for 3D math
- CustomPainter for rasterization

---

## 2) File responsibilities

### `lib/drawings/mesh_drawings.dart`

This is your geometry library.

Key types:

- `Face(indices, color)`: one polygon and its base color
- `Mesh(vertices, edges, faces)`: complete shape
- `MeshDrawing(name, mesh)`: named mesh for UI and rendering
- `MeshDrawings`: factory/static catalog (car, clock, laptop, cube)

Key helpers:

- `_addBox(...)`: appends a cuboid to a mesh under construction
- `_addCylinderX(...)`: appends a cylinder aligned to the X axis

### `lib/3d_view2.dart`

This is your viewer and renderer.

Main pieces:

- Math helpers: `buildModelMatrix`, `perspectiveProject`
- Widget/state: `PerspectiveCubeView` + `_PerspectiveCubeViewState`
- Painter: `_PerspectiveCubePainter`

---

## 3) Coordinate systems you are using

You effectively use three spaces:

1. **Model space**

- Raw mesh coordinates from `mesh_drawings.dart`
- Example: wheel center at around `(x, y, z) = (-72, 26, -34)`

2. **World/view space (after model transform)**

- Apply orientation quaternion + scale
- Produced by `buildModelMatrix` + `mesh.transformVertices(...)`

3. **Screen space (2D)**

- `perspectiveProject(...)` maps `(x, y, z)` to `(dx, dy)`
- Then `Canvas` draws lines/polygons

Important sign conventions in your code:

- Increasing `x` goes right on screen
- Increasing `y` goes down on screen (Flutter canvas convention)
- `z` controls depth and perspective scaling

---

## 4) Mesh format in detail

A mesh is:

- `vertices: List<Vector3>`
- `edges: List<List<int>>` where each item is `[a, b]`
- `faces: List<Face>` where `Face.indices` indexes into vertices

### Why both edges and faces?

- Faces are needed for solid rendering + lighting.
- Edges are needed for wireframe and edge overlays.

### Face winding order

Your rendering assumes consistent winding when computing normal and culling-like edge visibility logic.

If a face looks inverted or lighting is weird:

- Reverse index order of that face.

---

## 5) Math core

### 5.1 Quaternion orientation

State stores rotation in `_orientation` (a quaternion), not Euler angles.

Why:

- Avoid gimbal lock
- Stable incremental rotation from drag gestures

Each pan update builds tiny quaternions:

- `qYaw` around Y axis
- `qPitch` around X axis

Then composes:

`_orientation = qYaw * qPitch * _orientation`

and normalizes.

### 5.2 Model matrix

`buildModelMatrix` creates one matrix containing:

- no translation (zero)
- quaternion rotation
- uniform scale (`zoom`)

So each vertex gets transformed once by:

`v' = M * v`

### 5.3 Perspective projection

Function:

`denom = focalLength - z`

`scale = focalLength / denom` (with a safety fallback)

`screenX = centerX + x * scale`

`screenY = centerY + y * scale`

Interpretation:

- Bigger `z` (closer to focal plane) -> bigger projected object
- Smaller `z` -> smaller projected object

`_focalLength = 400` controls perspective strength:

- Smaller focal length -> stronger perspective
- Larger focal length -> flatter look

---

## 6) Widget state and interaction

State fields in `_PerspectiveCubeViewState`:

- `_orientation`: current X/Y orientation
- `_rollZ`: extra Z roll from slider
- `_zoom`: scale slider
- `_wireframe`: rendering mode toggle
- `_velocityYaw`, `_velocityPitch`: inertial rotation speeds
- `_momentumController`: decay timer for inertial motion
- `_lastPan`: previous touch position

### Drag lifecycle

1. `onPanStart`

- Stop momentum animation
- Capture starting pointer

2. `onPanUpdate`

- Compute delta = current - previous
- Convert pixels to angle deltas
- Compose rotation quaternions into `_orientation`
- Estimate angular velocity from delta and frame time assumption (`0.016`)

3. `onPanEnd`

- Start momentum animation (`forward(from: 0)`)

### Momentum

In `_applyMomentum`:

- `t = 1 - controller.value` decays from 1 to 0
- multiply velocities by `t`
- apply small yaw/pitch step each tick

This gives a smooth ease-out spin after release.

---

## 7) Rendering path in `_PerspectiveCubePainter.paint`

### Step A: Build orientation

- Create `rollQuat` from Z slider
- Compose `finalOrientation = rollQuat * orientation`

### Step B: Transform all vertices

- Build model matrix with `finalOrientation` and `zoom`
- Transform every mesh vertex once

### Step C: Project to 2D

- Use `perspectiveProject` for every transformed vertex

### Step D: Solid faces

When not wireframe:

1. Sort faces by average transformed `z` (painter's algorithm style).
2. For each face:

- Build 2D path from projected points
- Compute face normal from transformed vertices
- Compute brightness using dot product against a light vector
- Multiply base color by brightness and fill polygon

Lighting formula used:

`brightness = clamp(normal · light * 0.5 + 0.5, 0.3, 1.0)`

So brightness is constrained to avoid fully black faces.

### Step E: Edge overlay

- In solid mode, only draw edges marked visible by the 2D cross test.
- In wireframe mode, draw all edges.

### Step F: Extras

- Axis indicator in lower-left
- Info text showing drawing name and controls

---

## 8) Why it can draw more than cubes

`PerspectiveCubeView` does not know shape specifics.

It only consumes:

- `drawing.mesh.vertices`
- `drawing.mesh.faces`
- `drawing.mesh.edges`

That means any mesh with valid indices can render:

- car
- round clock
- laptop
- future models

So the view is generic and reusable.

---

## 9) Build your own from scratch (step-by-step)

Use this sequence when rebuilding without copying.

### Phase 1: Minimal scaffold

1. Create `Face`, `Mesh`, `MeshDrawing` classes.
2. Create one simple mesh (cube) in a separate file.
3. Create a `StatefulWidget` with one `CustomPaint`.

Goal check:

- You can pass `MeshDrawing` into the widget.

### Phase 2: 3D transform + projection

1. Add quaternion orientation state.
2. Implement `buildModelMatrix(orientation, scale)`.
3. Implement `perspectiveProject(v, center, focalLength)`.
4. Transform and project all vertices.

Goal check:

- Draw points or wireframe lines only first.

### Phase 3: Interaction

1. Add `GestureDetector` pan handlers.
2. Convert drag delta to yaw/pitch angles.
3. Compose incremental quaternions into orientation.
4. Normalize after each update.

Goal check:

- Model rotates correctly with drag.

### Phase 4: Solid rendering

1. Draw polygon faces from projected points.
2. Sort faces by depth before drawing.
3. Add normal-based brightness lighting.

Goal check:

- Shape appears volumetric with shading.

### Phase 5: UX polish

1. Add roll and zoom sliders.
2. Add wireframe toggle.
3. Add reset button.
4. Add momentum animation.
5. Add axis indicator and info text.

Goal check:

- Viewer feels interactive and robust.

### Phase 6: Shape library

1. Move mesh definitions to separate file.
2. Add shape builders (`_addBox`, `_addCylinderX`).
3. Add multiple drawings and switch between them.

Goal check:

- One renderer supports many models.

---

## 10) Common mistakes and fixes

### Mistake: shape explodes or connects wrong points

Cause:

- bad face/edge indices

Fix:

- verify every index is in `[0, vertices.length - 1]`
- validate each face has at least 3 points

### Mistake: face lighting looks flipped

Cause:

- winding order inconsistent

Fix:

- reverse that face index order

### Mistake: jittery momentum

Cause:

- velocity estimation too large

Fix:

- reduce drag-to-angle multiplier (`0.007`)
- clamp velocity max

### Mistake: projection blow-up near camera

Cause:

- denominator approaches zero

Fix:

- keep denominator guard (already present)
- optionally clip vertices/faces behind near plane

### Mistake: overdraw artifacts

Cause:

- painter's algorithm limitations on intersecting geometry

Fix:

- keep meshes mostly non-self-intersecting
- if needed, implement Z-buffer style rasterization (much more complex)

---

## 11) Performance notes

Current complexity per frame is roughly:

- Transform: O(V)
- Projection: O(V)
- Face sort: O(F log F)
- Face draw + edge draw: O(F + E)

For your current meshes this is fine on modern devices.

If models get very dense:

- reduce face count for mobile
- cache immutable topology
- avoid rebuilding temporary lists when not needed

---

## 12) Extension ideas (next-level)

1. Add drawing picker dropdown in the controls area.
2. Add near/far clipping.
3. Add per-face specular highlights.
4. Add auto-rotate mode.
5. Add tap-to-focus and inertia damping.
6. Add mesh import from JSON.

---

## 13) Reimplementation checklist (quick self-test)

If you can do all items below from memory, you own the system:

- I can define `Mesh` with vertices, edges, faces.
- I can apply quaternion rotation and scale via matrix.
- I can perspective-project a 3D point onto canvas.
- I can rotate model by drag using yaw/pitch quaternions.
- I can render sorted filled faces with normal-based lighting.
- I can overlay wireframe edges.
- I can add momentum with decaying velocity.
- I can plug any shape by passing a different `MeshDrawing`.

---

## 14) Tiny coding exercises

1. Change focal length from 400 to 250 and observe distortion.
2. Invert one face winding and inspect lighting artifact, then fix it.
3. Add a new wheel count variant to the car and compare silhouette.
4. Build a simple sphere-like mesh from latitude/longitude bands.
5. Add keyboard shortcuts:

- `W` toggle wireframe
- `R` reset view

---

## 15) Summary

Your code already has a clean architecture:

- mesh definitions are isolated
- renderer is generic
- interaction is physically intuitive

That is exactly the right foundation for learning 3D graphics in Flutter.

If you want, the next document I can generate is a second guide focused only on **mesh authoring patterns** (how to design shapes quickly with helper generators).
