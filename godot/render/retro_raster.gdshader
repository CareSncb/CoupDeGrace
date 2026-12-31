shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 raster_size = vec2(480.0, 270.0);
void fragment() {
    // Sample exactly one texel at each virtual-pixel centre, then use an RGB555 colour ramp.
    // The effect is drawn below the HUD/touch controls, with no change to physical coordinates.
    vec2 sample_uv = (floor(SCREEN_UV * raster_size) + vec2(0.5)) / raster_size;
    vec3 c = textureLod(screen_tex, sample_uv, 0.0).rgb;
    COLOR = vec4(floor(c * 31.0 + vec3(0.5)) / 31.0, 1.0);
}
