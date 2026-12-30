package backend;

import openfl.display.Sprite;
import openfl.events.RenderEvent;
import lime.graphics.OpenGLRenderContext;
import lime.graphics.opengl.GLProgram;
import lime.graphics.opengl.GLBuffer;
import lime.utils.Float32Array;
import flixel.FlxG;

class CustomGLRenderer extends Sprite
{
	private var program:GLProgram;
	private var vbo:GLBuffer;
	private var initialized:Bool = false;
	private var elapsedTime:Float = 0.0;

	private static inline var VERTEX_SHADER:String = "
		attribute vec2 aPosition;
		attribute vec2 aTexCoord;
		varying vec2 vTexCoord;
		void main() {
			vTexCoord = aTexCoord;
			gl_Position = vec4(aPosition, 0.0, 1.0);
		}
	";

	private static inline var FRAGMENT_SHADER:String = "
		#ifdef GL_ES
		precision mediump float;
		#endif
		varying vec2 vTexCoord;
		uniform float uTime;
		void main() {
			gl_FragColor = vec4(vTexCoord.x, vTexCoord.y, abs(sin(uTime)), 1.0);
		}
	";

	public function new()
	{
		super();
		graphics.beginFill(0x000000, 0.001);
		graphics.drawRect(0, 0, 1, 1);
		graphics.endFill();

		addEventListener(RenderEvent.RENDER_OPENGL, onRenderOpenGL);
	}

	private function getGL():OpenGLRenderContext
	{
		if (FlxG.stage == null || FlxG.stage.window == null || FlxG.stage.window.context == null)
			return null;

		var ctx = FlxG.stage.window.context;
		return switch (ctx.type)
		{
			case OPENGL, OPENGLES, WEBGL: ctx.gl;
			default: null;
		};
	}

	private function initGL(gl:OpenGLRenderContext):Void
	{
		var vs = compileShader(gl, gl.VERTEX_SHADER, VERTEX_SHADER);
		var fs = compileShader(gl, gl.FRAGMENT_SHADER, FRAGMENT_SHADER);

		program = gl.createProgram();
		gl.attachShader(program, vs);
		gl.attachShader(program, fs);
		gl.linkProgram(program);

		var vertices = new Float32Array([
			-1.0, -1.0,  0.0, 0.0,
			 1.0, -1.0,  1.0, 0.0,
			-1.0,  1.0,  0.0, 1.0,
			 1.0,  1.0,  1.0, 1.0
		]);

		vbo = gl.createBuffer();
		gl.bindBuffer(gl.ARRAY_BUFFER, vbo);
		gl.bufferData(gl.ARRAY_BUFFER, vertices.byteLength, vertices, gl.STATIC_DRAW);

		initialized = true;
	}

	private function compileShader(gl:OpenGLRenderContext, type:Int, source:String)
	{
		var shader = gl.createShader(type);
		gl.shaderSource(shader, source);
		gl.compileShader(shader);
		return shader;
	}

	private function onRenderOpenGL(event:RenderEvent):Void
	{
		var gl = getGL();
		if (gl == null) return;

		if (!initialized) initGL(gl);

		elapsedTime += FlxG.elapsed;

		gl.useProgram(program);
		gl.bindBuffer(gl.ARRAY_BUFFER, vbo);

		var posLoc = gl.getAttribLocation(program, "aPosition");
		var uvLoc = gl.getAttribLocation(program, "aTexCoord");
		var timeLoc = gl.getUniformLocation(program, "uTime");

		gl.uniform1f(timeLoc, elapsedTime);

		gl.enableVertexAttribArray(posLoc);
		gl.vertexAttribPointer(posLoc, 2, gl.FLOAT, false, 16, 0);

		gl.enableVertexAttribArray(uvLoc);
		gl.vertexAttribPointer(uvLoc, 2, gl.FLOAT, false, 16, 8);

		gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);

		gl.disableVertexAttribArray(posLoc);
		gl.disableVertexAttribArray(uvLoc);
		gl.bindBuffer(gl.ARRAY_BUFFER, null);
		gl.useProgram(null);
	}

	public function dispose():Void
	{
		removeEventListener(RenderEvent.RENDER_OPENGL, onRenderOpenGL);
		var gl = getGL();
		if (gl != null)
		{
			if (vbo != null) gl.deleteBuffer(vbo);
			if (program != null) gl.deleteProgram(program);
		}
	}
}
