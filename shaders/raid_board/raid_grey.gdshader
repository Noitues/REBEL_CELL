shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Blocking for the raid's pictures: three hard greys, and what is a sign on a machine stays its flat colour (raid_grey.gd).
uniform float tone = 0.6;
uniform vec3 sign_color : source_color = vec3(1.0, 0.27, 0.2);
varying vec3 at;
varying float sign_part;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sign_part = COLOR.a > 0.12 && COLOR.a < 0.87 ? 1.0 : 0.0;
}

void fragment() {
	vec3 way = normalize(cross(dFdy(at), dFdx(at)));
	if (dot(way, INV_VIEW_MATRIX[2].xyz) < 0.0) way = -way;
	float lit = dot(way, normalize(vec3(-0.45, 0.8, 0.4)));
	vec3 grey = vec3(tone * (lit > 0.62 ? 1.0 : (lit > 0.1 ? 0.6 : 0.3)));
	ALBEDO = sign_part > 0.5 ? sign_color : grey * grey;
}
