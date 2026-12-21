shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float blur_radius = 2.0;
uniform float darkness = 0.15;
uniform float desaturation = 0.15;
void fragment() {
 vec3 c = vec3(0.0);
 float total = 0.0;
 for (int x=-4; x<=4; x++) {
  for (int y=-4; y<=4; y++) {
   vec2 o = vec2(float(x),float(y));
   float w = exp(-dot(o,o)/8.0);
   c += texture(screen_texture, SCREEN_UV + o * SCREEN_PIXEL_SIZE * blur_radius).rgb*w;
   total += w;
  }
 }
 c /= total;
 COLOR = vec4(mix(c,vec3(dot(c,vec3(0.299,0.587,0.114))),desaturation)*(1.0-darkness),1.0);
}
