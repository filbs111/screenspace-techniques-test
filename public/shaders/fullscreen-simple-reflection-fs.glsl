#extension GL_OES_standard_derivatives : enable

precision mediump float;
uniform mat4 uPMatrix;
uniform sampler2D uSampler; //TODO don't use this.
uniform sampler2D uSamplerColors;
uniform samplerCube uSamplerCube;

uniform mat3 uRotationMat;
uniform vec2 uScreenDelta;

varying vec2 vTextureCoord;

vec3 worldCoordsFromScreen(in vec3 inputvec){
    vec3 scaledInput = inputvec*2.0 - vec3(1.0);  //  depthVal, 
    float trueDepth = uPMatrix[3][2] / ( scaledInput.z * uPMatrix[2][3] - uPMatrix[2][2]);
    vec2 modifiedTexCoord = vec2( 1.0/uPMatrix[0][0], 1.0/uPMatrix[1][1]) * scaledInput.xy;
    vec3 screenDirection = vec3( modifiedTexCoord, 1.0);
    return screenDirection*trueDepth;
    //  return -1.0*screenDirection;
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

    // surfNorm = normalize(surfNorm); //don't need if using normalised input

    // surfNorm*=vec3(-1.0,-1.0,1.0);

    vec3 screenCoords = vec3(vTextureCoord, initialDepth);

    vec3 worldCoords = worldCoordsFromScreen(screenCoords);

    //TODO simplify above. should be ~1 line (currently copied from ssr shaders)
//TODO should have knowledge of camera orientation, or normals should be in world space. 

    //reflect view direction by surface normal. 

    //worldCoords is vector to point. to reflect this, add normal*2*(vector dot normal)

    float vecDotNormal = dot(worldCoords, surfNorm);
    vec3 reflectedVector = worldCoords - 2.0*surfNorm*vecDotNormal;

//overrided - make reflected vector just be cam direction, see if wobbles persist
// vec3 reflectedVector = worldCoords;  //see that wobbles not present.

//issue is that surf norm is low precision and in frame of camera.
//to fix? higher precision texture?
//world frame normals should work fine for static objects, but glitches will return when rotating.

//or, in screen space,
//encode inverse depth derivative. or store the offset to reflected point at infinity. 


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

//  gl_FragColor = vec4( texture2D(uSamplerNorms, vTextureCoord).xyz, 1.0); //take a look at surf norms
// gl_FragColor = vec4( surfNorm*0.5 + vec3(0.5), 1.0); //take a look at surf norms

    // gl_FragColor = reflectedColor;
    // gl_FragColor = (0.15*reflectedColor + 0.85*initialColor);
    // gl_FragColor = initialColor;
}