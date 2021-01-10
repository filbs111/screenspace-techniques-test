precision mediump float;
	
uniform sampler2D uSampler;
uniform float uInvGamma;
varying vec2 vTextureCoord;

void main(void) {
    vec3 inputColor = texture2D(uSampler, vTextureCoord).xyz;
    gl_FragColor = vec4( pow(vec3(inputColor),vec3(uInvGamma)), 1.0);
}