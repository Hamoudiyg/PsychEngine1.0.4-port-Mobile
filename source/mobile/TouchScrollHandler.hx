package mobile;

import flixel.FlxG;
import backend.ClientPrefs;

/** أداة مساعدة للتمرير باللمس (Swipe) والنقر في القوائم */
class TouchScrollHandler
{
	public static inline var NO_TARGET:Int = -1;

	var startY:Float = 0;
	var startTarget:Int = NO_TARGET;
	var moved:Bool = false;
	var swipeDistance:Float;

	public function new(swipeDistance:Float = 40)
	{
		this.swipeDistance = swipeDistance;
	}

	public function update(enabled:Bool, allowScroll:Bool, targetAt:Float->Float->Int, onTap:Int->Float->Float->Void,
			onScroll:Int->Void):Bool
	{
		if (!enabled) return false;

		for (touch in FlxG.touches.list)
		{
			if (touch.justPressed)
			{
				startY = touch.y;
				if (isMobileButtonPoint(touch.x, touch.y))
				{
					startTarget = NO_TARGET;
					moved = true;
				}
				else
				{
					startTarget = targetAt(touch.x, touch.y);
					moved = false;
				}
			}

			if (allowScroll && startTarget != NO_TARGET && touch.pressed)
			{
				var deltaY:Float = touch.y - startY;
				// حساسية التمرير - يمكنك ربطها بـ ClientPrefs لاحقاً
				var sensitivity:Float = 1.0; 
				if (Math.abs(deltaY) >= swipeDistance / sensitivity)
				{
					onScroll(deltaY < 0 ? 1 : -1);
					startY = touch.y;
					moved = true;
					return true;
				}
			}

			if (touch.justReleased)
			{
				if (!moved && startTarget != NO_TARGET)
				{
					onTap(startTarget, touch.x, touch.y);
					startTarget = NO_TARGET;
					return true;
				}
				startTarget = NO_TARGET;
			}
		}
		return false;
	}

	/** التأكد من أن النقرة ليست على أحد أزرار اللعب حتى لا تتداخل */
	static function isMobileButtonPoint(x:Float, y:Float):Bool
	{
		if (MobileControls.instance == null) return false;
		for (button in MobileControls.instance.buttons) {
			if (button.overlapsPoint(x, y)) return true;
		}
		return false;
	}
}