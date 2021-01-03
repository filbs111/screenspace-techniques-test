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

void main(void) {
    vec3 worldCoords = worldCoordsFromScreen(vec3(vTextureCoord, texture2D(uSampler, vTextureCoord).r));
    // worldCoords.x+=0.1;   //here is where will insert real world scale offsets to implement SSAO
    
    vec3 screenCoords = screenCoordsFromWorld(worldCoords);
    gl_FragColor = vec4( screenCoords.z, 0.0, 0.0, 1.0);  //reproduce depth in r channel showing that conversion back to depth vals is ok
    
    // float newDepth = texture2D(uSampler, screenCoords.xy).r;
    // gl_FragColor = vec4(newDepth, 0.0, 0.0, 1.0);  //show that conversion back to texCoords is ok
}