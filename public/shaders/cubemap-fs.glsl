precision mediump float;
	
varying vec3 vPos;
uniform samplerCube uSamplerCube;
uniform vec3 uCentrePos;

void main(void) {
    vec3 vPosOut = normalize(vPos);
    vPosOut += vec3(uCentrePos.x, -uCentrePos.y, -uCentrePos.z);
    
    gl_FragColor = textureCube(uSamplerCube, vPosOut);
}