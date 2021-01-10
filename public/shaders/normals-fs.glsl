precision mediump float;
varying vec3 vNorm;

void main(void) {
    gl_FragColor = vec4( normalize(vNorm)*0.5 + 0.5, 1.0);
}