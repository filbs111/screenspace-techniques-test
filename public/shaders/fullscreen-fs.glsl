precision mediump float;
	
varying vec2 vTextureCoord;
uniform sampler2D uSampler;

void main(void) {
    gl_FragColor = texture2D(uSampler, vTextureCoord); // + vec4(0.0,0.0,1.0,0.0); //add to check is rendering via this route
}