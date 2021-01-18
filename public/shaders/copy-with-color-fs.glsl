precision mediump float;
	
uniform sampler2D uSampler;
uniform sampler2D uSamplerColors;
uniform float uInvGamma;
varying vec2 vTextureCoord;

void main(void) {
    vec4 color = texture2D(uSamplerColors, vTextureCoord);
    vec3 ssaoColor = texture2D(uSampler, vTextureCoord).xyz;
    gl_FragColor = color * vec4( pow(vec3(ssaoColor),vec3(uInvGamma)), 1.0);
}