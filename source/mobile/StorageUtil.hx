package mobile;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

/**
 * Central place for everything that touches the device filesystem on Android.
 *
 * On Android 13/14/15+ the app can freely read and write its own external
 * app-specific directory (`/storage/emulated/0/Android/data/<package>/files/`)
 * without any permission at all:
 *
 *  - no `WRITE_EXTERNAL_STORAGE`
 *  - no `READ_MEDIA_*`
 *  - no `MANAGE_EXTERNAL_STORAGE`
 *
 * The user can still drop files there with any file manager or with
 * `adb push`, which is exactly what we want for mods and assets.
 *
 * Every filesystem access made by the engine on mobile goes through the
 * safe helpers below. `sys.FileSystem`/`sys.io.File` throw on Android when a
 * path does not exist (or is not readable), so raw calls are wrapped in
 * try/catch to make sure a missing folder can never crash the game.
 */
class StorageUtil
{
	public static var MODS_FOLDER:String = 'mods';
	public static var ASSETS_FOLDER:String = 'assets';
	public static var MODS_LIST_FILE:String = 'modsList.txt';

	/** Absolute path of the app-specific files folder, always with a trailing slash. */
	public static var externalDirectory:String = '';
	/** True when the folder above is the shared, user-accessible `Android/data/.../files` folder. */
	public static var usingExternalStorage:Bool = false;

	public static var initialized:Bool = false;

	static var _writeTestName:String = '.psychengine_storage_test';

	/**
	 * Resolves the storage root, creates `mods/` + `assets/` + `modsList.txt`
	 * and points the working directory there so legacy relative paths
	 * (`modsList.txt`, `./crash/`, ...) keep working.
	 *
	 * Safe to call multiple times, only the first call does any work.
	 */
	public static function init():Void
	{
		if (initialized) return;
		initialized = true;

		var preferred:Array<String> = [];
		var fallbacks:Array<String> = [];

		#if android
		var androidDir:String = androidExternalFilesPath();
		if (androidDir != null) preferred.push(androidDir);

		var userDir:String = safeUserDirectory();
		if (userDir != null)
		{
			if (userDir.indexOf('/Android/data/') > -1)
				preferred.push(userDir);
			else
				fallbacks.push(userDir);
		}

		var appStorage:String = safeApplicationStorageDirectory();
		if (appStorage != null) fallbacks.push(appStorage);
		#elseif mobile
		var appStorage:String = safeApplicationStorageDirectory();
		if (appStorage != null) fallbacks.push(appStorage);

		var userDir:String = safeUserDirectory();
		if (userDir != null) fallbacks.push(userDir);
		#else
		preferred.push(Sys.getCwd());
		#end

		var chosen:String = null;
		var chosenIsExternal:Bool = false;

		for (dir in preferred)
		{
			if (isUsableDirectory(dir))
			{
				chosen = dir;
				chosenIsExternal = true;
				break;
			}
		}

		if (chosen == null)
		{
			for (dir in fallbacks)
			{
				if (isUsableDirectory(dir))
				{
					chosen = dir;
					chosenIsExternal = false;
					break;
				}
			}
		}

		// Nothing was writable (extremely rare). Keep the best guess anyway so
		// every path stays consistent, and let the individual writes fail softly.
		if (chosen == null)
		{
			if (preferred.length > 0) chosen = preferred[0];
			else if (fallbacks.length > 0) chosen = fallbacks[0];
			#if sys
			else chosen = Sys.getCwd();
			#end
		}

		externalDirectory = ensureTrailingSlash(chosen);
		usingExternalStorage = chosenIsExternal;

		#if sys
		// Legacy relative paths keep working even if a mod calls Sys.getCwd().
		try
		{
			if (externalDirectory.length > 0) Sys.setCwd(externalDirectory);
		}
		catch (e:Dynamic)
		{
			trace('[StorageUtil] Could not set the working directory: $e');
		}
		#end

		createDirectory(externalDirectory);
		createDirectory(join(MODS_FOLDER));
		createDirectory(join(ASSETS_FOLDER));
		createDefaultModsList();

		trace('[StorageUtil] Storage ready at "$externalDirectory" (external: $usingExternalStorage)');
	}

	// ---------------------------------------------------------------------
	// Path resolution
	// ---------------------------------------------------------------------

	/** Turns a relative engine path into an absolute one inside the storage root. */
	public static function resolve(path:String):String
	{
		if (path == null) return externalDirectory;
		if (path.length == 0) return externalDirectory;
		if (isAbsolute(path)) return path;
		if (externalDirectory.length == 0) return path;
		return externalDirectory + path;
	}

	public static function join(relative:String):String
	{
		return resolve(relative);
	}

	public static function modsPath(key:String = ''):String
	{
		return resolve(MODS_FOLDER + '/' + key);
	}

	public static function assetsPath(key:String = ''):String
	{
		return resolve(ASSETS_FOLDER + '/' + key);
	}

	public static function modsListPath():String
	{
		return resolve(MODS_LIST_FILE);
	}

	inline public static function isAbsolute(path:String):Bool
	{
		if (path == null || path.length == 0) return false;
		if (path.charAt(0) == '/') return true;
		if (path.length > 1 && path.charAt(1) == ':') return true; // Windows drive
		if (path.length > 1 && path.charAt(0) == '\\' && path.charAt(1) == '\\') return true; // UNC
		return false;
	}

	public static function ensureTrailingSlash(path:String):String
	{
		if (path == null) return '';
		if (path.length == 0) return path;
		var last:String = path.charAt(path.length - 1);
		if (last == '/' || last == '\\') return path;
		return path + '/';
	}

	// ---------------------------------------------------------------------
	// Safe filesystem helpers (never throw)
	// ---------------------------------------------------------------------

	public static function exists(path:String):Bool
	{
		#if sys
		if (path == null || path.length == 0) return false;
		var full:String = resolve(path);
		try
		{
			return FileSystem.exists(full);
		}
		catch (e:Dynamic) {}
		#end
		return false;
	}

	public static function isDirectory(path:String):Bool
	{
		#if sys
		if (path == null || path.length == 0) return false;
		var full:String = resolve(path);
		try
		{
			return FileSystem.exists(full) && FileSystem.isDirectory(full);
		}
		catch (e:Dynamic) {}
		#end
		return false;
	}

	public static function readDirectory(path:String):Array<String>
	{
		var result:Array<String> = [];
		#if sys
		if (path == null || path.length == 0) return result;
		var full:String = resolve(path);
		try
		{
			if (!FileSystem.exists(full) || !FileSystem.isDirectory(full)) return result;
			var contents:Array<String> = FileSystem.readDirectory(full);
			if (contents != null) return contents;
		}
		catch (e:Dynamic)
		{
			trace('[StorageUtil] Could not read directory "$path": $e');
		}
		#end
		return result;
	}

	public static function getContent(path:String):String
	{
		#if sys
		if (path == null || path.length == 0) return null;
		var full:String = resolve(path);
		try
		{
			if (FileSystem.exists(full) && !FileSystem.isDirectory(full))
				return File.getContent(full);
		}
		catch (e:Dynamic)
		{
			trace('[StorageUtil] Could not read file "$path": $e');
		}
		#end
		return null;
	}

	public static function saveContent(path:String, data:String):Bool
	{
		#if sys
		if (path == null || path.length == 0) return false;
		var full:String = resolve(path);
		try
		{
			var parent:String = haxe.io.Path.directory(full);
			if (parent != null && parent.length > 0) createDirectory(parent);
			File.saveContent(full, data == null ? '' : data);
			return true;
		}
		catch (e:Dynamic)
		{
			trace('[StorageUtil] Could not write file "$path": $e');
		}
		#end
		return false;
	}

	public static function createDirectory(path:String):Bool
	{
		#if sys
		if (path == null || path.length == 0) return false;
		var full:String = resolve(path);
		try
		{
			if (FileSystem.exists(full)) return FileSystem.isDirectory(full);
		}
		catch (e:Dynamic) {}

		try
		{
			FileSystem.createDirectory(full);
			return true;
		}
		catch (e:Dynamic)
		{
			// Missing parents: create them one by one.
			try
			{
				var parts:Array<String> = full.replace('\\', '/').split('/');
				var current:String = full.charAt(0) == '/' ? '/' : '';
				for (part in parts)
				{
					if (part == null || part.length == 0) continue;
					current = current.length > 0 && current.charAt(current.length - 1) == '/' ? current + part : current + '/' + part;
					if (!FileSystem.exists(current)) FileSystem.createDirectory(current);
				}
				return true;
			}
			catch (e2:Dynamic)
			{
				trace('[StorageUtil] Could not create directory "$path": $e2');
			}
		}
		#end
		return false;
	}

	/**
	 * Reads a file that may live either in the external folder or inside the APK.
	 * Used by Paths so mods, assets and base game data all work the same way.
	 */
	public static function getExternalOrContent(path:String):String
	{
		var content:String = getContent(path);
		if (content != null) return content;

		try
		{
			if (openfl.utils.Assets.exists(path))
				return openfl.utils.Assets.getText(path);
		}
		catch (e:Dynamic) {}

		return null;
	}

	public static function ensureDefaultModsList():Void
	{
		if (exists(MODS_LIST_FILE)) return;
		saveContent(MODS_LIST_FILE, '');
	}

	// ---------------------------------------------------------------------
	// Internals
	// ---------------------------------------------------------------------

	#if android
	static function androidExternalFilesPath():String
	{
		var packageName:String = null;
		try
		{
			if (lime.app.Application.current != null && lime.app.Application.current.meta != null)
				packageName = lime.app.Application.current.meta.get('packageName');
		}
		catch (e:Dynamic) {}

		if (packageName == null || packageName.length == 0) return null;

		return '/storage/emulated/0/Android/data/$packageName/files/';
	}
	#end

	static function safeUserDirectory():String
	{
		try
		{
			var dir:String = lime.system.System.userDirectory;
			if (dir != null && dir.length > 0) return dir;
		}
		catch (e:Dynamic) {}
		return null;
	}

	static function safeApplicationStorageDirectory():String
	{
		try
		{
			var dir:String = lime.system.System.applicationStorageDirectory;
			if (dir != null && dir.length > 0) return dir;
		}
		catch (e:Dynamic) {}
		return null;
	}

	static function isUsableDirectory(dir:String):Bool
	{
		if (dir == null || dir.length == 0) return false;
		var full:String = ensureTrailingSlash(dir);
		#if sys
		try
		{
			if (!FileSystem.exists(full) || !FileSystem.isDirectory(full)) return false;
		}
		catch (e:Dynamic)
		{
			return false;
		}
		return canWriteTo(full);
		#else
		return true;
		#end
	}

	static function canWriteTo(dir:String):Bool
	{
		#if sys
		var testFile:String = dir + _writeTestName;
		try
		{
			File.saveContent(testFile, 'ok');
			if (FileSystem.exists(testFile)) FileSystem.deleteFile(testFile);
			return true;
		}
		catch (e:Dynamic)
		{
			return false;
		}
		#else
		return true;
		#end
	}
}
