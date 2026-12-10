package mobile;

#if sys
import sys.FileSystem;
import sys.io.File;
#end

import lime.app.Application;
import lime.system.System as LimeSystem;
#if (android && lime)
import lime.system.JNI;
#end

class StorageUtil
{
	public static var MODS_FOLDER:String = 'mods';
	public static var ASSETS_FOLDER:String = 'assets';
	public static var MODS_LIST_FILE:String = 'modsList.txt';

	public static var COPY_FULL_ASSETS:Bool = false;

	public static var externalDirectory:String = '';
	public static var usingExternalStorage:Bool = false;
	public static var initialized:Bool = false;
	public static var initError:String = null;

	// ============================================================
	// التهيئة
	// ============================================================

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
		if (userDir != null) {
			if (userDir.indexOf('/Android/data/') > -1) preferred.push(userDir);
			else fallbacks.push(userDir);
		}

		var appStorage:String = safeApplicationStorageDirectory();
		if (appStorage != null) fallbacks.push(appStorage);
		#else
		preferred.push(Sys.getCwd());
		#end

		var chosen:String = null;
		for (dir in preferred) {
			if (dir != null && dir.length > 0) { chosen = ensureTrailingSlash(dir); break; }
		}

		if (chosen == null) {
			for (dir in fallbacks) {
				if (dir != null && dir.length > 0 && isUsableDirectory(dir)) { chosen = ensureTrailingSlash(dir); break; }
			}
		}

		if (chosen == null) {
			#if sys
			try { chosen = ensureTrailingSlash(Sys.getCwd()); } catch (e:Dynamic) { chosen = './'; }
			#else
			chosen = './';
			#end
		}

		externalDirectory = chosen;
		#if sys
		try { if (externalDirectory.length > 0) Sys.setCwd(externalDirectory); } catch (e:Dynamic) {}
		#end

		try {
			createDirectory(externalDirectory);
			createDirectory(join(MODS_FOLDER));
			createDirectory(join(ASSETS_FOLDER));
			ensureDefaultModsList();
		} catch (e:Dynamic) {
			initError = "Failed to create directories: " + e;
		}

		trace('[StorageUtil] Ready at "' + externalDirectory + '"');
	}

	// ============================================================
	// الصلاحيات
	// ============================================================

	public static function hasStoragePermission():Bool {
		#if (android && lime)
		try {
			var sdkIntField = JNI.createStaticField('android/os/Build$$VERSION', 'SDK_INT', 'I');
			var sdkInt:Int = sdkIntField != null ? sdkIntField.get() : 0;
			if (sdkInt >= 30) {
				var isManager = JNI.createStaticMethod('android/os/Environment', 'isExternalStorageManager', '()Z', true);
				if (isManager != null)
					return isManager() == true;
			}
			return true;
		} catch (e:Dynamic) {
			trace('[StorageUtil] hasStoragePermission error: ' + e);
			return false;
		}
		#else
		return true;
		#end
	}

	public static function requestStoragePermission():Void {
		#if (android && lime)
		try {
			var pkg:String = Application.current.meta.get('packageName');
			if (pkg == null || pkg.length == 0) pkg = 'com.Hamoudiyg.PsychEngine1.0.4';

			var getActivity = JNI.createStaticMethod('org/haxe/lime/Lime', 'getActivity', '()Landroid/app/Activity;', true);
			var uriParse = JNI.createStaticMethod('android/net/Uri', 'parse', '(Ljava/lang/String;)Landroid/net/Uri;', true);
			var intentNew = JNI.createStaticMethod('android/content/Intent', 'new', '(Ljava/lang/String;Landroid/net/Uri;)V', true);

			var activity:Dynamic = getActivity != null ? getActivity() : null;
			var uri:Dynamic = uriParse != null ? uriParse('package:' + pkg) : null;
			var intent:Dynamic = intentNew != null ? intentNew('android.settings.MANAGE_APP_ALL_FILES_ACCESS_PERMISSION', uri) : null;

			if (activity != null && intent != null) {
				var startActivity = JNI.createMemberMethod('android/app/Activity', 'startActivity', '(Landroid/content/Intent;)V', true);
				if (startActivity != null) startActivity(activity, intent);
				trace('[StorageUtil] Permission request intent sent.');
			}
		} catch (e:Dynamic) {
			trace('[StorageUtil] requestStoragePermission failed: ' + e);
		}
		#end
	}

	// ============================================================
	// نسخ الأصول والمودات
	// ============================================================

	public static function copyBundledFiles():Void {
		#if sys
		var markFile = join('.bundled_copied_v2');
		if (FileSystem.exists(markFile)) {
			trace('[StorageUtil] Bundled files already copied. Skipping.');
			return;
		}

		trace('[StorageUtil] Copying bundled mods and assets to external storage...');

		var totalMods:Int = copyFromAssets('mods/', join('mods/'));

		var assetFolders:Array<String> = COPY_FULL_ASSETS
			? ['assets/fonts/', 'assets/shared/', 'assets/week_assets/', 'assets/songs/', 'assets/videos/']
			: ['assets/fonts/', 'assets/shared/', 'assets/week_assets/'];

		var totalAssets:Int = 0;
		for (folder in assetFolders)
			totalAssets += copyFromAssets(folder, join(folder));

		try { File.saveContent(markFile, 'true'); }
		catch (e:Dynamic) { trace('[StorageUtil] Failed to write copy marker: ' + e); }

		trace('[StorageUtil] Copy complete. mods=' + totalMods + ', assets=' + totalAssets);
		#end
	}

	#if sys
	static function copyFromAssets(prefix:String, destPrefix:String):Int {
		var count = 0;
		try {
			var allAssets:Array<String> = lime.utils.Assets.list();
			for (asset in allAssets) {
				if (asset == null || !StringTools.startsWith(asset, prefix)) continue;
				var relative:String = asset.substr(prefix.length);
				if (relative.length == 0) continue;

				var dest:String = destPrefix + relative;
				var parent:String = haxe.io.Path.directory(dest);
				if (parent != null && parent.length > 0) createDirectory(parent);
				if (FileSystem.exists(dest)) continue;

				var bytes:haxe.io.Bytes = lime.utils.Assets.getBytes(asset);
				if (bytes != null && bytes.length > 0) {
					File.saveBytes(dest, bytes);
					count++;
				}
			}
		} catch (e:Dynamic) {
			trace('[StorageUtil] copyFromAssets("' + prefix + '") error: ' + e);
		}
		return count;
	}
	#end

	// ============================================================
	// مساعدات المسارات
	// ============================================================

	public static function resolve(path:String):String {
		if (path == null) return externalDirectory;
		if (path.length == 0) return externalDirectory;
		if (path.charAt(0) == '/') return path;
		return externalDirectory + path;
	}

	public static function join(relative:String):String return resolve(relative);

	public static function ensureTrailingSlash(path:String):String {
		if (path == null || path.length == 0) return path;
		var last:String = path.charAt(path.length - 1);
		if (last == '/' || last == '\\') return path;
		return path + '/';
	}

	public static function exists(path:String):Bool {
		#if sys
		try { return FileSystem.exists(resolve(path)); } catch (e:Dynamic) {}
		#end
		return false;
	}

	public static function createDirectory(path:String):Bool {
		#if sys
		try {
			var full = resolve(path);
			if (FileSystem.exists(full)) return FileSystem.isDirectory(full);
			FileSystem.createDirectory(full);
			return true;
		} catch (e:Dynamic) {}
		#end
		return false;
	}

	public static function saveContent(path:String, data:String):Bool {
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

	/**
	 * قراءة محتوى ملف نصي من التخزين الخارجي.
	 * تُستخدم من CustomPad.load() و MobileControls لقراءة ملفات الإعداد.
	 */
	public static function getContent(path:String):String {
		#if sys
		try {
			var full = resolve(path);
			if (FileSystem.exists(full) && !FileSystem.isDirectory(full))
				return File.getContent(full);
		} catch (e:Dynamic) {
			trace('[StorageUtil] getContent error for "$path": ' + e);
		}
		#end
		return null;
	}

	public static function ensureDefaultModsList():Void {
		var file = join(MODS_LIST_FILE);
		if (!exists(file)) saveContent(file, '');
	}

	// ============================================================
	// مسارات المودات (تُستدعى من Paths.hx)
	// ============================================================

	/**
	 * المسار الخارجي الكامل لمود محدد:
	 *   modsPath()            → <external>/mods/
	 *   modsPath('myMod')     → <external>/mods/myMod
	 */
	public static function modsPath(key:String = ''):String
	{
		var base:String = ensureTrailingSlash(join(MODS_FOLDER));
		if (key == null || key.length == 0) return base;
		return base + key;
	}

	// ============================================================
	// Android-specific
	// ============================================================

	#if android
	static function androidExternalFilesPath():String {
		try {
			var pkg = Application.current.meta.get('packageName');
			if (pkg != null && pkg.length > 0) {
				return '/storage/emulated/0/Android/data/' + pkg + '/files/';
			}
			trace('[StorageUtil] WARNING: meta.get("packageName") returned null!');
		} catch (e:Dynamic) {
			trace('[StorageUtil] ERROR reading packageName: ' + e);
		}
		return '/storage/emulated/0/Android/data/com.Hamoudiyg.PsychEngine1.0.4/files/';
	}
	#end

	static function safeUserDirectory():String {
		try { var d = LimeSystem.userDirectory; if (d != null && d.length > 0) return d; } catch (e:Dynamic) {}
		return null;
	}

	static function safeApplicationStorageDirectory():String {
		try { var d = LimeSystem.applicationStorageDirectory; if (d != null && d.length > 0) return d; } catch (e:Dynamic) {}
		return null;
	}

	static function isUsableDirectory(dir:String):Bool {
		#if sys
		try { var full = ensureTrailingSlash(dir); return FileSystem.exists(full) && FileSystem.isDirectory(full); } catch (e:Dynamic) {}
		#end
		return true;
	}
}