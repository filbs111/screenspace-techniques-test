precision mediump float;
uniform vec2 uScreenDelta;
uniform sampler2D uSampler;
uniform float uInvGamma;
varying vec2 vTextureCoord;

void main(void) {

    vec3 inputColor = vec3(0.0);

    vec3 centreColor = texture2D(uSampler, vTextureCoord).rgb;

    //simple 5x5 not separated blur (inefficient!)
    float totalWeight = 0.0;    //could be 4th component of colour vec
    for (float ii=-2.0;ii<=2.1;ii+=1.0){
        for (float jj=-2.0;jj<=2.1;jj+=1.0){
            vec3 sampleColor = texture2D(uSampler, vTextureCoord+uScreenDelta*vec2(ii,jj)).rgb;
            vec3 colorDifference = sampleColor-centreColor;
            float thisWeight = exp(-10.0*dot(colorDifference,colorDifference)); //gauss distance falloff could go here
            inputColor+= thisWeight*sampleColor;
            totalWeight+= thisWeight;
        }
    }
    inputColor/=totalWeight;

    gl_FragColor = vec4( pow(vec3(inputColor),vec3(uInvGamma)), 1.0);
}