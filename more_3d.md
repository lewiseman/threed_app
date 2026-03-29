Matrix3 — Right now the axis indicator builds a full Matrix4 just to rotate 3 points. Matrix3 is a pure rotation matrix — lighter and semantically clearer for that job.

Plane — A Plane is defined by a normal + distance. You're doing back-face culling with a screen-space cross product hack right now. A proper Plane in world space (built from the face normal and a vertex) is more correct and extends naturally to frustum clipping.

Ray — Origin + direction. This unlocks touch picking: casting a ray from the tap position through the projection plane into 3D space to detect which face the user tapped. Essential for any interactive future shapes.

Aabb3 (Axis-Aligned Bounding Box) — A tight box around each mesh. Useful for fast rejection before per-face rendering, and for framing any mesh correctly on screen regardless of shape/size.

Frustum — Built from a projection matrix. Once you have more than one object or large meshes, Frustum.containsSphere() / containsAabb3() lets you skip rendering objects entirely outside the camera view.

Slerp (via Quaternion.slerp) — You're currently applying raw momentum steps. Using Quaternion.slerp between the current orientation and a target gives buttery smooth interpolated animation instead of linear decay.

The most immediately impactful ones for this widget: Matrix3 (clean up axis indicator), Plane (proper culling), and Quaternion.slerp (smooth momentum). Want me to apply any of these?