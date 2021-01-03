precision mediump float;
uniform mat4 uPMatrix;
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

    //return step(0.0, difference); 

    // return 1.0-(step(0.0, -difference)*exp(10.0*difference));
            //light haloing because assumes won't be in shadow if unknown. might work OK if sample in direction of surface normal

    return 1.0-(smoothstep(-0.02, 0.02, -difference)*(0.5+0.5*exp(5.0*difference)));
            //gray haloing. should work for flat (50% occluded using non-normal aligned samples) background objects where pointing direction
            //is aligned with surface normal. TODO make more accurate estimate (assuming flat surface).

}

void main(void) {
    float initialDepth = texture2D(uSampler, vTextureCoord).r;
    vec3 worldCoords = worldCoordsFromScreen(vec3(vTextureCoord, initialDepth));
    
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