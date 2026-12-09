package shaders;

import flixel.system.FlxAssets.FlxShader;
import flixel.addons.display.FlxRuntimeShader;
import lime.graphics.opengl.GLProgram;
import lime.app.Application;

/**
 * Shader base classes that never take the whole app down.
 *
 * Every shader source goes through `ShaderCompat.prepareFragment()` (GL_ES
 * precision injection) and the actual GL program creation is wrapped in
 * try/catch, so a shader written for desktop OpenGL/GLSL 120 that a Mali or
 * Adreno driver rejects only produces a warning + a crash log instead of a
 * hard crash.
 */
class ErrorHandledShader extends FlxShader implements IErrorHandler
{
	public var shaderName:String = '';
	public dynamic function onError(error:Dynamic):Void {}

	public function new(?shaderName:String)
	{
		this.shaderName = shaderName;
		super();
	}

	override function __createGLProgram(vertexSource:String, fragmentSource:String):GLProgram
	{
		try
		{
			final res = super.__createGLProgram(ShaderCompat.prepareVertex(vertexSource), ShaderCompat.prepareFragment(fragmentSource));
			return res;
		}
		catch (error:Dynamic)
		{
			ErrorHandledShader.crashSave(this.shaderName, error, onError);
			return null;
		}
	}

	public static function crashSave(shaderName:String, error:Dynamic, onError:Dynamic) // prevent the app from dying immediately
	{
		if (shaderName == null) shaderName = 'unnamed';
		var alertTitle:String = 'Error on Shader: "$shaderName"';

		trace('[Shader] $alertTitle -> $error');

		#if !debug
		// Save a crash log on Release builds
		var errMsg:String = "";
		var dateNow:String = Date.now().toString().replace(" ", "_").replace(":", "'");

		var crashLogPath:String = './crash/shader_${shaderName}_${dateNow}.txt';
		try
		{
			if (!FileSystem.exists('./crash/'))
				FileSystem.createDirectory('./crash/');
			File.saveContent(crashLogPath, Std.string(error));
			trace('[Shader] Error log saved at: $crashLogPath');
		}
		catch (e:Dynamic)
		{
			trace('[Shader] Could not save the error log: $e');
		}

		#if !mobile
		alert(alertTitle, 'Error log saved at: $crashLogPath');
		#end
		#else
		#if !mobile
		alert(alertTitle, 'Error logs aren\'t created on debug builds, check the trace log instead.');
		#end
		#end

		if (onError != null)
		{
			try
			{
				onError(error);
			}
			catch (e:Dynamic)
			{
				trace('[Shader] onError callback failed: $e');
			}
		}
	}

	/** `Window.alert()` is fine on desktop but can misbehave (or block) on Android. */
	static function alert(title:String, message:String):Void
	{
		try
		{
			if (Application.current != null && Application.current.window != null)
				Application.current.window.alert(message, title);
		}
		catch (e:Dynamic)
		{
			trace('[Shader] Could not show "$title": $e');
		}
	}
}

class ErrorHandledRuntimeShader extends FlxRuntimeShader implements IErrorHandler
{
	public var shaderName:String = '';
	public dynamic function onError(error:Dynamic):Void {}

	public function new(?shaderName:String, ?fragmentSource:String, ?vertexSource:String)
	{
		this.shaderName = shaderName;
		super(fragmentSource, vertexSource);
	}

	override function __createGLProgram(vertexSource:String, fragmentSource:String):GLProgram
	{
		try
		{
			final res = super.__createGLProgram(ShaderCompat.prepareVertex(vertexSource), ShaderCompat.prepareFragment(fragmentSource));
			return res;
		}
		catch (error:Dynamic)
		{
			ErrorHandledShader.crashSave(this.shaderName, error, onError);
			return null;
		}
	}
}

interface IErrorHandler
{
	public var shaderName:String;
	public dynamic function onError(error:Dynamic):Void;
}
