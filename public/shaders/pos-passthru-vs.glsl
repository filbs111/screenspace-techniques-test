attribute vec3 aVertexPosition;
uniform mat4 uMVMatrix;
uniform mat4 uPMatrix;
varying vec3 vPos;

void main(void) {
    vec4 transformedCoord = uMVMatrix * vec4(aVertexPosition, 1.0);
    vPos = transformedCoord.xyz;
    gl_Position = uPMatrix * transformedCoord;
}