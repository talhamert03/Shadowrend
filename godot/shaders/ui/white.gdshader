shader_type canvas_item;
// simge maskesi: yalnız saydamlık kullanılır, renk beyaz
void fragment() { COLOR = vec4(1.0, 0.97, 0.9, texture(TEXTURE, UV).a * COLOR.a); }
