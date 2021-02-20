precision mediump float;
uniform vec4 uColor;
varying vec3 vPos;

void main(void) {
    vec3 scaledCoord = 10.0*vPos;
    vec3 rgbPlanes = abs(scaledCoord - floor(scaledCoord) - 0.5);

    // rgbPlanes*=5.0;    //will auto clamp. want mostly white with CMY lines

    //happy accident:
    // rgbPlanes = 1.0-rgbPlanes; //for rgb on black
    // gl_FragColor = uColor * vec4(1.0-vec3(length(rgbPlanes)),1.0);

    //rgbPlanes = 1.0-rgbPlanes; //for rgb on black
    // gl_FragColor = uColor * vec4(1.0-vec3(length(0.2*rgbPlanes)),1.0);
    gl_FragColor = uColor * vec4(vec3(dot(rgbPlanes,rgbPlanes)),1.0);
}