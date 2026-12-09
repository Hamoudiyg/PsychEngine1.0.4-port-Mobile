package mobile;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

import lime.app.Application;
import lime.system.System as LimeSystem;

class StorageUtil
{
	public static var MODS_FOLDER:String = 'mods';
	public static var ASSETS_FOLDER:String = 'assets';
	public static var MODS_LIST_FILE:String = 'modsList.txt';

	public static var externalDirectory:String = '';
	public static var usingExternalStorage:Bool = false;
	public static var initialized:Bool = false;
	public static var initError:String = null;

	static var _writeTestName:String = '.psychengine_storage_test';

	public static function init():Void
	{
		if (initialized) return;
		initialized = true;

		var preferred:Array<String> = [];
		var fallbacks:Array<String> = [];

		#if android
		// محاولة 1: من meta packageName
		var androidDir:String = androidExternalFilesPath();
		if (androidDir != null) preferred.push(androidDir);

		// محاولة 2: من userDirectory إذا كان يحتوي على /Android/data/
		var userDir:String = safeUserDirectory();
		if (userDir != null)
		{
			if (userDir.indexOf('/Android/data/') > -1)
				preferred.push(userDir);
			else
				fallbacks.push(userDir);
		}

		// محاولة 3: internal storage
		var appStorage:String = safeApplicationStorageDirectory();
		if (appStorage != null) fallbacks.push(appStorage);
		#else
		preferred.push(Sys.getCwd());
		#end

		var chosen:String = null;
		var chosenIsExternal:Bool = false;

		for (dir in preferred)
		{
			if (dir == null || dir.length == 0) continue;
			chosen = ensureTrailingSlash(dir);
			chosenIsExternal = true;
			break;
		}

		if (chosen == null)
		{
			for (dir in fallbacks)
			{
				if (dir == null || dir.length == 0) continue;
				if (isUsableDirectory(dir))
				{
					chosen = ensureTrailingSlash(dir);
					chosenIsExternal = false;
					break;
				}
			}
		}

		if (chosen == null)
		{
			#if sys
			try { chosen = ensureTrailingSlash(Sys.getCwd()); } catch (e:Dynamic) { chosen = './'; }
			#else
			chosen = './';
			#end
		}

		externalDirectory = chosen;
		usingExternalStorage = chosenIsExternal;

		#if sys
		try {
			if (externalDirectory.length > 0) Sys.setCwd(externalDirectory);
		} catch (e:Dynamic) {}
		#end

		try {
			createDirectory(externalDirectory);
			createDirectory(join(MODS_FOLDER));
			createDirectory(join(ASSETS_FOLDER));
			ensureDefaultModsList();
		} catch (e:Dynamic) {
			initError = "Failed to create directories: " + e;
		}

		trace('[StorageUtil] Ready at "' + externalDirectory + '" (external: ' + usingExternalStorage + ')');
	}

	// --- Path helpers ---

	public static function resolve(path:String):String
	{
		if (path == null) return externalDirectory;
		if (path.length == 0) return externalDirectory;
		if (isAbsolute(path)) return path;
		return externalDirectory + path;
	}

	public static function join(relative:String):String return resolve(relative);
	public static function modsPath(key:String = ''):String return resolve(MODS_FOLDER + '/' + key);
	public static function assetsPath(key:String = ''):String return resolve(ASSETS_FOLDER + '/' + key);
	public static function modsListPath():String return resolve(MODS_LIST_FILE);

	inline public static function isAbsolute(path:String):Bool
	{
		if (path == null || path.length == 0) return false;
		if (path.charAt(0) == '/') return true;
		if (path.length > 1 && path.charAt(1) == ':') return true;
		return false;
	}

	public static function ensureTrailingSlash(path:String):String
	{
		if (path == null || path.length == 0) return path;
		var last:String = path.charAt(path.length - 1);
		if (last == '/' || last == '\\') return path;
		return path + '/';
	}

	// --- Safe filesystem helpers ---

	public static function exists(path:String):Bool
	{
		#if sys
		try { return FileSystem.exists(resolve(path)); } catch (e:Dynamic) {}
		#end
		return false;
	}

	public static function isDirectory(path:String):Bool
	{
		#if sys
		try {
			var full = resolve(path);
			return FileSystem.exists(full) && FileSystem.isDirectory(full);
		} catch (e:Dynamic) {}
		#end
		return false;
	}

	public static function readDirectory(path:String):Array<String>
	{
		var result:Array<String> = [];
		#if sys
		try {
			var full = resolve(path);
			if (FileSystem.exists(full) && FileSystem.isDirectory(full)) {
				var contents = FileSystem.readDirectory(full);
				if (contents != null) return contents;
			}
		} catch (e:Dynamic) {}
		#end
		return result;
	}

	public static function getContent(path:String):String
	{
		#if sys
		try {
			var full = resolve(path);
			if (FileSystem.exists(full) && !FileSystem.isDirectory(full))
				return File.getContent(full);
		} catch (e:Dynamic) {}
		#end
		return null;
	}

	public static function saveContent(path:String, data:String):Bool
	{
		#if sys
		try {
			var full = resolve(path);
			var parent = haxe.io.Path.directory(full);
			if (parent != null && parent.length > 0) createDirectory(parent);
			File.saveContent(full, data == null ? '' : data);
			return true;
		} catch (e:Dynamic) {}
		#end
		return false;
	}

	public static function createDirectory(path:String):Bool
	{
		#if sys
		try {
			var full = resolve(path);
			if (FileSystem.exists(full)) return FileSystem.isDirectory(full);
			FileSystem.createDirectory(full);
			return true;
		} catch (e:Dynamic) {
			try {
				var parts = resolve(path).replace('\\', '/').split('/');
				var current = path.charAt(0) == '/' ? '/' : '';
				for (part in parts) {
					if (part == null || part.length == 0) continue;
					current = current.length > 0 && current.charAt(current.length - 1) == '/' ? current + part : current + '/' + part;
					if (!FileSystem.exists(current)) FileSystem.createDirectory(current);
				}
				return true;
			} catch (e2:Dynamic) {}
		}
		#end
		return false;
	}

	public static function ensureDefaultModsList():Void
	{
		if (exists(MODS_LIST_FILE)) return;
		saveContent(MODS_LIST_FILE, '');
	}

	// --- Internals ---

	#if android
	static function androidExternalFilesPath():String
	{
		try {
			var pkg:String = null;
			if (Application.current != null && Application.current.meta != null)
				pkg = Application.current.meta.get('packageName');
			if (pkg != null && pkg.length > 0)
				return '/storage/emulated/0/Android/data/' + pkg + '/files/';
		} catch (e:Dynamic) {}

		// Fallback: hardcoded for Pibby Corrupted mod
		return '/storage/emulated/0/Android/data/com.shadowmario.psychengine/files/';
	}
	#end

	static function safeUserDirectory():String
	{
		try {
			var d = LimeSystem.userDirectory;
			if (d != null && d.length > 0) return d;
		} catch (e:Dynamic) {}
		return null;
	}

	static function safeApplicationStorageDirectory():String
	{
		try {
			var d = LimeSystem.applicationStorageDirectory;
			if (d != null && d.length > 0) return d;
		} catch (e:Dynamic) {}
		return null;
	}

	static function isUsableDirectory(dir:String):Bool
	{
		#if sys
		try {
			var full = ensureTrailingSlash(dir);
			return FileSystem.exists(full) && FileSystem.isDirectory(full);
		} catch (e:Dynamic) { return false; }
		#else
		return true;
		#end
	}
}