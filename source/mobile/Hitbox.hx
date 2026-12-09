package mobile;

import flixel.FlxG;
import flixel.input.keyboard.FlxKey;

/**
 * The default gameplay layouts.
 *
 * All three hitbox modes are the same four directional zones, the only thing
 * that changes is how many extra buttons are added on the right side:
 *
 *  - `HITBOX`                : LEFT / DOWN / UP / RIGHT
 *  - `HITBOX_EXTRA_SINGLE`   : + 1 button (SPACE by default)
 *  - `HITBOX_EXTRA_TWO`      : + 2 buttons (both SPACE by default, configurable)
 *
 * The directional buttons dispatch the keys currently bound to `note_left`,
 * `note_down`, `note_up` and `note_right`, so remapping controls keeps working
 * and every note/mechanic reacts exactly like a physical key press.
 */
class Hitbox
{
	public static function build(controls:MobileControls, mode:MobileControlMode):Void
	{
		var screenW:Float = FlxG.width;
		var screenH:Float = FlxG.height;

		var size:Float = Math.round(screenH * 0.205);
		if (size < 96) size = 96;
		if (size > 170) size = 170;

		var gap:Float = Math.round(size * 0.09);
		var margin:Float = Math.round(screenH * 0.03);
		var bottomY:Float = screenH - margin - size;

		// Left thumb: LEFT + DOWN
		controls.addButton('left', 'note_left', null, margin, bottomY, size, size, null, 'left');
		controls.addButton('down', 'note_down', null, margin + size + gap, bottomY, size, size, null, 'down');

		// Right thumb: UP + RIGHT
		var rightGroupWidth:Float = size * 2 + gap;
		var rightX:Float = screenW - margin - rightGroupWidth;
		controls.addButton('up', 'note_up', null, rightX, bottomY, size, size, null, 'up');
		controls.addButton('right', 'note_right', null, rightX + size + gap, bottomY, size, size, null, 'right');

		switch (mode)
		{
			case MobileControlMode.HITBOX_EXTRA_SINGLE:
				var single:Float = extraSize(size);
				addExtra(controls, 1, screenW - margin - single, bottomY - gap - single, single);

			case MobileControlMode.HITBOX_EXTRA_TWO:
				var two:Float = extraSize(size);
				var extraY:Float = bottomY - gap - two;
				var rightmostX:Float = screenW - margin - two;
				addExtra(controls, 2, rightmostX, extraY, two);
				addExtra(controls, 1, rightmostX - gap - two, extraY, two);

			default:
		}
	}

	static inline function extraSize(directionSize:Float):Float
	{
		return Math.round(directionSize * 0.82);
	}

	static function addExtra(controls:MobileControls, index:Int, x:Float, y:Float, size:Float):Void
	{
		var key:FlxKey = MobileConfig.getExtraKey(index);
		controls.addButton('extra$index', null, key, x, y, size, size, MobileConfig.extraKeyLabel(index), 'extra');
	}
}
