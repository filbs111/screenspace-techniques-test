#extension GL_OES_standard_derivatives : enable

precision mediump float;
uniform mat4 uPMatrix;
uniform vec2 uScreenDelta;
uniform sampler2D uSampler;
uniform sampler2D uSamplerNorms;
uniform sampler2D uSamplerColors;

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

//get screen depth derivative. TODO work out derivative of real depth, corresponding world normal
    float xDeriv = dFdx(initialDepth);
    float yDeriv = dFdy(initialDepth);

    //don't know which quadrant of 2x2 block of pixels are in. ie, should gradient be from x->x+deltax, or x-deltax to x?
    //guess doesn't make much difference, but for symmetry, go from x-deltax to x+deltax, double delta depth.

    //TODO store derivs as a texture when drawing to normal buffer? (sufficient precision?)

    float deltaX = uScreenDelta.x;
    float deltaY = uScreenDelta.y;
    vec3 xMinusCoord = vec3( vTextureCoord + vec2(-deltaX, 0.0) , initialDepth-xDeriv );
    vec3 xPlusCoord = vec3( vTextureCoord + vec2(deltaX, 0.0) , initialDepth+xDeriv );
    vec3 yMinusCoord = vec3( vTextureCoord + vec2(0.0, -deltaY) , initialDepth-yDeriv );
    vec3 yPlusCoord = vec3( vTextureCoord + vec2(0.0, deltaY) , initialDepth+yDeriv );

    vec3 xWorldSpaceDiff = worldCoordsFromScreen(xPlusCoord) - worldCoordsFromScreen(xMinusCoord);
    vec3 yWorldSpaceDiff = worldCoordsFromScreen(yPlusCoord) - worldCoordsFromScreen(yMinusCoord);
    
    //cross product to get a surface normal
    vec3 surfNorm = normalize(cross(xWorldSpaceDiff, yWorldSpaceDiff));

    // vec3 surfNorm = 2.0*texture2D(uSamplerNorms, vTextureCoord).xyz - vec3(1.0);
    // surfNorm*=vec3(-1.0,-1.0,1.0);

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
    
    // weighting = pow(weighting,3.0); //drop weighting faster for non-glancing reflections
    // weighting*=0.6;    //reduce max reflectivity

    // weighting = max(0.0, weighting*10.0 - 19.0);  //map from 1.9 to 2.0 to 0.0 to 1.0
    // weighting = max(0.0, weighting*2. - 1.); 
    weighting = weighting*3.8 - 2.8; 
    // weighting = max(0.0, weighting);

    if (weighting>0.0){
        

    // weighting = pow(weighting,5.0); //drop weighting faster for non-glancing reflections
    weighting*=0.5;    //reduce max reflectivity

    //find direction in screen space. easy way: displace by small amount, take difference. step by pixels in screen space
    // (TODO simplify maths)

    float SMALL_NUMBER = 0.1;
    float SMALL_NUMBER_2 = 0.0001;

    vec3 screenCoordsDisplaced = screenCoordsFromWorld(worldCoords + SMALL_NUMBER*reflectedVector);
    vec3 displacement = screenCoordsDisplaced - screenCoords;
    float lenToNormaliseBy = length(vec3(displacement.xy / uScreenDelta,SMALL_NUMBER_2));   //avoid /0
    displacement/=lenToNormaliseBy;
    displacement*=5.0;  //longer steps so can use fewer (less accurate)
                    //TODO hiz optimisation, or increase steps size with iterations, or extra interpolation/search on last step

    //step by displacement some number of times
    //steps limits distance in pixels between point of interest and reflected pixel.
    //TODO use screen delta
    vec3 currentScreenCoords = screenCoords;
    vec3 rayDirection = normalize(reflectedVector); //will use to decide whether hitting front of backface

    float weighting2 = 0.0; //default to 0

    float depth;

    for (int ii=0;ii<64;ii++){
        displacement*=1.02;
        currentScreenCoords+=displacement;
        depth = texture2D(uSampler, currentScreenCoords.xy).r;
        if (depth<currentScreenCoords.z){    //< or > ? 
            if (depth>currentScreenCoords.z-2.0*displacement.z){
                    //catch collisions for "steep" rays in depth map space (travelling near directly away from camera)
                break;
            }
        }
    }

    currentScreenCoords-=displacement;
    displacement/=5.0;
    currentScreenCoords+=displacement;
    for (int jj=0;jj<4;jj++){
        depth = texture2D(uSampler, currentScreenCoords.xy).r;
        if (depth<currentScreenCoords.z){
            if (depth>currentScreenCoords.z-2.0*displacement.z){
                break;
            }
        }
        currentScreenCoords+=displacement;
    }

    //rewind to back plane if behind it. 
    //TODO acheive this by reducing displacement step, which might help accuracy of reflection too?
    float rewind = max(0.0, (currentScreenCoords.z-1.02)/displacement.z );
    currentScreenCoords-=rewind*displacement;


    vec4 reflectedColor = texture2D(uSamplerColors, currentScreenCoords.xy);

    //fallback colour from cubemap
    reflectedVector *= vec3(-1.0,-1.0,1.0);   //??
    reflectedVector = uRotationMat * reflectedVector;
    reflectedVector *= vec3(1.0,-1.0,1.0);   //??
    vec4 reflectedColorFallback = textureCube(uSamplerCube, reflectedVector);

    float fallbackFade = step(currentScreenCoords.z,1.01);  //fade beyond deepest possible depth buffer
    reflectedColor = reflectedColor*fallbackFade + (1.0-fallbackFade)*reflectedColorFallback;
    // reflectedColor = reflectedColor*(1.0-fallbackFade) + fallbackFade*reflectedColorFallback;

    //fade depending on co-ords
    vec2 coords2 = 2.0*currentScreenCoords.xy - vec2(1.0);
    vec2 coords2b = vec2(1.0)-coords2*coords2;
    float keepAmount = coords2b.x*coords2b.y;  //fade at edges.
    keepAmount = max(keepAmount,0.0);
        //TODO try square, retain some reflection outside camera (clamp maybe approx right). render some off screen.

    keepAmount= pow(keepAmount,0.3);

    //check surf normal vs ray direction. don't use for reflection if hitting a backface
    vec3 surfNormB = 2.0*texture2D(uSamplerNorms, currentScreenCoords.xy).xyz - vec3(1.0);
    surfNormB*=vec3(-1.0,-1.0,1.0);
    weighting2 = weighting*smoothstep(-0.05,0.05,-dot(rayDirection, surfNormB));

    weighting2*=keepAmount; 

    gl_FragColor = initialColor*(1.0-weighting2) + reflectedColor*weighting2;

}else{
    gl_FragColor = initialColor;
}

    // gl_FragColor = initialColor;
    // gl_FragColor = reflectedColor;
}