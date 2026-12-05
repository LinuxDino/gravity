shader_type sky;
// Procedural starfield sky. Static (no TIME), so radiance is baked once.
#include "res://shaders/include/starfield.gdshaderinc"

void sky() {
	COLOR = starfield(EYEDIR);
}
