package mobile;

import flixel.FlxG;
import flixel.input.keyboard.FlxKey;
import openfl.events.KeyboardEvent;

/**
 * Turns on-screen button presses into real, normal keyboard presses.
 *
 * Why not just fake `FlxG.keys` values? Because mods (and vanilla mechanics such
 * as Freeplay's Space preview) read the keyboard through many different doors:
 *
 *  - `FlxG.keys.justPressed.SPACE`
 *  - Lua `keyboardJustPressed('space')`
 *  - HScript `FlxG.keys.pressed.CTRL`
 *
 * Dispatching a real `KeyboardEvent` on the stage keeps every one of those doors
 * working exactly like a physical keyboard, with no mod changes at all.
 *
 * Reference counting means two buttons mapped to the same key can be held at the
 * same time without the second one "releasing" the key while the first is still
 * down.
 */
class VirtualKeyboard
{
	static var _counts:Map<Int, Int> = new Map<Int, Int>();
	public static var enabled:Bool = true;

	public static function press(key:FlxKey):Void
	{
		hold(key, true);
	}

	public static function release(key:FlxKey):Void
	{
		hold(key, false);
	}

	public static function isDown(key:FlxKey):Bool
	{
		if (key == null || key == FlxKey.NONE) return false;
		var code:Int = cast key;
		return _counts.exists(code) && _counts.get(code) > 0;
	}

	public static function isAnyDown(keys:Array<FlxKey>):Bool
	{
		if (keys == null) return false;
		for (key in keys)
			if (isDown(key)) return true;
		return false;
	}

	/** Releases everything, used when leaving a state or pausing. */
	public static function releaseAll():Void
	{
		if (_counts == null) return;
		var codes:Array<Int> = [];
		for (code in _counts.keys())
			codes.push(code);

		for (code in codes)
		{
			while (_counts.exists(code) && _counts.get(code) > 0)
				hold(cast code, false);
		}
	}

	static function hold(key:FlxKey, down:Bool):Void
	{
		if (key == null || key == FlxKey.NONE) return;
		var code:Int = cast key;

		var previous:Int = _counts.exists(code) ? _counts.get(code) : 0;
		var next:Int = down ? previous + 1 : (previous > 0 ? previous - 1 : 0);

		if (next > 0) _counts.set(code, next);
		else _counts.remove(code);

		// Only the very first press and the very last release reach the game.
		if (previous == 0 && next > 0) dispatch(KeyboardEvent.KEY_DOWN, code);
		else if (previous > 0 && next == 0) dispatch(KeyboardEvent.KEY_UP, code);
	}

	static function dispatch(type:String, keyCode:Int):Void
	{
		if (!enabled) return;
		var stage = FlxG.stage;
		if (stage == null) return;

		try
		{
			stage.dispatchEvent(new KeyboardEvent(type, true, true, 0, keyCode));
		}
		catch (e:Dynamic)
		{
			trace('[VirtualKeyboard] Could not dispatch $type ($keyCode): $e');
		}
	}
}
