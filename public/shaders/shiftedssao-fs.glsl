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

float checkWorldPointVsDepth(in vec3 worldPoint){
    vec3 screenCoords = screenCoordsFromWorld(worldPoint);
    float depthBufVal = texture2D(uSampler, screenCoords.xy).r;
    //return step(0.0, depthBufVal-screenCoords.z); //dark haloing because assume space behind objects is filled

    //get real depth for this depth buffer value.
    float trueDepth = uPMatrix[3][2] / ( (depthBufVal*2.0-1.0)* uPMatrix[2][3] - uPMatrix[2][2]);

    //anti haloing. really this (exponential decay) should be in linear/world space, but "raw" depthbuffer values may work OK.
   
    // float difference = depthBufVal-screenCoords.z;
    float difference = trueDepth-worldPoint.z;
    difference = -difference;

    return 1.0-(smoothstep(-0.02, 0.02, -difference)*exp(5.0*difference));
}

void main(void) {
    float initialDepth = texture2D(uSampler, vTextureCoord).r;

    //get screen depth derivative.
    float xDeriv = dFdx(initialDepth);
    float yDeriv = dFdy(initialDepth);

    //don't know which quadrant of 2x2 block of pixels are in. ie, should gradient be from x->x+deltax, or x-deltax to x?
    //guess doesn't make much difference, but for symmetry, go from x-deltax to x+deltax, double delta depth.

    float deltaX = uScreenDelta.x; // -0.001; //1 pixel. TODO correct value
    float deltaY = uScreenDelta.y;
    vec3 xMinusCoord = vec3( vTextureCoord + vec2(-deltaX, 0.0) , initialDepth-xDeriv );
    vec3 xPlusCoord = vec3( vTextureCoord + vec2(deltaX, 0.0) , initialDepth+xDeriv );
    vec3 yMinusCoord = vec3( vTextureCoord + vec2(0.0, -deltaY) , initialDepth-yDeriv );
    vec3 yPlusCoord = vec3( vTextureCoord + vec2(0.0, deltaY) , initialDepth+yDeriv );

    vec3 xWorldSpaceDiff = worldCoordsFromScreen(xPlusCoord) - worldCoordsFromScreen(xMinusCoord);
    vec3 yWorldSpaceDiff = worldCoordsFromScreen(yPlusCoord) - worldCoordsFromScreen(yMinusCoord);
    
    //cross product to get a surface normal
    vec3 surfNorm = normalize(cross(xWorldSpaceDiff, yWorldSpaceDiff));


    //NOTE could do just 3 worldCoordsFromScreen (instead of 5) by accepting asymmetry (or finding which pixel quadrant in and doing the right way)
    vec3 worldCoords = worldCoordsFromScreen(vec3(vTextureCoord, initialDepth));
    
    worldCoords+=0.1*surfNorm; //shift along surface normal. note samples are still a camera axes aligned cube, want these samples outside
                                //flat surface, so move by at least root(3)*half cube size

    //simple 3d grid of samples, uniformly weighted.
    float total=0.0;
    for (int ii=0;ii<4;ii++){
        float xoffs = -0.06 + 0.04*float(ii); 
        for (int jj=0;jj<4;jj++){
            float yoffs = -0.06 + 0.04*float(jj);
            for (int kk=0;kk<4;kk++){
                float zoffs = -0.06 + 0.04*float(kk);
                total+= checkWorldPointVsDepth(worldCoords+ vec3(xoffs,yoffs,zoffs));
            }
        }
    }
    total/=64.0;

    //gl_FragColor = vec4( vec3(total), 1.0);

    vec3 falseColor = vec3(initialDepth, 0.5, 1.0-initialDepth);    //to help discern foreground/background objects
    gl_FragColor = vec4( vec3(total)*falseColor, 1.0);
}