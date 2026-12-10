package mobile;

import flixel.FlxG;
import flixel.input.keyboard.FlxKey;

class Hitbox
{
	public static function build(controls:MobileControls, mode:MobileControlMode):Void
	{
		var screenW:Float = FlxG.width;
		var screenH:Float = FlxG.height;

		// تقسيم الشاشة إلى 4 مسارات (Lanes)
		var laneWidth:Float = screenW / 4;
		var laneHeight:Float = screenH;
		var startY:Float = 0;

		// إذا كان هناك أزرار إضافية، نقصر المسارات لتترك مساحة في الأعلى أو الأسفل
		var hasExtras = (mode == MobileControlMode.HITBOX_EXTRA_SINGLE || mode == MobileControlMode.HITBOX_EXTRA_TWO);
		var extraSize:Float = 0;
		var bottomY:Float = 0;

		if (hasExtras) {
			extraSize = Math.round(screenH * 0.15); // حجم الأزرار الإضافية
			laneHeight = screenH - extraSize; 
			bottomY = laneHeight; // الأزرار الإضافية ستكون في أسفل الشاشة
		}

		// إنشاء المسارات الأربعة (أزرار شفافة تغطي الشاشة)
		controls.addButton('left', 'note_left', null, 0, startY, laneWidth, laneHeight, null, 'left');
		controls.addButton('down', 'note_down', null, laneWidth, startY, laneWidth, laneHeight, null, 'down');
		controls.addButton('up', 'note_up', null, laneWidth * 2, startY, laneWidth, laneHeight, null, 'up');
		controls.addButton('right', 'note_right', null, laneWidth * 3, startY, laneWidth, laneHeight, null, 'right');

		// إضافة الأزرار الإضافية (Space أو غيره) في الأسفل
		switch (mode)
		{
			case MobileControlMode.HITBOX_EXTRA_SINGLE:
				controls.addButton('extra1', null, MobileConfig.getExtraKey(1), 
					0, bottomY, screenW, extraSize, MobileConfig.extraKeyLabel(1), 'extra');

			case MobileControlMode.HITBOX_EXTRA_TWO:
				controls.addButton('extra1', null, MobileConfig.getExtraKey(1), 
					0, bottomY, screenW / 2, extraSize, MobileConfig.extraKeyLabel(1), 'extra');
				controls.addButton('extra2', null, MobileConfig.getExtraKey(2), 
					screenW / 2, bottomY, screenW / 2, extraSize, MobileConfig.extraKeyLabel(2), 'extra');

			default:
		}
	}
}