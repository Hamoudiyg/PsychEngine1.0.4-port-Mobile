package mobile;

import flixel.FlxG;
import flixel.input.keyboard.FlxKey;
import openfl.events.KeyboardEvent;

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
		// On mobile (static platforms) FlxKey can't be null
		if (key == FlxKey.NONE) return false;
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
		// On mobile (static platforms) FlxKey can't be null
		if (key == FlxKey.NONE) return;
		var code:Int = cast key;

		var previous:Int = _counts.exists(code) ? _counts.get(code) : 0;
		var next:Int = down ? previous + 1 : (previous > 0 ? previous - 1 : 0);

		if (next > 0) _counts.set(code, next);
		else _counts.remove(code);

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