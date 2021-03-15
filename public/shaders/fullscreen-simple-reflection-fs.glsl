precision mediump float;
uniform mat4 uPMatrix;
uniform sampler2D uSampler; //TODO don't use this.
uniform sampler2D uSamplerColors;
uniform sampler2D uSamplerNorms;
uniform samplerCube uSamplerCube;

uniform mat3 uRotationMat;

varying vec2 vTextureCoord;

vec3 worldCoordsFromScreen(in vec3 inputvec){
    vec3 scaledInput = inputvec*2.0 - vec3(1.0);  //  depthVal, 
    float trueDepth = uPMatrix[3][2] / ( scaledInput.z * uPMatrix[2][3] - uPMatrix[2][2]);
    vec2 modifiedTexCoord = vec2( 1.0/uPMatrix[0][0], 1.0/uPMatrix[1][1]) * scaledInput.xy;
    vec3 screenDirection = vec3( modifiedTexCoord, 1.0);
    return screenDirection*trueDepth;
}

void main(void) {
    vec4 initialColor = texture2D(uSamplerColors, vTextureCoord);

    float initialDepth = texture2D(uSampler, vTextureCoord).r;

    vec3 surfNorm = 2.0*texture2D(uSamplerNorms, vTextureCoord).xyz - vec3(1.0);
    surfNorm*=vec3(-1.0,-1.0,1.0);

    vec3 screenCoords = vec3(vTextureCoord, initialDepth);

    vec3 worldCoords = worldCoordsFromScreen(screenCoords);

    //TODO simplify above. should be ~1 line (currently copied from ssr shaders)
//TODO should have knowledge of camera orientation, or normals should be in world space. 

    //reflect view direction by surface normal. 

    //worldCoords is vector to point. to reflect this, add normal*2*(vector dot normal)

    float vecDotNormal = dot(worldCoords, surfNorm);
    vec3 reflectedVector = worldCoords - 2.0*surfNorm*vecDotNormal;

    // reflectedVector *= vec3(1.0,-1.0,-1.0);   //??
    reflectedVector *= vec3(-1.0,-1.0,1.0);   //??

    reflectedVector = uRotationMat * reflectedVector;
    reflectedVector *= vec3(1.0,-1.0,1.0);   //??



    //some multiplier to decide how much to weight.
    //this is 1 for glancing, 0 for back reflection
    //TODO go to 0 reflection sooner - can reduce artifacts, max ray steps
    float weighting =  1.0 + (vecDotNormal / length(worldCoords));

    // weighting = pow(weighting,3.0); //drop weighting faster for non-glancing reflections
    // weighting*=0.6;    //reduce max reflectivity

    // weighting = max(0.0, weighting*10.0 - 19.0);  //map from 1.9 to 2.0 to 0.0 to 1.0
    // weighting = max(0.0, weighting*2. - 1.); 
    weighting = max(0.0, weighting*3.8 - 2.8); 
    // weighting = max(0.0, weighting);

    // weighting = pow(weighting,5.0); //drop weighting faster for non-glancing reflections
    weighting*=0.5;    //reduce max reflectivity

    //find direction in screen space. easy way: displace by small amount, take difference. step by pixels in screen space
    // (TODO simplify maths)

    vec4 reflectedColor = textureCube(uSamplerCube, reflectedVector);

    gl_FragColor = initialColor*(1.0-weighting) + reflectedColor*weighting;
    // gl_FragColor = reflectedColor;
    // gl_FragColor = (0.15*reflectedColor + 0.85*initialColor);
    // gl_FragColor = initialColor;
}