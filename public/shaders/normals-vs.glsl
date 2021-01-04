attribute vec3 aVertexPosition;
attribute vec3 aVertexNormal;
uniform mat4 uMVMatrix;
uniform mat4 uPMatrix;
varying vec3 vNorm;

void main(void) {
    vec4 transformedCoord = uMVMatrix * vec4(aVertexPosition, 1.0);
    vNorm = (uMVMatrix * vec4(aVertexNormal, 0.0)).xyz;
    gl_Position = uPMatrix * transformedCoord;
}
