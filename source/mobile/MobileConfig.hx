package mobile;

import backend.ClientPrefs;
import flixel.input.keyboard.FlxKey;

/**
 * Every touch control needs.
 *
 * The values themselves live in `ClientPrefs.data` (so they are saved together
 * with the rest of the options, without any extra save file) and this class is
 * just the typed, null-safe front door used by the controls and the options menu.
 */
enum abstract MobileControlMode(String) from String to String
{
	var HITBOX = 'HITBOX';
	var HITBOX_EXTRA_SINGLE = 'HITBOX_EXTRA_SINGLE';
	var HITBOX_EXTRA_TWO = 'HITBOX_EXTRA_TWO';
	var CUSTOM_PAD = 'CUSTOM_PAD';
}

class MobileConfig
{
	public static var MODES:Array<MobileControlMode> = [
		MobileControlMode.HITBOX,
		MobileControlMode.HITBOX_EXTRA_SINGLE,
		MobileControlMode.HITBOX_EXTRA_TWO,
		MobileControlMode.CUSTOM_PAD
	];

	/** Keys the extra buttons can be mapped to. Keep this list short and useful. */
	public static var EXTRA_KEY_CHOICES:Array<String> = [
		'SPACE',
		'CONTROL',
		'SHIFT',
		'ALT',
		'Z',
		'X',
		'C',
		'V',
		'B',
		'TAB',
		'ENTER',
		'ONE',
		'TWO'
	];

	public static inline var DEFAULT_BUTTON_ALPHA:Float = 0.5;

	public static function getMode():MobileControlMode
	{
		var value:String = ClientPrefs.data.mobileControlMode;
		if (value == null) return MobileControlMode.HITBOX;
		return switch (value)
		{
			case 'HITBOX_EXTRA_SINGLE': MobileControlMode.HITBOX_EXTRA_SINGLE;
			case 'HITBOX_EXTRA_TWO': MobileControlMode.HITBOX_EXTRA_TWO;
			case 'CUSTOM_PAD': MobileControlMode.CUSTOM_PAD;
			default: MobileControlMode.HITBOX;
		}
	}

	public static function setMode(mode:MobileControlMode):Void
	{
		ClientPrefs.data.mobileControlMode = mode;
	}

	public static function modeLabel(mode:MobileControlMode):String
	{
		return switch (mode)
		{
			case MobileControlMode.HITBOX_EXTRA_SINGLE: 'Hitbox Extra Single';
			case MobileControlMode.HITBOX_EXTRA_TWO: 'Hitbox Extra Two';
			case MobileControlMode.CUSTOM_PAD: 'Custom Pad';
			default: 'Hitbox';
		}
	}

	public static function nextMode(change:Int = 1):MobileControlMode
	{
		var current:Int = MODES.indexOf(getMode());
		if (current < 0) current = 0;
		var next:Int = current + change;
		while (next < 0) next += MODES.length;
		while (next >= MODES.length) next -= MODES.length;
		return MODES[next];
	}

	// ------------------------------------------------------------------
	// Buttons
	// ------------------------------------------------------------------

	public static function getButtonAlpha():Float
	{
		var alpha:Float = ClientPrefs.data.mobileButtonAlpha;
		return clampAlpha(alpha);
	}

	public static function setButtonAlpha(value:Float):Void
	{
		ClientPrefs.data.mobileButtonAlpha = clampAlpha(value);
	}

	public static function clampAlpha(value:Float):Float
	{
		if (value != value) return DEFAULT_BUTTON_ALPHA; // NaN
		if (value < 0.15) return 0.15;
		if (value > 1) return 1;
		return value;
	}

	public static function showPauseButton():Bool
	{
		return ClientPrefs.data.mobilePauseButton != false;
	}

	public static function showMenuButtons():Bool
	{
		return ClientPrefs.data.mobileMenuButtons != false;
	}

	public static function useCustomTextures():Bool
	{
		return ClientPrefs.data.mobileCustomTextures != false;
	}

	// ------------------------------------------------------------------
	// Extra buttons (EXTRA_1 / EXTRA_2)
	// ------------------------------------------------------------------

	public static function getExtraKeyName(index:Int):String
	{
		var name:String = index == 1 ? ClientPrefs.data.mobileExtra1Key : ClientPrefs.data.mobileExtra2Key;
		if (name == null || name.length == 0) return 'SPACE';
		if (FlxKey.fromString(name) == FlxKey.NONE) return 'SPACE';
		return name;
	}

	public static function setExtraKeyName(index:Int, name:String):Void
	{
		if (name == null || name.length == 0) name = 'SPACE';
		if (FlxKey.fromString(name) == FlxKey.NONE) name = 'SPACE';
		if (index == 1) ClientPrefs.data.mobileExtra1Key = name;
		else ClientPrefs.data.mobileExtra2Key = name;
	}

	public static function getExtraKey(index:Int):FlxKey
	{
		return FlxKey.fromString(getExtraKeyName(index));
	}

	/** Cycles the key of an extra button through EXTRA_KEY_CHOICES, used by the options menu. */
	public static function cycleExtraKey(index:Int, change:Int = 1):String
	{
		var current:Int = EXTRA_KEY_CHOICES.indexOf(getExtraKeyName(index));
		if (current < 0) current = 0;
		var next:Int = current + change;
		while (next < 0) next += EXTRA_KEY_CHOICES.length;
		while (next >= EXTRA_KEY_CHOICES.length) next -= EXTRA_KEY_CHOICES.length;
		var name:String = EXTRA_KEY_CHOICES[next];
		setExtraKeyName(index, name);
		return name;
	}

	public static function extraKeyLabel(index:Int):String
	{
		var name:String = keyDisplayName(getExtraKeyName(index));
		if (index == 2 && getExtraKeyName(2) == getExtraKeyName(1)) return name + ' (2)';
		return name;
	}

	/** `CONTROL` reads badly on a button, `CTRL` fits. */
	public static function keyDisplayName(name:String):String
	{
		if (name == null || name.length == 0) return 'SPACE';
		if (name == 'CONTROL') return 'CTRL';
		return name;
	}
}
