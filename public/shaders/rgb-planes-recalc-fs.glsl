precision mediump float;
uniform mat4 uPMatrix;
uniform sampler2D uSampler;
varying vec2 vTextureCoord;

void main(void) {
    //retrieve depth for texcoord
    float depthVal = texture2D(uSampler, vTextureCoord).r;
//    vec4 screenPos = vec4(vTextureCoord, depthVal, 1.0);

    //recalculate world depth. (distance from camera plane)
        //let m be bottom right part of pMatrix ( m01 = pMatrix[2][3] etc)

        //  d.z = m00 tc.z + m01
        // d.w = m10 tc.z + m11
        // the depth buffer value is d.z/d.w = (m00 tc.z + m01)/(m10 tc.z + m11)
        // let D = d.z/d.w
        // D*(m10 tc.z + m11) = (m00 tc.z + m01)
        // (D*m10 - m00) tc.z = m01-D*m11
        // tc.z = (m01-D*m11) / (D*m10 - m00)

        //and m11 happens to be 0

    //tc.z = m01 / (D*m10 - m00)

    depthVal = depthVal*2.0-1.0;    //map 0 to 1 to -1 to 1. TODO substitute into below equation, only pass required numbers in,
                                    //rather than entire pMatrix. (vec2?)
    float trueDepth = uPMatrix[3][2] / ( depthVal * uPMatrix[2][3] - uPMatrix[2][2]);

    vec2 modifiedTexCoord = vec2( 1.0/uPMatrix[0][0], 1.0/uPMatrix[1][1]) * (vTextureCoord*2.0 - vec2(1.0));    //map from 0 to 1 to -1 to 1, then mult by camera matrix
    vec3 screenDirection = vec3( modifiedTexCoord, 1.0);
    vec3 scaledCoord = 10.0*screenDirection*trueDepth;

//    vec3 scaledCoord = 10.0*vec3(trueDepth);

    vec3 rgbPlanes = abs(scaledCoord - floor(scaledCoord) - 0.5);
    rgbPlanes*=5.0;    //will auto clamp. want mostly white with CMY lines

    gl_FragColor = vec4(1.0-rgbPlanes,1.0);
//    gl_FragColor.xy=vec2(0.0);    //just show blue for easy comparision to non reprojected
}