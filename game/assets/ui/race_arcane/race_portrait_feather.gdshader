shader_type canvas_item;
render_mode unshaded;

void fragment() {
    vec4 portrait = texture(TEXTURE, UV);
    // Keep the portrait clearly readable. Only soften the crop edge itself and the lower caption fade.
    float fade_left = smoothstep(0.0, 0.045, UV.x);
    float fade_right = 1.0 - smoothstep(0.955, 1.0, UV.x);
    float fade_top = smoothstep(0.0, 0.075, UV.y);
    float fade_bottom = 1.0 - smoothstep(0.90, 1.0, UV.y);
    float alpha_mask = fade_left * fade_right * fade_top * fade_bottom;
    COLOR = vec4(portrait.rgb, portrait.a * alpha_mask);
}
