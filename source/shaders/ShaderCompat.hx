package shaders;

import StringTools;

/**
 * Makes desktop-flavoured GLSL survivable on mobile GPUs (Mali / Adreno / PowerVR).
 *
 * On `#if mobile` every fragment shader gets the classic OpenGL ES precision
 * block injected when it does not declare one already:
 *
 * ```
 * #ifdef GL_ES
 * precision mediump float;
 * #endif
 * ```
 *
 * The block is placed after a leading `#version` line if there is one (GLSL
 * requires `#version` to stay the very first token) and is never injected twice.
 *
 * Compilation itself is wrapped in try/catch by `ErrorHandledShader`, so a
 * shader that still refuses to compile only logs a warning instead of killing
 * the app.
 */
class ShaderCompat
{
	public static var ES_PRECISION_BLOCK:String = '#ifdef GL_ES\nprecision mediump float;\n#endif\n';

	/** True when the source already declares a float precision (any precision). */
	public static function hasPrecision(source:String):Bool
	{
		if (source == null || source.length == 0) return false;
		var regex:EReg = ~/(^|\n)[ \t]*precision[ \t]+(lowp|mediump|highp)[ \t]+float[ \t]*;/;
		return regex.match(source);
	}

	public static function prepareFragment(source:String):String
	{
		if (source == null || source.length == 0) return source;

		#if mobile
		if (hasPrecision(source)) return source;
		return insertAfterVersion(source, ES_PRECISION_BLOCK);
		#else
		return source;
		#end
	}

	/** Vertex shaders already get a default precision from OpenFL; kept for API symmetry. */
	public static function prepareVertex(source:String):String
	{
		return source;
	}

	public static function insertAfterVersion(source:String, block:String):String
	{
		if (source == null) return block;

		var trimmed:String = StringTools.trim(source);
		if (!StringTools.startsWith(trimmed, '#version')) return block + source;

		var versionIndex:Int = source.indexOf('#version');
		if (versionIndex < 0) return block + source;

		var lineEnd:Int = source.indexOf('\n', versionIndex);
		if (lineEnd < 0) return source + '\n' + block;

		return source.substring(0, lineEnd + 1) + block + source.substring(lineEnd + 1);
	}
}
