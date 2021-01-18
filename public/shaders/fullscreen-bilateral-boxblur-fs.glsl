precision mediump float;
uniform vec2 uScreenDelta;
uniform sampler2D uSampler;
uniform sampler2D uSamplerColors;
uniform float uInvGamma;
varying vec2 vTextureCoord;

void main(void) {

    vec3 inputColor = vec3(0.0);

    vec4 color = texture2D(uSamplerColors, vTextureCoord);

    vec4 centreSsaoColor = texture2D(uSampler, vTextureCoord);

    //simple 5x5 not separated blur (inefficient!)
    float totalWeight = 0.0;    //could be 4th component of colour vec
    for (float ii=-2.0;ii<=2.1;ii+=1.0){
        for (float jj=-2.0;jj<=2.1;jj+=1.0){
            vec4 sampleColor = texture2D(uSampler, vTextureCoord+uScreenDelta*vec2(ii,jj));
            vec4 colorDifference = sampleColor-centreSsaoColor;
            colorDifference.w*=50.0;    //increase infulence of depth difference. if too high, will cause banding
                                        //no effect unless variable depth was written in previous drawing phase
            float thisWeight = exp(-4.0*dot(colorDifference,colorDifference)); //gauss distance falloff could go here
            inputColor+= thisWeight*sampleColor.xyz;
            totalWeight+= thisWeight;
        }
    }
    inputColor/=totalWeight;

    gl_FragColor = color*vec4( pow(vec3(inputColor),vec3(uInvGamma)), 1.0);
}