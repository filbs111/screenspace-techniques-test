#extension GL_OES_standard_derivatives : enable

precision mediump float;
//uniform mat4 uPMatrix;
uniform sampler2D uSampler;
varying vec2 vTextureCoord;

void main(void) {
    float initialDepth = texture2D(uSampler, vTextureCoord).r;
    
    //get screen depth derivative. TODO work out derivative of real depth, corresponding world normal
    float xDeriv = dFdx(initialDepth);
    float yDeriv = dFdy(initialDepth);

    vec3 falseColor = vec3(initialDepth, 10.0*xDeriv+0.5, 10.0*yDeriv+0.5);
    gl_FragColor = vec4( falseColor, 1.0);
}