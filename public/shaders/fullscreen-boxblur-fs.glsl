precision mediump float;
uniform vec2 uScreenDelta;
uniform sampler2D uSampler;
uniform float uInvGamma;
varying vec2 vTextureCoord;

void main(void) {

    vec3 inputColor = vec3(0.0);
    //simple 5x5 not separated blur (inefficient!)
    for (float ii=-2.0;ii<=2.1;ii+=1.0){
        for (float jj=-2.0;jj<=2.1;jj+=1.0){
            inputColor+= texture2D(uSampler, vTextureCoord+uScreenDelta*vec2(ii,jj)).rgb;
        }
    }
    inputColor/=25.0;

    gl_FragColor = vec4( pow(vec3(inputColor),vec3(uInvGamma)), 1.0);
}