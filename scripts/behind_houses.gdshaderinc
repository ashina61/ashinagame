// Whoever walks behind a house is hidden by it. The houses are painted on the ground, so
// assets/map/city_cover_<n>.png (tools/gorsel/sehir3d/oyuna.py siper) tells for every spot how
// high the town stands there: red before this stage, green after it, blue the Divan level at
// which the one becomes the other. A house covers a figure when its own foot is nearer to us.
uniform sampler2D cover : filter_nearest, repeat_disable;
uniform float level = 1.0;
// Where the picture lies on the town: left, top, width, height.
uniform vec4 area = vec4(-1240.0, -1170.0, 2480.0, 2240.0);
// Shadows lie on the ground: any roof hides them.
uniform bool flat_things = false;
varying vec2 at;
varying float foot;

// For vertex(): only that function may write what fragment() reads.
#define STANDS at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; foot = MODEL_MATRIX[3].y;

// True where a house stands before the figure.
bool hidden() {
	vec2 uv = (at - area.xy) / area.zw;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return false;
	}
	vec3 c = texture(cover, uv).rgb * 255.0;
	float high = c.b > 0.5 && level < c.b - 0.5 ? c.r : c.g;
	return at.y + high > (flat_things ? at.y + 2.0 : foot + 4.0);
}
