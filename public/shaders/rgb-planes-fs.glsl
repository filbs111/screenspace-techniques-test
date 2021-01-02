precision mediump float;
uniform vec4 uColor;
varying vec3 vPos;

void main(void) {
    vec3 scaledCoord = 10.0*vPos;
    vec3 rgbPlanes = abs(scaledCoord - floor(scaledCoord) - 0.5);

    rgbPlanes*=10.0;    //will auto clamp. want mostly white with CMY lines

    // rgbPlanes = 1.0-rgbPlanes; //for rgb on black

    gl_FragColor = uColor * vec4(rgbPlanes,1.0);
}