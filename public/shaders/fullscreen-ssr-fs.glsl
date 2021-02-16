precision mediump float;
uniform mat4 uPMatrix;
uniform vec2 uScreenDelta;
uniform sampler2D uSampler;
uniform sampler2D uSamplerNorms;
uniform sampler2D uSamplerColors;
varying vec2 vTextureCoord;

vec3 worldCoordsFromScreen(in vec3 inputvec){
    vec3 scaledInput = inputvec*2.0 - vec3(1.0);  //  depthVal, 
    float trueDepth = uPMatrix[3][2] / ( scaledInput.z * uPMatrix[2][3] - uPMatrix[2][2]);
    vec2 modifiedTexCoord = vec2( 1.0/uPMatrix[0][0], 1.0/uPMatrix[1][1]) * scaledInput.xy;
    vec3 screenDirection = vec3( modifiedTexCoord, 1.0);
    return screenDirection*trueDepth;
}

vec3 screenCoordsFromWorld(in vec3 inputvec){
    vec2 texCoords = vec2(uPMatrix[0][0], uPMatrix[1][1])*(inputvec.xy/inputvec.z)*0.5 + 0.5;

    // D*(m10 tc.z + m11) = (m00 tc.z + m01)
    // (D*m10 - m00) tc.z = m01-D*m11
    // tc.z = (m01-D*m11) / (D*m10 - m00)
    //and m11 happens to be 0 so
    // tc.z = (m01) / (D*m10 - m00)
    //
    // therefore D = (m00 + m01/tc.z)/m10

    float depthVal = (uPMatrix[2][2] + uPMatrix[3][2]/inputvec.z)/uPMatrix[2][3];
    depthVal = depthVal*0.5 + 0.5;
    return vec3(texCoords, depthVal);
}


void main(void) {
    vec4 initialColor = texture2D(uSamplerColors, vTextureCoord);

    float initialDepth = texture2D(uSampler, vTextureCoord).r;

    vec3 surfNorm = 2.0*texture2D(uSamplerNorms, vTextureCoord).xyz - vec3(1.0);
    surfNorm*=vec3(-1.0,-1.0,1.0);

    vec3 screenCoords = vec3(vTextureCoord, initialDepth);

    vec3 worldCoords = worldCoordsFromScreen(screenCoords);

    //reflect view direction by surface normal. 

    //worldCoords is vector to point. to reflect this, add normal*2*(vector dot normal)

    float vecDotNormal = dot(worldCoords, surfNorm);
    vec3 reflectedVector = worldCoords - 2.0*surfNorm*vecDotNormal;

    //some multiplier to decide how much to weight.
    //this is 1 for glancing, 0 for back reflection
    //TODO go to 0 reflection sooner - can reduce artifacts, max ray steps
    float weighting =  1.0 + (vecDotNormal / length(worldCoords));
    weighting = pow(weighting,2.0); //drop weighting faster for non-glancing reflections
    weighting*=0.3;    //reduce max reflectivity

    //find direction in screen space. easy way: displace by small amount, take difference. step by pixels in screen space
    // (TODO simplify maths)

    float SMALL_NUMBER = 0.1;
    float SMALL_NUMBER_2 = 0.0001;

    vec3 screenCoordsDisplaced = screenCoordsFromWorld(worldCoords + SMALL_NUMBER*reflectedVector);
    vec3 displacement = screenCoordsDisplaced - screenCoords;
    float lenToNormaliseBy = length(vec3(displacement.xy / uScreenDelta,SMALL_NUMBER_2));   //avoid /0
    displacement/=lenToNormaliseBy;

    //step by displacement some number of times
    //steps limits distance in pixels between point of interest and reflected pixel.
    //TODO use screen delta
    vec3 currentScreenCoords = screenCoords;
    // vec4 reflectedColor = vec4(1.0,0.0,0.0,1.0);    //default to red for testing
    vec4 reflectedColor = vec4(0.0,0.0,0.0,1.0);
    for (int ii=0;ii<512;ii++){
        currentScreenCoords+=displacement;
        float depth = texture2D(uSampler, currentScreenCoords.xy).r;
        if (depth<currentScreenCoords.z){    // < or > ? 
            if (depth>currentScreenCoords.z-0.02){  //TODO decay instead of hard cutoff, or weight by
                reflectedColor = texture2D(uSamplerColors, currentScreenCoords.xy);
                    //TODO less colour if depth much different than current coords (suggests hitting backface) - or by comparing normal with ray direction
                    //TODO fade out near horizontal/backward rays (if glancing reflection, also should be limited pixel offset)
                    //TODO use more of initialColor when fade out reflected color
                // break;  //TODO allow continue if doesn't enter this if block, but should avoid collision with back of faces. 
                    //check surf normal and ray direction
                    //though maybe with only glancing reflections allowed, doesn't matter
            }
            break;
        }
    }

    gl_FragColor = initialColor*(1.0-weighting) + reflectedColor*weighting;
    // gl_FragColor = initialColor;
    // gl_FragColor = reflectedColor;
}