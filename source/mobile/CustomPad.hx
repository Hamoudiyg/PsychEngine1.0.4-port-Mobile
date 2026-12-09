package mobile;

import flixel.FlxG;
import flixel.input.keyboard.FlxKey;
import haxe.Json;

typedef CustomPadButtonData = {
	var id:String;
	@:optional var control:String;
	@:optional var key:String;
	/** Fractions of the screen (0..1), so the pad adapts to every phone. */
	var x:Float;
	var y:Float;
	var w:Float;
	var h:Float;
	@:optional var label:String;
	@:optional var shape:String;
	@:optional var visible:Bool;
}

typedef CustomPadData = {
	var version:Int;
	var buttons:Array<CustomPadButtonData>;
}

/**
 * Fully data driven pad. The layout lives in `<external files>/custompad.json`,
 * so it can be edited from the in-game editor (`CustomPadState`) or with any
 * text editor / `adb pull` + `adb push`, without touching the source code.
 *
 * A missing or broken file always falls back to the built-in layout, a bad pad
 * can never soft-lock the game.
 */
class CustomPad
{
	public static var FILE_NAME:String = 'custompad.json';
	public static var VERSION:Int = 1;

	public static function filePath():String
	{
		return StorageUtil.resolve(FILE_NAME);
	}

	public static function defaultData():CustomPadData
	{
		return {
			version: VERSION,
			buttons: [
				createButton('left', 'note_left', null, 0.02, 0.70, 0.11, 0.21, 'left'),
				createButton('down', 'note_down', null, 0.14, 0.70, 0.11, 0.21, 'down'),
				createButton('up', 'note_up', null, 0.74, 0.70, 0.11, 0.21, 'up'),
				createButton('right', 'note_right', null, 0.86, 0.70, 0.11, 0.21, 'right'),
				createButton('extra1', null, 'SPACE', 0.86, 0.47, 0.10, 0.19, 'extra'),
				createButton('extra2', null, 'SPACE', 0.74, 0.47, 0.10, 0.19, 'extra')
			]
		};
	}

	static function createButton(id:String, control:String, key:String, x:Float, y:Float, w:Float, h:Float, shape:String):CustomPadButtonData
	{
		return {
			id: id,
			control: control,
			key: key,
			x: x,
			y: y,
			w: w,
			h: h,
			label: '',
			shape: shape,
			visible: true
		};
	}

	// ------------------------------------------------------------------
	// Loading / saving
	// ------------------------------------------------------------------

	public static function load():CustomPadData
	{
		var raw:String = StorageUtil.getContent(filePath());
		if (raw == null || raw.length == 0) return defaultData();

		try
		{
			var data:CustomPadData = fromDynamic(Json.parse(raw));
			if (data != null && data.buttons.length > 0) return data;
		}
		catch (e:Dynamic)
		{
			trace('[CustomPad] Broken custompad.json, using the default layout: $e');
		}
		return defaultData();
	}

	public static function save(data:CustomPadData):Bool
	{
		if (data == null) return false;
		data.version = VERSION;
		try
		{
			return StorageUtil.saveContent(filePath(), Json.stringify(data));
		}
		catch (e:Dynamic)
		{
			trace('[CustomPad] Could not save the layout: $e');
			return false;
		}
	}

	public static function fromDynamic(source:Dynamic):CustomPadData
	{
		if (source == null) return null;

		var rawButtons:Dynamic = Reflect.field(source, 'buttons');
		if (rawButtons == null || !Std.isOfType(rawButtons, Array)) return null;

		var buttons:Array<CustomPadButtonData> = [];
		for (entry in (rawButtons : Array<Dynamic>))
		{
			if (entry == null) continue;

			var id:String = readString(entry, 'id', null);
			if (id == null || id.length == 0) continue;

			var button:CustomPadButtonData = {
				id: id,
				control: emptyToNull(readString(entry, 'control', null)),
				key: emptyToNull(readString(entry, 'key', null)),
				x: clamp01(readFloat(entry, 'x', 0)),
				y: clamp01(readFloat(entry, 'y', 0)),
				w: clampSize(readFloat(entry, 'w', 0.1)),
				h: clampSize(readFloat(entry, 'h', 0.2)),
				label: readString(entry, 'label', ''),
				shape: readString(entry, 'shape', shapeFor(id)),
				visible: readBool(entry, 'visible', true)
			};
			buttons.push(button);
		}

		if (buttons.length == 0) return null;

		// The four note directions are mandatory, otherwise the pad is unplayable.
		var defaults:CustomPadData = defaultData();
		for (required in defaults.buttons)
		{
			if (required.control == null) continue;
			var found:Bool = false;
			for (button in buttons)
				if (button.control == required.control) found = true;

			if (!found)
			{
				required.visible = true;
				buttons.push(required);
			}
		}

		return {version: VERSION, buttons: buttons};
	}

	// ------------------------------------------------------------------
	// Building the real buttons
	// ------------------------------------------------------------------

	public static function build(controls:MobileControls, data:CustomPadData):Void
	{
		if (data == null) data = defaultData();

		var screenW:Float = FlxG.width;
		var screenH:Float = FlxG.height;

		for (button in data.buttons)
		{
			if (button == null || button.visible == false) continue;

			var control:String = button.control;
			var key:FlxKey = FlxKey.NONE;

			if (control == null || control.length == 0)
			{
				var keyName:String = button.key;
				if (keyName == null || keyName.length == 0)
				{
					var extraIndex:Int = extraIndexFor(button.id);
					if (extraIndex > 0) keyName = MobileConfig.getExtraKeyName(extraIndex);
				}

				if (keyName != null && keyName.length > 0)
					key = FlxKey.fromString(keyName);
			}

			var label:String = button.label;
			if (label == null || label.length == 0)
			{
				var labelIndex:Int = extraIndexFor(button.id);
				if (labelIndex > 0) label = MobileConfig.extraKeyLabel(labelIndex);
				else if (control == null && button.key != null && button.key.length > 0)
					label = MobileConfig.keyDisplayName(button.key);
			}

			var width:Float = button.w * screenW;
			var height:Float = button.h * screenH;

			controls.addButton(button.id, control, key, button.x * screenW, button.y * screenH, width, height, label,
				button.shape == null ? shapeFor(button.id) : button.shape);
		}
	}

	// ------------------------------------------------------------------
	// Helpers
	// ------------------------------------------------------------------

	static function extraIndexFor(id:String):Int
	{
		if (id == null) return 0;
		if (id == 'extra1' || id == 'extra_1') return 1;
		if (id == 'extra2' || id == 'extra_2') return 2;
		return 0;
	}

	static function shapeFor(id:String):String
	{
		if (id == null) return '';
		return switch (id)
		{
			case 'left', 'down', 'up', 'right': id;
			case 'pause': 'pause';
			default: 'extra';
		}
	}

	static function clamp01(value:Float):Float
	{
		if (value != value) return 0; // NaN
		if (value < 0) return 0;
		if (value > 1) return 1;
		return value;
	}

	static function clampSize(value:Float):Float
	{
		if (value != value) return 0.1;
		if (value < 0.03) return 0.03;
		if (value > 1) return 1;
		return value;
	}

	static function emptyToNull(value:String):String
	{
		return (value == null || value.length == 0) ? null : value;
	}

	static function readString(source:Dynamic, field:String, def:String):String
	{
		var value:Dynamic = Reflect.field(source, field);
		if (value == null) return def;
		return Std.string(value);
	}

	static function readFloat(source:Dynamic, field:String, def:Float):Float
	{
		var value:Dynamic = Reflect.field(source, field);
		if (value == null) return def;
		var parsed:Float = Std.parseFloat(Std.string(value));
		if (parsed != parsed) return def; // NaN
		return parsed;
	}

	static function readBool(source:Dynamic, field:String, def:Bool):Bool
	{
		var value:Dynamic = Reflect.field(source, field);
		if (value == null) return def;
		if (Std.isOfType(value, Bool)) return value;
		var text:String = Std.string(value).toLowerCase();
		if (text == 'true' || text == '1') return true;
		if (text == 'false' || text == '0') return false;
		return def;
	}
}
