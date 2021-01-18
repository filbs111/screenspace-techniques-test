var scene = (function(){
    var sceneObjects = [];   //TODO object oriented

    function getObjects(){
        return sceneObjects;
    }
    function addObject(buffers, position, scale, rotation, color){
        sceneObjects.push({
            buffers,
            position,
            scale:[scale,scale,scale],
            rotation,
            color
        })
    }

    return {
        addObject,
        getObjects
    }
})();