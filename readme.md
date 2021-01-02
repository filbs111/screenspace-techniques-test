Project for testing screen space shaders
========================================

SSAO - Screen Space Ambient Occlusion
-------------------------------------

basic version of this is, per pixel, determine world position from screen position and depth, offset by, say, gaussian distribution of fixed size in world, determine how many of these samples has depth, in screen space, beyond depth buffer. 

A common extension is to use surface normal and sample points in one hemisphere, in direction of normal. Unclear what distribution in hemisphere is commonly used. For standard diffuse lighting expect like dot product.

A problem is unknown nature of volume behind nearest point to camera along viewpoint. Described as "halo" effect. Can model as probability distribution of space being filled as function of nearest point. 0 in front, 1 just behind point, decreases as go further back, distribution depending on typical size of objects in scene. Perhaps can make better estimate by other measured values. (neighbouring pix, std derivs). what about depth variance? (like variance shadow maps?)

Expect a sensible thing is to effectively sample a series of points at different depths by doing integral. 

Expect sensible to consider radial points, moving away from central point in straight line.

Perhaps might consider colour of these points, and standard derivatives. Something like radiosity. Dark objects should provide more occlusion.

For speed likely want random sampling followed by averaging. Maybe smart averaging only for pix with similar derivs, depth, etc

SSR - Screen Space Reflection 
-----------------------------

Similar, using depth buffer, derivatives, bounce ray off screen. Difficulty in finding crossing point. 

Other
-----

combination of above with blurring etc. glossiness, radiosity...

combination with gradient lighting project? create coverage 4 vector, dot with local gradient lighting.