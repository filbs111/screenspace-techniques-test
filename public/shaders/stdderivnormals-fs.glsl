#extension GL_OES_standard_derivatives : enable

precision mediump float;
uniform mat4 uPMatrix;
uniform vec2 uScreenDelta;
uniform sampler2D uSampler;
varying vec2 vTextureCoord;

vec3 worldCoordsFromScreen(in vec3 inputvec){
    vec3 scaledInput = inputvec*2.0 - vec3(1.0);  //  depthVal, 
    float trueDepth = uPMatrix[3][2] / ( scaledInput.z * uPMatrix[2][3] - uPMatrix[2][2]);
    vec2 modifiedTexCoord = vec2( 1.0/uPMatrix[0][0], 1.0/uPMatrix[1][1]) * scaledInput.xy;
    vec3 screenDirection = vec3( modifiedTexCoord, 1.0);
    return screenDirection*trueDepth;
}

void main(void) {
    float initialDepth = texture2D(uSampler, vTextureCoord).r;
    
    //get screen depth derivative. TODO work out derivative of real depth, corresponding world normal
    float xDeriv = dFdx(initialDepth);
    float yDeriv = dFdy(initialDepth);

    //don't know which quadrant of 2x2 block of pixels are in. ie, should gradient be from x->x+deltax, or x-deltax to x?
    //guess doesn't make much difference, but for symmetry, go from x-deltax to x+deltax, double delta depth.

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

    vec3 hackSurfNorm = surfNorm * vec3(-1.0,-1.0,1.0); //?? might be that other normal shader is "wrong"
    gl_FragColor = vec4( hackSurfNorm*0.5 + 0.5, 1.0);
}