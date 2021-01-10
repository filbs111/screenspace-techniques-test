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

//https://stackoverflow.com/a/4275343
float rand(vec2 co){
    return fract(sin(dot(co.xy ,vec2(12.9898,78.233))) * 43758.5453);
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

    vec3 tangent = normalize(cross(worldCoords, surfNorm));
    vec3 binormal = cross(tangent, surfNorm);

    //const double gr=(sqrt(5.0) + 1.0) / 2.0;  // golden ratio = 1.6180339887498948482
    //const double ga=(2.0 - gr) * (2.0*M_PI);  // golden angle = 2.39996322972865332
    //float gr = 1.6180;
    float ga = 2.3999;  //TODO constants
    //https://bduvenhage.me/geometry/2019/07/31/generating-equidistant-vectors.html

    float total=0.0;
    for (int ii=0;ii<32;ii++){

        float iiplusone = float(ii+1);
        float fromPole = 0.5*acos(-1.0 + 2.0 * iiplusone / 33.0);   //note half angle spiral expect to be squashed distribution at edge.
        float longitude = ga*iiplusone + rand(vTextureCoord);   //instead of randomness, could dither handedness, rotation, and/or shift 
                                                                //along spiral path...
                                                                //random rotation alone doesn't vary latitudinal (?) distribution

        //float randnumC = rand(vTextureCoord + vec2(1.0,1.0)*float(ii));
        //float lengthMultiplier = 0.2*sqrt(randnumC);    //same density over length to max distance. unrealistic, but hope to 
                                                    //show ~same as ball3-fs
                                                    // looks different. try something like evenly distributed in whole shifted sphere,
                                                    // then stretch by same correction factor in ball3. if get same as this, guess difference
                                                    // due to wierd squashed cube grid
        float transmission = 1.0;

        float cyclicLengthVal = iiplusone*0.31-floor(iiplusone*0.31);

        for (float fractionAlong = 0.25; fractionAlong<1.01; fractionAlong+=0.25){ //4 samples
            float lengthMultiplier = 0.2*(fractionAlong+0.25*cyclicLengthVal); //TODO different sampling scheme - not linear?
            vec3 newWorldCoord = worldCoords;
            newWorldCoord+=surfNorm*cos(fromPole)*lengthMultiplier;
            newWorldCoord+=tangent*sin(fromPole)*sin(longitude)*lengthMultiplier;
            newWorldCoord+=binormal*sin(fromPole)*cos(longitude)*lengthMultiplier;
            //transmission*=checkWorldPointVsDepth(newWorldCoord);    
            //transmission = min(transmission,checkWorldPointVsDepth(newWorldCoord));
                //todo alter this. should depend on ratio of this to fractionAlong? +for large fract along, less reduction of transmission?
            transmission = min(transmission,checkWorldPointVsDepth(newWorldCoord)+0.4*fractionAlong);  //0.4 fudge value
                //maybe checkWorldPointVsDepth should be aware of fract value.
                //basically a series of occluders, one behind the other.
        }
        total+= transmission;
    }
    total/=32.0;

    //gl_FragColor = vec4( vec3(total), 1.0);
    gl_FragColor = vec4( vec3(0.9*total - 0.05*surfNorm.y - 0.02*surfNorm.x), 1.0);
}