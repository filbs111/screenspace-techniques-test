precision mediump float;
varying vec3 vNorm;

void main(void) {
    gl_FragColor = vec4( vNorm, 1.0);
}