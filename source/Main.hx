package;

import debug.FPSCounter;

import flixel.graphics.FlxGraphic;
import flixel.FlxGame;
import flixel.FlxState;
import haxe.io.Path;
import openfl.Assets;
import openfl.Lib;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.display.StageScaleMode;
import lime.app.Application;
import states.TitleState;

#if HSCRIPT_ALLOWED
import crowplexus.iris.Iris;
import psychlua.HScript.HScriptInfos;
#end

#if (linux || mac)
import lime.graphics.Image;
#end

#if desktop
import backend.ALSoftConfig;
#end

#if CRASH_HANDLER
import openfl.events.UncaughtErrorEvent;
import haxe.CallStack;
import haxe.io.Path;
#end

import backend.Highscore;

#if (linux && !debug)
@:cppInclude('./external/gamemode_client.h')
@:cppFileCode('#define GAMEMODE_AUTO')
#end

class Main extends Sprite
{
	public static final game = {
		width: 1280,
		height: 720,
		initialState: TitleState,
		framerate: 60,
		skipSplash: true,
		startFullscreen: false
	};

	public static var fpsVar:FPSCounter;

	public static function main():Void
	{
		Lib.current.addChild(new Main());
	}

	public function new()
	{
		super();

		#if (cpp && windows)
		backend.Native.fixScaling();
		#end

		#if mobile
		mobile.StorageUtil.init();

		// إن لم تكن صلاحية "الوصول لكل الملفات" ممنوحة، نطلبها ونتوقف
		if (!mobile.StorageUtil.hasStoragePermission()) {
			showPermissionGate();
			return;
		}

		// عند الوصول هنا: الصلاحية ممنوحة فعلاً
		mobile.StorageUtil.copyBundledFiles();
		#end

		launchGame();
	}

	// ============================================================
	// بوابة الصلاحيات (Android فقط)
	// ============================================================
	#if mobile
	var _gateSprite:Sprite = null;
	var _gateText:openfl.text.TextField = null;
	var _gateButton:Sprite = null;

	function showPermissionGate():Void
	{
		_gateSprite = new Sprite();

		var bg = new openfl.display.Sprite();
		bg.graphics.beginFill(0x1E1E1E);
		bg.graphics.drawRect(0, 0, Lib.current.stage.stageWidth, Lib.current.stage.stageHeight);
		bg.graphics.endFill();
		_gateSprite.addChild(bg);

		_gateText = new openfl.text.TextField();
		_gateText.text = "Storage permission is required.\n\nTap the button below, enable \"All files access\" for this app,\nthen return to the game.";
		_gateText.textColor = 0xFFFFFF;
		_gateText.multiline = true;
		_gateText.wordWrap = true;
		_gateText.autoSize = openfl.text.TextFieldAutoSize.LEFT;
		_gateText.x = 40;
		_gateText.y = 40;
		_gateText.width = Lib.current.stage.stageWidth - 80;
		_gateSprite.addChild(_gateText);

		// زر الطلب
		_gateButton = new Sprite();
		_gateButton.graphics.beginFill(0x3498DB);
		_gateButton.graphics.drawRoundRect(0, 0, 300, 80, 12, 12);
		_gateButton.graphics.endFill();
		_gateButton.x = (Lib.current.stage.stageWidth - 300) / 2;
		_gateButton.y = Lib.current.stage.stageHeight - 140;

		var btnLabel = new openfl.text.TextField();
		btnLabel.text = "Open Settings";
		btnLabel.textColor = 0xFFFFFF;
		btnLabel.autoSize = openfl.text.TextFieldAutoSize.CENTER;
		btnLabel.x = (300 - btnLabel.width) / 2;
		btnLabel.y = (80 - btnLabel.height) / 2;
		_gateButton.addChild(btnLabel);

		_gateButton.addEventListener(openfl.events.MouseEvent.CLICK, function(_) {
			mobile.StorageUtil.requestStoragePermission();
		});
		// دعم لمسي أيضاً
		_gateButton.addEventListener(openfl.events.TouchEvent.TOUCH_TAP, function(_) {
			mobile.StorageUtil.requestStoragePermission();
		});

		_gateSprite.addChild(_gateButton);
		addChild(_gateSprite);

		// إصلاح: استخدام ENTER_FRAME بدلاً من haxe.Timer لمنع انهيار اللعبة
		// haxe.Timer يعمل في Thread منفصل ولا يمكنه تعديل واجهة المستخدم
		addEventListener(Event.ENTER_FRAME, onPermissionPoll);
	}

	function onPermissionPoll(?e:Event):Void
	{
		if (!mobile.StorageUtil.hasStoragePermission()) return;

		// الصلاحية منحت — نظّف وأزل المستمع
		removeEventListener(Event.ENTER_FRAME, onPermissionPoll);

		if (_gateSprite != null && _gateSprite.parent != null) {
			_gateSprite.parent.removeChild(_gateSprite);
		}
		_gateSprite = null;
		_gateText = null;
		_gateButton = null;

		trace('[Main] Storage permission granted, continuing launch.');

		try {
			mobile.StorageUtil.copyBundledFiles();
		} catch (e:Dynamic) {
			trace('[Main] copyBundledFiles failed: ' + e);
		}

		launchGame();
	}
	#end

	// ============================================================
	// بدء اللعبة الفعلي (منطق new() الأصلي)
	// ============================================================
	function launchGame():Void
	{
		#if VIDEOS_ALLOWED
		hxvlc.util.Handle.init(#if (hxvlc >= "1.8.0")  ['--no-lua'] #end);
		#end
		
		#if LUA_ALLOWED
		Mods.pushGlobalMods();
		#end
		Mods.loadTopMod();

		FlxG.save.bind('funkin', CoolUtil.getSavePath());
		Highscore.load();

		#if HSCRIPT_ALLOWED
		Iris.warn = function(x, ?pos:haxe.PosInfos) {
			Iris.logLevel(WARN, x, pos);
			var newPos:HScriptInfos = cast pos;
			if (newPos.showLine == null) newPos.showLine = true;
			var msgInfo:String = (newPos.funcName != null ? '(${newPos.funcName}) - ' : '')  + '${newPos.fileName}:';
			#if LUA_ALLOWED
			if (newPos.isLua == true) {
				msgInfo += 'HScript:';
				newPos.showLine = false;
			}
			#end
			if (newPos.showLine == true) {
				msgInfo += '${newPos.lineNumber}:';
			}
			msgInfo += ' $x';
			if (PlayState.instance != null)
				PlayState.instance.addTextToDebug('WARNING: $msgInfo', FlxColor.YELLOW);
		}
		Iris.error = function(x, ?pos:haxe.PosInfos) {
			Iris.logLevel(ERROR, x, pos);
			var newPos:HScriptInfos = cast pos;
			if (newPos.showLine == null) newPos.showLine = true;
			var msgInfo:String = (newPos.funcName != null ? '(${newPos.funcName}) - ' : '')  + '${newPos.fileName}:';
			#if LUA_ALLOWED
			if (newPos.isLua == true) {
				msgInfo += 'HScript:';
				newPos.showLine = false;
			}
			#end
			if (newPos.showLine == true) {
				msgInfo += '${newPos.lineNumber}:';
			}
			msgInfo += ' $x';
			if (PlayState.instance != null)
				PlayState.instance.addTextToDebug('ERROR: $msgInfo', FlxColor.RED);
		}
		Iris.fatal = function(x, ?pos:haxe.PosInfos) {
			Iris.logLevel(FATAL, x, pos);
			var newPos:HScriptInfos = cast pos;
			if (newPos.showLine == null) newPos.showLine = true;
			var msgInfo:String = (newPos.funcName != null ? '(${newPos.funcName}) - ' : '')  + '${newPos.fileName}:';
			#if LUA_ALLOWED
			if (newPos.isLua == true) {
				msgInfo += 'HScript:';
				newPos.showLine = false;
			}
			#end
			if (newPos.showLine == true) {
				msgInfo += '${newPos.lineNumber}:';
			}
			msgInfo += ' $x';
			if (PlayState.instance != null)
				PlayState.instance.addTextToDebug('FATAL: $msgInfo', 0xFFBB0000);
		}
		#end

		#if LUA_ALLOWED Lua.set_callbacks_function(cpp.Callable.fromStaticFunction(psychlua.CallbackHandler.call)); #end
		Controls.instance = new Controls();
		ClientPrefs.loadDefaultKeys();
		#if ACHIEVEMENTS_ALLOWED Achievements.load(); #end
		addChild(new FlxGame(game.width, game.height, game.initialState, game.framerate, game.framerate, game.skipSplash, game.startFullscreen));

		#if !mobile
		fpsVar = new FPSCounter(10, 3, 0xFFFFFF);
		addChild(fpsVar);
		Lib.current.stage.align = "tl";
		Lib.current.stage.scaleMode = StageScaleMode.NO_SCALE;
		if(fpsVar != null) {
			fpsVar.visible = ClientPrefs.data.showFPS;
		}
		#end

		#if (linux || mac)
		var icon = Image.fromFile("icon.png");
		Lib.current.stage.window.setIcon(icon);
		#end

		#if html5
		FlxG.autoPause = false;
		FlxG.mouse.visible = false;
		#end

		FlxG.fixedTimestep = false;
		FlxG.game.focusLostFramerate = 60;
		FlxG.keys.preventDefaultKeys = [TAB];
		
		#if mobile
		// تفعيل MobileScaleMode لحل مشكلة الشاشة السوداء ودعم النوتش
		FlxG.scaleMode = new mobile.MobileScaleMode();
		#end
		
		#if CRASH_HANDLER
		Lib.current.loaderInfo.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onCrash);
		#end

		#if DISCORD_ALLOWED
		DiscordClient.prepare();
		#end

		FlxG.signals.gameResized.add(function (w, h) {
		     if (FlxG.cameras != null) {
			   for (cam in FlxG.cameras.list) {
				if (cam != null && cam.filters != null)
					resetSpriteCache(cam.flashSprite);
			   }
			}
			if (FlxG.game != null)
			resetSpriteCache(FlxG.game);
		});
	}

	static function resetSpriteCache(sprite:Sprite):Void {
		@:privateAccess {
		        sprite.__cacheBitmap = null;
			sprite.__cacheBitmapData = null;
		}
	}

	#if CRASH_HANDLER
	function onCrash(e:UncaughtErrorEvent):Void
	{
		var errMsg:String = "";
		var path:String;
		var callStack:Array<StackItem> = CallStack.exceptionStack(true);
		var dateNow:String = Date.now().toString();

		dateNow = dateNow.replace(" ", "_");
		dateNow = dateNow.replace(":", "'");

		path = "./crash/" + "PsychEngine_" + dateNow + ".txt";

		for (stackItem in callStack)
		{
			switch (stackItem)
			{
				case FilePos(s, file, line, column):
					errMsg += file + " (line " + line + ")\n";
				default:
					Sys.println(stackItem);
			}
		}

		errMsg += "\nUncaught Error: " + e.error;
		#if officialBuild
		errMsg += "\nPlease report this error to the GitHub page: https://github.com/ShadowMario/FNF-PsychEngine";
		#end
		errMsg += "\n\n> Crash Handler written by: sqirra-rng";

		if (!FileSystem.exists("./crash/"))
			FileSystem.createDirectory("./crash/");

		File.saveContent(path, errMsg + "\n");

		Sys.println(errMsg);
		Sys.println("Crash dump saved in " + Path.normalize(path));

		Application.current.window.alert(errMsg, "Error!");
		#if DISCORD_ALLOWED
		DiscordClient.shutdown();
		#end
		Sys.exit(1);
	}
	#end
}