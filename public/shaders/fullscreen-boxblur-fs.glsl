precision mediump float;
uniform vec2 uScreenDelta;
uniform sampler2D uSampler;
uniform sampler2D uSamplerColors;
uniform float uInvGamma;
varying vec2 vTextureCoord;

void main(void) {

    vec4 color = texture2D(uSamplerColors, vTextureCoord);

    vec3 ssaoColor = vec3(0.0);
    //simple 5x5 not separated blur (inefficient!)
    for (float ii=-2.0;ii<=2.1;ii+=1.0){
        for (float jj=-2.0;jj<=2.1;jj+=1.0){
            ssaoColor+= texture2D(uSampler, vTextureCoord+uScreenDelta*vec2(ii,jj)).rgb;
        }
    }
    ssaoColor/=25.0;

    gl_FragColor = color * vec4( pow(vec3(ssaoColor),vec3(uInvGamma)), 1.0);
}