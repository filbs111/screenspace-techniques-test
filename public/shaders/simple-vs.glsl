attribute vec3 aVertexPosition;
uniform mat4 uMVMatrix;
uniform mat4 uPMatrix;
        
void main(void) {
    vec4 transformedCoord = uMVMatrix * vec4(aVertexPosition, 1.0);
    gl_Position = uPMatrix * transformedCoord;
}
