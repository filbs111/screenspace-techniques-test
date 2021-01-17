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

void main(void) {
    vec2 pixCoords = vTextureCoord/uScreenDelta;

    pixCoords*=0.4; //TODO some offset? are pixCoords integers or halves?

    vec2 oddness = 2.0*(pixCoords-floor(pixCoords)) - 1.0; //switching 1/-1 
        //want 5 possible values about zero.
        // has wierd banding if use mousewheel scroll to get not 100% scaling

    //try switch oddness?
    oddness = vec2(oddness.y, oddness.x);

    float initialDepth = texture2D(uSampler, vTextureCoord).r;

    vec3 surfNorm = 2.0*texture2D(uSamplerNorms, vTextureCoord).xyz - vec3(1.0);
    surfNorm*=vec3(-1.0,-1.0,1.0);

    vec3 worldCoords = worldCoordsFromScreen(vec3(vTextureCoord, initialDepth));

    // vec3 tangent = normalize(cross(worldCoords, surfNorm));
    // vec3 binormal = cross(tangent, surfNorm);

    float total=0.0;
    float totalWeight=0.0;
    vec2 offsetScale = uScreenDelta*8.0/initialDepth;  //note could keep this depth independent and change weights, or
                                                    //some compomise.

    vec2 ditheredScreenCoord = vTextureCoord + 0.5*oddness*offsetScale;

    //start with something?
    total=1.0;
    totalWeight=1.0;

    for (int ii=0;ii<4;ii++){
        for (int jj=0;jj<4;jj++){
            vec2 newScreenCoord = ditheredScreenCoord + (vec2(float(ii),float(jj))-vec2(1.5))*offsetScale;
            vec3 newWorldCoord = worldCoordsFromScreen(vec3(newScreenCoord, texture2D(uSampler, newScreenCoord.xy).r));

            vec3 toNewWorldCoord = newWorldCoord-worldCoords;
            //weight by decay function of distance, dot of normal with this direction.

            float len = sqrt(0.0001+dot(toNewWorldCoord,toNewWorldCoord));   //??
            //float decayMultiplier =1.0/len; //?? could just try screen pix difference /z ie difference in ii,jj space
            float decayMultiplier=1.0/(1.0+30.0*len);
                    //todo something that 

            //decayMultiplier=1.0;

            float dotProd = dot(toNewWorldCoord, surfNorm)/len;

            float stoppage = max(dotProd, 0.0); //TODO path integral from camera to point?
            float transmission = max(0.0,1.0-stoppage);

            total+= transmission*transmission*decayMultiplier;
            totalWeight+= decayMultiplier;
        }
    }
    total/=totalWeight;

    //gl_FragColor = vec4( vec3(total), 1.0);
    gl_FragColor = vec4( vec3(0.9*total - 0.05*surfNorm.y - 0.02*surfNorm.x), initialDepth);
}