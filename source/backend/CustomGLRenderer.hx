package backend;

import openfl.display.OpenGLView;
import openfl.events.Event;
import openfl.geom.Rectangle;
import lime.graphics.OpenGLRenderContext;
import lime.graphics.opengl.GLProgram;
import lime.graphics.opengl.GLBuffer;
import lime.utils.Float32Array;
import flixel.FlxG;

class CustomGLRenderer extends OpenGLView
{
	private var program:GLProgram;
	private var vbo:GLBuffer;
	private var initialized:Bool = false;

	// Lightweight GLSL ES 1.00 / Desktop GL 1.20 compatible shaders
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

	private var elapsedTime:Float = 0.0;

	public function new()
	{
		super();
		if (OpenGLView.isSupported)
		{
			this.render = onRender;
		}
	}

	private function initGL(gl:OpenGLRenderContext):Void
	{
		var vs = compileShader(gl, gl.VERTEX_SHADER, VERTEX_SHADER);
		var fs = compileShader(gl, gl.FRAGMENT_SHADER, FRAGMENT_SHADER);

		program = gl.createProgram();
		gl.attachShader(program, vs);
		gl.attachShader(program, fs);
		gl.linkProgram(program);

		// Fullscreen quad: X, Y, U, V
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

	private function onRender(rect:Rectangle):Void
	{
		var gl:OpenGLRenderContext = FlxG.stage.context3D.gl;
		if (gl == null) return;

		if (!initialized) initGL(gl);

		elapsedTime += FlxG.elapsed;

		// Save/reset blend state so Flixel sprites drawn after this don't break
		gl.useProgram(program);
		gl.bindBuffer(gl.ARRAY_BUFFER, vbo);

		var posLoc = gl.getAttribLocation(program, "aPosition");
		var uvLoc = gl.getAttribLocation(program, "aTexCoord");
		var timeLoc = gl.getUniformLocation(program, "uTime");

		gl.uniform1f(timeLoc, elapsedTime);

		// Stride = 4 floats * 4 bytes = 16 bytes
		gl.enableVertexAttribArray(posLoc);
		gl.vertexAttribPointer(posLoc, 2, gl.FLOAT, false, 16, 0);

		gl.enableVertexAttribArray(uvLoc);
		gl.vertexAttribPointer(uvLoc, 2, gl.FLOAT, false, 16, 8);

		gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);

		// Cleanup state for OpenFL/Flixel's next draw batch
		gl.disableVertexAttribArray(posLoc);
		gl.disableVertexAttribArray(uvLoc);
		gl.bindBuffer(gl.ARRAY_BUFFER, null);
		gl.useProgram(null);
	}
}
