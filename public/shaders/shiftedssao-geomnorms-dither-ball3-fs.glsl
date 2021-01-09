precision mediump float;
uniform mat4 uPMatrix;
uniform vec2 uScreenDelta;
uniform sampler2D uSampler;
uniform sampler2D uSamplerNorms;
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
    vec2 pixCoords = vTextureCoord/uScreenDelta;
    //vec2 oddness = step(0.0, 2.0*floor(pixCoords*0.5)-pixCoords + vec2(1.0));
    //float chequer = oddness.x*oddness.y;      //quarter dots

    vec2 oddness = 2.0*step(0.0, 2.0*floor(pixCoords*0.5)-pixCoords + vec2(1.0)) - 1.0; //switching 1/-1
    float chequer = oddness.x*oddness.y;
    //chequer = chequer*0.5 + 0.5;    //map -1 to 1 => 0 to 1
        //TODO more efficient way to do calculate oddness/chequer?


    float initialDepth = texture2D(uSampler, vTextureCoord).r;

    vec3 surfNorm = 2.0*texture2D(uSamplerNorms, vTextureCoord).xyz - vec3(1.0);
    surfNorm*=vec3(-1.0,-1.0,1.0);

    //NOTE could do just 3 worldCoordsFromScreen (instead of 5) by accepting asymmetry (or finding which pixel quadrant in and doing the right way)
    vec3 worldCoords = worldCoordsFromScreen(vec3(vTextureCoord, initialDepth));

        //TODO add these to offset before mapping to ball?
    worldCoords.y+=0.01*oddness.x;
    worldCoords.x+=0.01*oddness.y;
    worldCoords.z+=0.01*chequer; //??

    //double period dithering, smaller shifts.
    //TODO get both from same int values? or use small dither texture
    vec2 oddness2 = 2.0*step(0.0, 4.0*floor(pixCoords*0.25)-pixCoords + vec2(2.0)) - 1.0;
    float chequer2 = oddness2.x*oddness2.y;
    worldCoords.y+=0.0025*oddness2.x;
    worldCoords.x+=0.0025*oddness2.y;
    worldCoords.z+=0.0025*chequer2;


    //simple 3d grid of samples, uniformly weighted.
    float total=0.0;
    for (int ii=0;ii<4;ii++){
        float xoffs = -0.06 + 0.04*float(ii); 
        for (int jj=0;jj<4;jj++){
            float yoffs = -0.06 + 0.04*float(jj);
            for (int kk=0;kk<4;kk++){
                float zoffs = -0.06 + 0.04*float(kk);

                //map offset to a sphere. this is not a uniform distribution, but may have better results than simple grid
                float maxval = max(max(abs(xoffs),abs(yoffs)),abs(zoffs));
                vec3 normalisedVec = normalize(vec3(xoffs,yoffs,zoffs));

                vec3 topointfromsurf = 1.66*normalisedVec*maxval + 0.1*surfNorm;    //sphere touching point

                //scale such that distribution of distances to point is same for different angles. 
                //TODO more efficient formulation
                float correctionFactor = sqrt(dot(topointfromsurf,topointfromsurf))/(dot(surfNorm, topointfromsurf)+0.01);   //add something to avoid /0
                //correctionFactor should be 1 when parallel to normal

                total+= checkWorldPointVsDepth(worldCoords+ topointfromsurf*correctionFactor);
            }
        }
    }
    total/=64.0;

    //gl_FragColor = vec4( vec3(total), 1.0);
    gl_FragColor = vec4( vec3(0.9*total - 0.05*surfNorm.y - 0.02*surfNorm.x), 1.0);
}