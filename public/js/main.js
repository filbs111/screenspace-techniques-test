var shaderPrograms={};
var cubemapTexture;

function init(){
    stats = new Stats();
	stats.showPanel( 0 ); // 0: fps, 1: ms, 2: mb, 3+: custom
	document.body.appendChild( stats.dom );

    var gui = new dat.GUI();
    gui.add(guiParams, "draw", ["rgb", "shownormals", "reproject", "depth", "recalcdepth","simplessao","stdderivnorms",
	"shiftedssao","shiftedssao-geomnorms","shiftedssao-geomnorms-dither","shiftedssao-geomnorms-dither-ball",
	"shiftedssao-geomnorms-dither-ball2","shiftedssao-geomnorms-dither-ball3","shiftedssao-geomnorms-dither-ball4",
	"shiftedssao-geomnorms-dither-ball5","shiftedssao-geomnorms-dither-ball5-usedepth","shiftedssao-geomnorms-dither-ball5-rays",
	"shiftedssao-geomnorms-screen-offs-grid","shiftedssao-geomnorms-screen-offs-grid5x5"]);
	gui.add(guiParams, "draw2",["copy", "copy-with-color", "boxblur", "bilateral-boxblur"]);
	gui.add(guiParams, "gamma", 1.0,3.0,0.1);
	gui.add(guiParams, "draw3", ["copy", "ssr","ssrCoarseFine","ssrCoarseFine2","simpleReflection"]);
	gui.add(guiParams,"rotate");

	initGL();
	
	gl.enable(gl.BLEND);
	//gl.blendFunc(gl.SRC_ALPHA, gl.ONE_MINUS_SRC_ALPHA);	//standard
	gl.blendFunc(gl.ONE, gl.ZERO);	//use new colour/alpha, enabling drawing to alpha channel simply

    fragDepth_ext = gl.getExtension('EXT_frag_depth');
    depthTex_ext = gl.getExtension('WEBGL_depth_texture');
    stdDerivs_ext = gl.getExtension('OES_standard_derivatives');

    initTextureFramebuffer(rttView, true);
    initTextureFramebuffer(simpleColorView, true);
	initTextureFramebuffer(blurView, true);
	initTextureFramebuffer(stage3View, true);

	cubemapTexture = loadCubeMap("img/skyboxes/gg-gray");

    initShaders(shaderPrograms);initShaders=null;
	// initTexture();
    initBuffers();
    gl.enable(gl.DEPTH_TEST);
	gl.enable(gl.CULL_FACE);
    setupScene();
    
    getLocationsForShadersUsingPromises(
		()=>{
			requestAnimationFrame(drawScene);	//in callback because need to wait until shaders loaded
		}
    );
}


function setupScene() {
	//gl.viewport(0, 0, gl.viewportWidth, gl.viewportHeight);

	scene.addObject(dodecaFrameBuffers, [-3,-0.75,-4.5], 1, 0, [0.0,1.0,0.6,1]);
	scene.addObject(sshipBuffers, [-1,-1,-4], 0.02, -1.6, [0.2,0.2,0.2,1]);
	scene.addObject(sphereBuffers, [-1,-0.5,-6], 1, 0, [1,0.5,0.5,1]);	
	scene.addObject(cubeFrameBuffers, [3,-0.5,-5.5], 1, 0, [0.6,0.6,0.6,1]);
	// scene.addObject(cubeBuffers, [3,-0.5,-5.5], 1, 0, [0.6,0.6,0.6,1]);
	scene.addObject(teapotBuffers, [1,-1.55,-4], 1, 0, [0.5,0.5,1,1]);
}

// var texture;
// function initTexture(){
// 	texture = makeTexture("img/0033.jpg",gl.RGB,gl.UNSIGNED_SHORT_5_6_5);
// }

// function makeTexture(src, imgformat=gl.RGBA, imgtype=gl.UNSIGNED_BYTE, yFlip = true) {	//to do OO
// 	var texture = gl.createTexture();
		
// 	bind2dTextureIfRequired(texture);
// 	//dummy 1 pixel image to avoid error logs. https://stackoverflow.com/questions/21954036/dartweb-gl-render-warning-texture-bound-to-texture-unit-0-is-not-renderable
// 		//(TODO better to wait for load, or use single shared 1pix texture (bind2dTextureIfRequired to check that texture loaded, by flag on texture? if not loaded, bind the shared summy image?
// 		//TODO progressive detail load?
// 	gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, 1, 1, 0, gl.RGBA, gl.UNSIGNED_BYTE,
//               new Uint8Array([255, 0, 255, 255])); // magenta. should be obvious when tex not loaded.
	
// 	texture.image = new Image();
// 	texture.image.onload = function(){
// 		bind2dTextureIfRequired(texture);
// 		gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, yFlip);

// 		gl.pixelStorei(gl.UNPACK_COLORSPACE_CONVERSION_WEBGL, gl.NONE);	//linear colorspace grad light texture (TODO handle other texture differently?)
// 		gl.texImage2D(gl.TEXTURE_2D, 0, imgformat, imgformat, imgtype, texture.image);
// 		gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
// 		gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
// 		//gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
// 		gl.generateMipmap(gl.TEXTURE_2D);
// 		bind2dTextureIfRequired(null);	//AFAIK this is just good practice to unwanted side effect bugs
// 	};	
// 	texture.image.src = src;
// 	return texture;
// }


var fsData = {
	vertices:[
		-1,-1,0,
		-1,1,0,
		1,-1,0,
		1,1,0
	],
	indices:[
		//0,1,2,
		0,2,1,
		//1,3,2
		1,2,3
	]
}

var fsBuffers={};

var sphereBuffers={};
var cubeBuffers={};
var smoothCubeBuffers={};
var cubeFrameBuffers={};
var octoFrameBuffers={};
var tetraFrameBuffers={};
var dodecaFrameBuffers={};	
var teapotBuffers={};
var icoballBuffers={};
var sshipBuffers={};

function initBuffers(){
	loadBufferData(fsBuffers, fsData);
	
	//load blender object
	//TODO use XMLHTTPRequest or something
	//for now have put "var myBlenderObjOrWhatever = " in front of contents of untitled.obj.json, and are referencing this directly as a script (similar to how are doing with shaders)
	//this part will eventually want to make part of build process (so can load object just containing what need)
	var cubeFrameBlenderObject = loadBlenderExport(cubeFrameData.meshes[0]);	//todo switch to removing outfaces (currently including so can scale smaller)
	var dodecaFrameBlenderObject = loadBlenderExport(dodecaFrameData.meshes[0]);
	var teapotObject = loadBlenderExport(teapotData);	//isn't actually a blender export - just a obj json

	//loadBufferData(sphereBuffers, makeSphereData(99,200,1)); //todo use normalized box/icosohedron,subdivided octohedron etc, triangle strips
	loadBufferData(sphereBuffers, makeSphereData(16,32,1));
    loadBufferData(cubeBuffers, levelCubeData);
	loadBufferData(smoothCubeBuffers, smoothCubeData);
	loadBufferData(cubeFrameBuffers, cubeFrameBlenderObject);
	loadBufferData(dodecaFrameBuffers, dodecaFrameBlenderObject);
	loadBufferData(teapotBuffers, teapotObject);

	loadBuffersFromObjFile(sshipBuffers, "./data/spaceship/sship-pointyc-tidy1-uv3-2020b-cockpit1b-yz-2020-10-04.obj", loadBufferData);

	function loadBufferData(bufferObj, sourceData){
		bufferObj.vertexPositionBuffer = gl.createBuffer();
		bufferArrayData(bufferObj.vertexPositionBuffer, sourceData.vertices, sourceData.vertices_len || 3);
		if (sourceData.uvcoords){
			bufferObj.vertexTextureCoordBuffer= gl.createBuffer();
			bufferArrayData(bufferObj.vertexTextureCoordBuffer, sourceData.uvcoords, 2);
		}
		if (sourceData.normals){
			bufferObj.vertexNormalBuffer= gl.createBuffer();
			bufferArrayData(bufferObj.vertexNormalBuffer, sourceData.normals, 3);
		}
		if (sourceData.tangents){
			bufferObj.vertexTangentBuffer= gl.createBuffer();
			bufferArrayData(bufferObj.vertexTangentBuffer, sourceData.tangents, 3);
		}
		if (sourceData.binormals){
			bufferObj.vertexBinormalBuffer= gl.createBuffer();
			bufferArrayData(bufferObj.vertexBinormalBuffer, sourceData.binormals, 3);
		}
		bufferObj.vertexIndexBuffer = gl.createBuffer();
		gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, bufferObj.vertexIndexBuffer);
		gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, new Uint16Array(sourceData.indices), gl.STATIC_DRAW);
		bufferObj.vertexIndexBuffer.itemSize = 3;
		bufferObj.vertexIndexBuffer.numItems = sourceData.indices.length;

		bufferObj.isLoaded=true;
	}
	
	function loadBlenderExport(meshToLoad){
		return {
			vertices: meshToLoad.vertices,
			normals: meshToLoad.normals,
			uvcoords: meshToLoad.texturecoords?meshToLoad.texturecoords[0]:false,
			indices: [].concat.apply([],meshToLoad.faces)	//trick from https://www.youtube.com/watch?v=sM9n73-HiNA t~ 28:30
		}	
	};
}

function bufferArrayData(buffer, arr, size){
    bufferArrayDataGeneral(buffer, new Float32Array(arr), size);
}
function bufferArrayDataGeneral(buffer, arr, size){
   //console.log("size:" + size);
   gl.bindBuffer(gl.ARRAY_BUFFER, buffer);
   gl.bufferData(gl.ARRAY_BUFFER, arr, gl.STATIC_DRAW);
   buffer.itemSize = size;
   buffer.numItems = arr.length / size;
}

var pMatrix = mat4.create();
var mvMatrix = mat4.create();
var camMatrix = mat4.identity();
var rotMat = mat3.create();

var camParams = {near:2, far:100000};	//todo camera matrix with inf far. 

var guiParams={
	draw:"shiftedssao-geomnorms-screen-offs-grid5x5",
	draw2:"bilateral-boxblur",
	gamma:2.2,
	draw3:"ssrCoarseFine",
	rotate:true
}

var stats;

var pausableTime=0;
var lastTime;

function drawScene(frameTime){
    var activeShaderProgram;

    console.log("drawing scene");

    
    iterateMechanics(frameTime);
    requestAnimationFrame(drawScene);
    stats.end();
	stats.begin();


	//simple controls. TODO framerate dependent
	var turnInput=-0.005*(keyThing.keystate(39)-keyThing.keystate(37)); //turn
	var pitchInput=-0.005*(keyThing.keystate(40)-keyThing.keystate(38)); //pitch
	var rollInput=-0.01*(keyThing.keystate(69)-keyThing.keystate(81));
	var sideMove=-0.1*(keyThing.keystate(65)-keyThing.keystate(68));	//lateral
	var forwardMove=-0.1*(keyThing.keystate(87)-keyThing.keystate(83));	//fwd/back
	var unrotatedMoveVector = [sideMove,0,forwardMove];
	
	mat4.inverse(camMatrix);
	mat4.rotateY(camMatrix,turnInput);
	mat4.rotateX(camMatrix,pitchInput);
	mat4.rotateZ(camMatrix,rollInput);
	mat4.translate(camMatrix, unrotatedMoveVector);
	mat4.inverse(camMatrix);


	var rotatePeriod = 1000.0/0.03;
	if (guiParams.rotate && lastTime){pausableTime+= (frameTime - lastTime);}
	lastTime = frameTime;
    var cosmeticSpin = (pausableTime % rotatePeriod) * 2.0*Math.PI/rotatePeriod;

    resizecanvas();
	
	var adjustedViewport = [gl.viewportWidth, gl.viewportHeight];
    //var adjustedViewport = [ 2*Math.floor(gl.viewportWidth/2),  2*Math.floor(gl.viewportHeight/2)];     //doesnt help
	
	//draw scene simple object colours to offscreen buffer
	//TODO possibly include some shading at this stage
	//TODO use multidraw (extension/ webgl2)
    gl.bindFramebuffer(gl.FRAMEBUFFER, simpleColorView.framebuffer);
	gl.viewport( 0,0, adjustedViewport[0], adjustedViewport[1] );
    setRttSize( simpleColorView, adjustedViewport[0], adjustedViewport[1] );
	mat4.perspective(2*(180/Math.PI)*Math.atan(0.5), gl.viewportWidth/ gl.viewportHeight, camParams.near, camParams.far, pMatrix);  //TODO only recalc on resize
	gl.clearColor(0.5,0.5,0.5,1); //mid gray
    gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
	
	activeShaderProgram = shaderPrograms.simpleCubemap;
	gl.useProgram(activeShaderProgram);
	//draw skybox. maybe efficient to do in screen space. 
	//for now just make very big
	mat4.set(camMatrix,mvMatrix);
	var skyboxScale = 10000;
	mat4.scale(mvMatrix, [skyboxScale,skyboxScale,-skyboxScale]);
	gl.uniformMatrix4fv(activeShaderProgram.uniforms.uMVMatrix, false, mvMatrix);        //set modelview matrix
	if (cubeBuffers.isLoaded){
		drawObjectFromBuffers(cubeBuffers, activeShaderProgram);
	}

	// activeShaderProgram = shaderPrograms.simpleColored;
	activeShaderProgram = shaderPrograms.coloredGrid;
	gl.useProgram(activeShaderProgram);

	var sceneObjects = scene.getObjects();
	for (var sceneObj of sceneObjects){
		mat4.set(camMatrix,mvMatrix);
		mat4.translate(mvMatrix,sceneObj.position);
		mat4.rotateY(mvMatrix,cosmeticSpin);
		mat4.rotateX(mvMatrix,sceneObj.rotation);
		mat4.scale(mvMatrix, sceneObj.scale);
		gl.uniform4fv(activeShaderProgram.uniforms.uColor, sceneObj.color);
		gl.uniformMatrix4fv(activeShaderProgram.uniforms.uMVMatrix, false, mvMatrix);        //set modelview matrix
		if (sceneObj.buffers.isLoaded){
			drawObjectFromBuffers(sceneObj.buffers, activeShaderProgram);
		}
	}
    //draw an array of cubes
	prepBuffersForDrawing(cubeBuffers,activeShaderProgram);
    for (var ii=0;ii<5;ii++){
		mat4.set(camMatrix,mvMatrix);
        mat4.translate(mvMatrix,[-6,-2.5,-2-2.3*ii]);
        for (var jj=0;jj<6;jj++){
			// gl.uniform4f(activeShaderProgram.uniforms.uColor, ii/5 , jj/6, 0, 1);
			// gl.uniform4f(activeShaderProgram.uniforms.uColor, ii/5 , ii/5, 0, 1);
			gl.uniform4f(activeShaderProgram.uniforms.uColor, jj/6 , jj/6, ii/5, 1);
            drawObjectFromPreppedBuffers(cubeBuffers,activeShaderProgram);
			mat4.translate(mvMatrix,[2.4,0,0]);
        }
    }


    //draw world scene to offscreen buffer
    gl.bindFramebuffer(gl.FRAMEBUFFER, rttView.framebuffer);
    gl.viewport( 0,0, adjustedViewport[0], adjustedViewport[1] );
    setRttSize( rttView, adjustedViewport[0], adjustedViewport[1] );

  //  gl.bindFramebuffer(gl.FRAMEBUFFER, rttView.framebuffer);  //doesnt help
    
    mat4.perspective(2*(180/Math.PI)*Math.atan(0.5), gl.viewportWidth/ gl.viewportHeight, camParams.near, camParams.far, pMatrix);  //TODO only recalc on resize
    gl.clearColor(0.5,0.5,1,1); //match normal color for surface facing camera
    gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
    
    activeShaderProgram = shaderPrograms.rgbPlanes;
    gl.useProgram(activeShaderProgram);
    gl.uniform4f(activeShaderProgram.uniforms.uColor, 1,1,1,1);

    //use different shader to draw normals as colours
    if (["shownormals","shiftedssao-geomnorms","shiftedssao-geomnorms-dither","shiftedssao-geomnorms-dither-ball",
	"shiftedssao-geomnorms-dither-ball2","shiftedssao-geomnorms-dither-ball3","shiftedssao-geomnorms-dither-ball4",
	"shiftedssao-geomnorms-dither-ball5","shiftedssao-geomnorms-dither-ball5-usedepth","shiftedssao-geomnorms-dither-ball5-rays",
"shiftedssao-geomnorms-screen-offs-grid","shiftedssao-geomnorms-screen-offs-grid5x5"].includes(guiParams.draw)){
        activeShaderProgram = shaderPrograms.shownormals;
        gl.useProgram(activeShaderProgram);
    }

	if (activeShaderProgram.uniforms.uInvGamma){
		gl.uniform1f(activeShaderProgram.uniforms.uInvGamma, 1);	// use linear until final output
	}

	var sceneObjects = scene.getObjects();

	for (var sceneObj of sceneObjects){
		mat4.set(camMatrix,mvMatrix);
		mat4.translate(mvMatrix,sceneObj.position);
		mat4.rotateY(mvMatrix,cosmeticSpin);
		mat4.rotateX(mvMatrix,sceneObj.rotation);
		mat4.scale(mvMatrix, sceneObj.scale);
		gl.uniformMatrix4fv(activeShaderProgram.uniforms.uMVMatrix, false, mvMatrix);        //set modelview matrix
		if (sceneObj.buffers.isLoaded){
			drawObjectFromBuffers(sceneObj.buffers, activeShaderProgram);
		}
	}

    //draw an array of cubes
    prepBuffersForDrawing(cubeBuffers,activeShaderProgram);
    for (var ii=0;ii<5;ii++){
		mat4.set(camMatrix,mvMatrix);
        mat4.translate(mvMatrix,[-6,-2.5,-2-2.3*ii]);
        for (var jj=0;jj<6;jj++){
            drawObjectFromPreppedBuffers(cubeBuffers,activeShaderProgram);
            mat4.translate(mvMatrix,[2.4,0,0]);
        }
    }

    //draw to another offscreen renderbuffer using fullscreen quad
	gl.bindFramebuffer(gl.FRAMEBUFFER, blurView.framebuffer);
	setRttSize( blurView, adjustedViewport[0], adjustedViewport[1] );
    gl.viewport( 0,0, adjustedViewport[0], adjustedViewport[1]  );

    switch (guiParams.draw){
        case "rgb":
        case "shownormals":
            bind2dTextureIfRequired(rttView.texture);
            activeShaderProgram = shaderPrograms.fullscreenCopy;
            break;
        case "reproject":
            bind2dTextureIfRequired(rttView.depthTexture);
            activeShaderProgram = shaderPrograms.reproject;
            break;
        case "depth":
            bind2dTextureIfRequired(rttView.depthTexture);
            activeShaderProgram = shaderPrograms.fullscreenCopy;
            break;
        case "recalcdepth":
            bind2dTextureIfRequired(rttView.depthTexture);
            activeShaderProgram = shaderPrograms.recalcdepth;
            break;
        case "simplessao":
            bind2dTextureIfRequired(rttView.depthTexture);
            activeShaderProgram = shaderPrograms.simplessao;
            break;
        case "stdderivnorms":
            bind2dTextureIfRequired(rttView.depthTexture);
            activeShaderProgram = shaderPrograms.stdderivnorms;
            break;
        case "shiftedssao":
            bind2dTextureIfRequired(rttView.depthTexture);
            activeShaderProgram = shaderPrograms.shiftedssao;
            break;
        case "shiftedssao-geomnorms":
            bind2dTextureIfRequired(rttView.depthTexture);
            bind2dTextureIfRequired(rttView.texture, gl.TEXTURE1);
            activeShaderProgram = shaderPrograms.shiftedssaoGeomnorms;
            break;
        case "shiftedssao-geomnorms-dither":
            bind2dTextureIfRequired(rttView.depthTexture);
            bind2dTextureIfRequired(rttView.texture, gl.TEXTURE1);
            activeShaderProgram = shaderPrograms.shiftedssaoGeomnormsDither;
            break;
        case "shiftedssao-geomnorms-dither-ball":
            bind2dTextureIfRequired(rttView.depthTexture);
            bind2dTextureIfRequired(rttView.texture, gl.TEXTURE1);
            activeShaderProgram = shaderPrograms.shiftedssaoGeomnormsDitherBall;
			break;
		case "shiftedssao-geomnorms-dither-ball2":
			bind2dTextureIfRequired(rttView.depthTexture);
			bind2dTextureIfRequired(rttView.texture, gl.TEXTURE1);
			activeShaderProgram = shaderPrograms.shiftedssaoGeomnormsDitherBall2;
			break;
		case "shiftedssao-geomnorms-dither-ball3":
			bind2dTextureIfRequired(rttView.depthTexture);
			bind2dTextureIfRequired(rttView.texture, gl.TEXTURE1);
			activeShaderProgram = shaderPrograms.shiftedssaoGeomnormsDitherBall3;
			break;
		case "shiftedssao-geomnorms-dither-ball4":
			bind2dTextureIfRequired(rttView.depthTexture);
			bind2dTextureIfRequired(rttView.texture, gl.TEXTURE1);
			activeShaderProgram = shaderPrograms.shiftedssaoGeomnormsDitherBall4;
			break;
		case "shiftedssao-geomnorms-dither-ball5":
			bind2dTextureIfRequired(rttView.depthTexture);
			bind2dTextureIfRequired(rttView.texture, gl.TEXTURE1);
			activeShaderProgram = shaderPrograms.shiftedssaoGeomnormsDitherBall5;
			break;
		case "shiftedssao-geomnorms-dither-ball5-usedepth":
			bind2dTextureIfRequired(rttView.depthTexture);
			bind2dTextureIfRequired(rttView.texture, gl.TEXTURE1);
			activeShaderProgram = shaderPrograms.shiftedssaoGeomnormsDitherBall5UseDepth;
			break;
		case "shiftedssao-geomnorms-dither-ball5-rays":
			bind2dTextureIfRequired(rttView.depthTexture);
			bind2dTextureIfRequired(rttView.texture, gl.TEXTURE1);
			activeShaderProgram = shaderPrograms.shiftedssaoGeomnormsDitherBall5Rays;
			break;
		case "shiftedssao-geomnorms-screen-offs-grid":
			bind2dTextureIfRequired(rttView.depthTexture);
			bind2dTextureIfRequired(rttView.texture, gl.TEXTURE1);
			activeShaderProgram = shaderPrograms.shiftedssaoGeomnormsScreenOffsGrid;
			break;
		case "shiftedssao-geomnorms-screen-offs-grid5x5":
			bind2dTextureIfRequired(rttView.depthTexture);
			bind2dTextureIfRequired(rttView.texture, gl.TEXTURE1);
			activeShaderProgram = shaderPrograms.shiftedssaoGeomnormsScreenOffsGrid5x5;
			break;
    }

    gl.clearColor(0,1,0,1);
    gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);

    gl.useProgram(activeShaderProgram);

	if (activeShaderProgram.uniforms.uInvGamma){
		gl.uniform1f(activeShaderProgram.uniforms.uInvGamma, 1);	// use linear until final output
	}

    gl.uniform1i(activeShaderProgram.uniforms.uSampler, 0);
    enableDisableAttributes(activeShaderProgram);

    if (activeShaderProgram.uniforms.uSamplerNorms){
        gl.uniform1i(activeShaderProgram.uniforms.uSamplerNorms, 1);
    }
    if (activeShaderProgram.uniforms.uScreenDelta){
        gl.uniform2f(activeShaderProgram.uniforms.uScreenDelta, 1/gl.viewportWidth, 1/gl.viewportHeight);
    }
	drawObjectFromBuffers(fsBuffers, activeShaderProgram);
	

	//draw to 3rd buffer. for screen space reflection (maybe better to combine with earlier passes)

	gl.bindFramebuffer(gl.FRAMEBUFFER, stage3View.framebuffer);
	setRttSize( stage3View, adjustedViewport[0], adjustedViewport[1] );
    gl.viewport( 0,0, adjustedViewport[0], adjustedViewport[1]  );

	bind2dTextureIfRequired(blurView.texture);

	switch (guiParams.draw2){
        case "copy":
            activeShaderProgram = shaderPrograms.fullscreenCopy;
			break;
		case "copy-with-color":
			activeShaderProgram = shaderPrograms.copyWithColor;
			break;	
		case "boxblur":
			activeShaderProgram = shaderPrograms.fullscreenBoxblur;
			break;
		case "bilateral-boxblur":
			activeShaderProgram = shaderPrograms.bilateralBoxblur;
			break;
	}

	//TODO move this code to a function - DRY
	gl.clearColor(0,1,0,1);
    gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);

	gl.useProgram(activeShaderProgram);
	
	if (activeShaderProgram.uniforms.uInvGamma){
		gl.uniform1f(activeShaderProgram.uniforms.uInvGamma, 1/guiParams.gamma);
	}

	gl.uniform1i(activeShaderProgram.uniforms.uSampler, 0);
	enableDisableAttributes(activeShaderProgram);
	
	if (activeShaderProgram.uniforms.uSamplerNorms){
        gl.uniform1i(activeShaderProgram.uniforms.uSamplerNorms, 1);
    }
    if (activeShaderProgram.uniforms.uScreenDelta){
        gl.uniform2f(activeShaderProgram.uniforms.uScreenDelta, 1/gl.viewportWidth, 1/gl.viewportHeight);
	}
	if (activeShaderProgram.uniforms.uSamplerColors){
		gl.uniform1i(activeShaderProgram.uniforms.uSamplerColors, 2);
		bind2dTextureIfRequired(simpleColorView.texture, gl.TEXTURE2);
	}

	drawObjectFromBuffers(fsBuffers, activeShaderProgram);


	
	//draw to screen
	gl.bindFramebuffer(gl.FRAMEBUFFER, null);
	gl.viewport( 0,0, gl.viewportWidth, gl.viewportHeight );
	
	bind2dTextureIfRequired(rttView.depthTexture);

	switch (guiParams.draw3){
		case "copy":
			activeShaderProgram = shaderPrograms.fullscreenCopy;
			break;
		case "ssr":
			activeShaderProgram = shaderPrograms.ssr;
			break;
		case "ssrCoarseFine":
			activeShaderProgram = shaderPrograms.ssrCoarseFine;
			break;
		case "ssrCoarseFine2":
			activeShaderProgram = shaderPrograms.ssrCoarseFine2;
			break;
		case "simpleReflection":
			activeShaderProgram = shaderPrograms.simpleReflection;
			break;
	}
	//TODO move this code to a function - DRY
	gl.clearColor(0,1,0,1);
	gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);

	gl.useProgram(activeShaderProgram);

	gl.uniform1i(activeShaderProgram.uniforms.uSampler, 0);

	if (guiParams.draw3 == "copy"){
		bind2dTextureIfRequired(stage3View.texture);
	}

	enableDisableAttributes(activeShaderProgram);

	if (activeShaderProgram.uniforms.uInvGamma){
		gl.uniform1f(activeShaderProgram.uniforms.uInvGamma, 1);
	}
	if (activeShaderProgram.uniforms.uSamplerNorms){
		gl.uniform1i(activeShaderProgram.uniforms.uSamplerNorms, 1);
	}
	if (activeShaderProgram.uniforms.uScreenDelta){
		gl.uniform2f(activeShaderProgram.uniforms.uScreenDelta, 1/gl.viewportWidth, 1/gl.viewportHeight);
	}
	if (activeShaderProgram.uniforms.uSamplerColors){
		gl.uniform1i(activeShaderProgram.uniforms.uSamplerColors, 2);
		bind2dTextureIfRequired(stage3View.texture, gl.TEXTURE2);
	}
	if (activeShaderProgram.uniforms.uSamplerCube){
		gl.activeTexture(gl.TEXTURE4);
		gl.uniform1i(activeShaderProgram.uniforms.uSamplerCube, 4);	//??
		gl.bindTexture(gl.TEXTURE_CUBE_MAP, cubemapTexture)
		//bind2dTextureIfRequired(cubemapTexture, gl.TEXTURE_CUBE_MAP);
	}
	if (activeShaderProgram.uniforms.uRotationMat){
		//todo use some existing method to set from mat4 ? can't find docs for glmatrix 1.3.7
		//maybe update to newer, or write own matrix stuff
		for (var ii=0;ii<3;ii++){
			for (var jj=0;jj<3;jj++){
				// rotMat[ii+3*jj] = mvMatrix[ii+4*jj];
				rotMat[jj+3*ii] = mvMatrix[ii+4*jj];
			}
		}

		gl.uniformMatrix3fv(activeShaderProgram.uniforms.uRotationMat, false, rotMat);
	}
	if (activeShaderProgram.uniforms.uScreenDelta){
        gl.uniform2f(activeShaderProgram.uniforms.uScreenDelta, 1/gl.viewportWidth, 1/gl.viewportHeight);
    }

	drawObjectFromBuffers(fsBuffers, activeShaderProgram);
	
}

function iterateMechanics(frameTime){
    

    //TODO mechanics, controls
}


function drawObjectFromBuffers(bufferObj, shaderProg){
	prepBuffersForDrawing(bufferObj, shaderProg);
	drawObjectFromPreppedBuffers(bufferObj, shaderProg);
}
function prepBuffersForDrawing(bufferObj, shaderProg){
	enableDisableAttributes(shaderProg);	//TODO more this to shadersetup!!
	
	gl.bindBuffer(gl.ARRAY_BUFFER, bufferObj.vertexPositionBuffer);
    gl.vertexAttribPointer(shaderProg.attributes.aVertexPosition, bufferObj.vertexPositionBuffer.itemSize, gl.FLOAT, false, 0, 0);
	
	if (bufferObj.vertexNormalBuffer && shaderProg.attributes.aVertexNormal){
		gl.bindBuffer(gl.ARRAY_BUFFER, bufferObj.vertexNormalBuffer);
		gl.vertexAttribPointer(shaderProg.attributes.aVertexNormal, bufferObj.vertexNormalBuffer.itemSize, gl.FLOAT, false, 0, 0);
	}
	if (bufferObj.vertexTangentBuffer && shaderProg.attributes.aVertexTangent){
		gl.bindBuffer(gl.ARRAY_BUFFER, bufferObj.vertexTangentBuffer);
		gl.vertexAttribPointer(shaderProg.attributes.aVertexTangent, bufferObj.vertexTangentBuffer.itemSize, gl.FLOAT, false, 0, 0);
	}
	if (bufferObj.vertexBinormalBuffer && shaderProg.attributes.aVertexBinormal){
		gl.bindBuffer(gl.ARRAY_BUFFER, bufferObj.vertexBinormalBuffer);
		gl.vertexAttribPointer(shaderProg.attributes.aVertexBinormal, bufferObj.vertexBinormalBuffer.itemSize, gl.FLOAT, false, 0, 0);
	}
	if (bufferObj.vertexTextureCoordBuffer && shaderProg.attributes.aTextureCoord){
		gl.bindBuffer(gl.ARRAY_BUFFER, bufferObj.vertexTextureCoordBuffer);
		gl.vertexAttribPointer(shaderProg.attributes.aTextureCoord, bufferObj.vertexTextureCoordBuffer.itemSize, gl.FLOAT, false, 0, 0);
		//bind2dTextureIfRequired(texture);
		gl.uniform1i(shaderProg.uniforms.uSampler, 0);
	}

	gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, bufferObj.vertexIndexBuffer);

	if (shaderProg.uniforms.uPMatrix){
		gl.uniformMatrix4fv(shaderProg.uniforms.uPMatrix, false, pMatrix);
	}
}

function drawObjectFromPreppedBuffers(bufferObj, shaderProg){
	if (shaderProg.uniforms.uMVMatrix){
		gl.uniformMatrix4fv(shaderProg.uniforms.uMVMatrix, false, mvMatrix);
	}
	gl.drawElements(gl.TRIANGLES, bufferObj.vertexIndexBuffer.numItems, gl.UNSIGNED_SHORT, 0);
}


var bind2dTextureIfRequired = (function createBind2dTextureIfRequiredFunction(){
	var currentlyBoundTextures=[];
	var currentBoundTex;
	return function(texToBind, texId = gl.TEXTURE0){	//TODO use different texture indices to keep textures loaded?
								//curently just assuming using tex 0, already set as active texture (is set active texture a fast gl call?)
		currentBoundTex = currentlyBoundTextures[texId];	//note that ids typically high numbers. gl.TEXTURE0 and so on. seem to be consecutive numbers but don't know if guaranteed.
		//if (texToBind != currentBoundTex){
            if (true){
			gl.activeTexture(texId);
			gl.bindTexture(gl.TEXTURE_2D, texToBind);
			currentlyBoundTextures[texId] = texToBind;
		}
	}
})();

var enableDisableAttributes = (function generateEnableDisableAttributesFunc(){
	var numEnabled = 0;
	
	return function(shaderProg){
		
		var numToBeEnabled = shaderProg.numActiveAttribs;
		if (numToBeEnabled>numEnabled){
			for (var ii=numEnabled;ii<numToBeEnabled;ii++){
				gl.enableVertexAttribArray(ii);
			}
		}
		if (numToBeEnabled<numEnabled){
			for (var ii=numToBeEnabled;ii<numEnabled;ii++){
				gl.disableVertexAttribArray(ii);
			}
		}
		numEnabled = numToBeEnabled;
	};
})();



//from http://learningwebgl.com/blog/?p=1786
var rttView={};
var simpleColorView={};
var blurView={};
var stage3View={};

function setRttSize(view, width, height){	
	if (view.sizeX == width && view.sizeY == height){return;}	// avoid setting again if same numbers ( has speed impact)
                                                                    //todo check for memory leak
                                                                    
    console.log("resizing.", arguments)

	view.sizeX = width;
	view.sizeY = height;
		
	view.framebuffer.width = width;
	view.framebuffer.height = height;	
	
    bind2dTextureIfRequired(view.texture);
	gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, view.framebuffer.width, view.framebuffer.height, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
	
    bind2dTextureIfRequired(view.depthTexture);
	gl.texImage2D(gl.TEXTURE_2D, 0, gl.DEPTH_COMPONENT, view.framebuffer.width, view.framebuffer.height, 0, gl.DEPTH_COMPONENT, gl.UNSIGNED_INT , null);	//can use gl.UNSIGNED_BYTE , gl.UNSIGNED_SHORT here but get depth fighting (though only on spaceship) gl.UNSIGNED_INT stops z-fighting, could use WEBGL_depth_texture UNSIGNED_INT_24_8_WEBGL .
	//note that possibly gl.UNSIGNED_INT might help z-fighting without needing to do custom depth writing.
	
    bind2dTextureIfRequired(null);
    
	var renderbuffer = gl.createRenderbuffer();
	gl.bindRenderbuffer(gl.RENDERBUFFER, renderbuffer);
	gl.renderbufferStorage(gl.RENDERBUFFER, gl.DEPTH_COMPONENT16, view.framebuffer.width, view.framebuffer.height); // TODO what is difference gl.DEPTH_COMPONENT, gl.DEPTH_COMPONENT16 ?

//	gl.bindFramebuffer(gl.FRAMEBUFFER, view.framebuffer);
	
	gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, view.texture, 0);
	gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.TEXTURE_2D, view.depthTexture, 0);
	//gl.framebufferRenderbuffer(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, gl.RENDERBUFFER, renderbuffer);
	
	gl.bindRenderbuffer(gl.RENDERBUFFER, null);
//	gl.bindFramebuffer(gl.FRAMEBUFFER, null);
}


function initTextureFramebuffer(view, useNearestFiltering) {
	var filterType = useNearestFiltering ? gl.NEAREST : gl.LINEAR;
	view.framebuffer = gl.createFramebuffer();

	view.texture = gl.createTexture();
	gl.bindTexture(gl.TEXTURE_2D, view.texture);
	gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
	gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);

	gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, filterType);
	gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, filterType);
	//gl.generateMipmap(gl.TEXTURE_2D);
	
	view.depthTexture = gl.createTexture();
	gl.bindTexture(gl.TEXTURE_2D, view.depthTexture);
	gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST);
	gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST);
	gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
	gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
	
	gl.bindFramebuffer(gl.FRAMEBUFFER, view.framebuffer);
	setRttSize( view, 512, 512);	//overwritten right away, so little point having here.
	
}



//cube map code from http://www.humus.name/cubemapviewer.js (relatively unmodified)
function loadCubeMap(base)
{
	var texture  = gl.createTexture();
	skyboxImages = [];
	gl.bindTexture(gl.TEXTURE_CUBE_MAP, texture );
	gl.texParameteri(gl.TEXTURE_CUBE_MAP, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
	gl.texParameteri(gl.TEXTURE_CUBE_MAP, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
	//gl.texParameteri(gl.TEXTURE_CUBE_MAP, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
	gl.texParameteri(gl.TEXTURE_CUBE_MAP, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
	gl.texParameteri(gl.TEXTURE_CUBE_MAP, gl.TEXTURE_MAG_FILTER, gl.LINEAR);

	var faces = [["ft.jpg", gl.TEXTURE_CUBE_MAP_POSITIVE_X],
				 ["bk.jpg", gl.TEXTURE_CUBE_MAP_NEGATIVE_X],
				 ["up.jpg", gl.TEXTURE_CUBE_MAP_POSITIVE_Y],
				 ["dn.jpg", gl.TEXTURE_CUBE_MAP_NEGATIVE_Y],
				 ["rt.jpg", gl.TEXTURE_CUBE_MAP_POSITIVE_Z],
				 ["lf.jpg", gl.TEXTURE_CUBE_MAP_NEGATIVE_Z]];
	//var image_counter=0;
	for (var i = 0; i < faces.length; i++)
	{
		var face = faces[i][1];
		var image = new Image();
		image.onload = function (texture, face, image) {
			return function () {
				gl.bindTexture(gl.TEXTURE_CUBE_MAP, texture);
				gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, false);				
				gl.texImage2D(face, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, image);
								
				//image_counter++;
				//if (image_counter == 6)
				//{
				//	gl.generateMipmap(gl.TEXTURE_CUBE_MAP);
				//}		//no need for mipmap because skybox is usually magnified
						//since 256x256, fov~90, screens <256 pix high uncommon
				//requestAnimationFrame(draw);
			}
		}(texture, face, image);
		image.src = base + '/' + faces[i][0];
	}
	return texture;
}