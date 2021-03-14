attribute vec3 aVertexPosition;
uniform mat4 uMVMatrix;
uniform mat4 uPMatrix;
varying vec3 vPos;

void main(void) {
    gl_Position = uPMatrix * uMVMatrix * vec4(aVertexPosition, 1.0);
    vPos = aVertexPosition; // + uCentrePos;
    vPos = vec3(vPos.x, -vPos.y, -vPos.z );
}

//copied shader from webgl-reflections project.
//probably can cancel out sign switch in vs,fs