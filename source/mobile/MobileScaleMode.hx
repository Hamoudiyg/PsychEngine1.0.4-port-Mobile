package mobile;

import flixel.system.scaleModes.BaseScaleMode;
import flixel.util.FlxSignal.FlxSignal;

/**
 * مُعدل من Karim Akra ليتناسب مع نظامنا.
 * يحل مشكلة الشاشة السوداء عند تصغير اللعبة (Backgrounding) على أندرويد.
 */
class MobileScaleMode extends BaseScaleMode
{
	public static var allowInfinityDisplay:Bool = true;
	public static var onGameSizeChanged(default, null):FlxSignal = new FlxSignal();

	override function updateGameSize(Width:Int, Height:Int):Void
	{
		// أندرويد قد يُرجع أبعاد 0 للحظة عند العودة من الخلفية، مما يسبب انهيار الشاشة
		if (Width <= 0 || Height <= 0)
			return;

		if (allowInfinityDisplay) {
			super.updateGameSize(Width, Height);
		} else {
			var ratio:Float = FlxG.width / FlxG.height;
			var realRatio:Float = Width / Height;

			var scaleY:Bool = realRatio < ratio;
			if (scaleY) {
				gameSize.x = Width;
				gameSize.y = Math.floor(gameSize.x / ratio);
			} else {
				gameSize.y = Height;
				gameSize.x = Math.floor(gameSize.y * ratio);
			}
		}

		onGameSizeChanged.dispatch();
	}

	override function updateGamePosition():Void
	{
		if (allowInfinityDisplay)
			FlxG.game.x = FlxG.game.y = 0;
		else
			super.updateGamePosition();
	}

	public static function refreshAfterFocus():Void
	{
		if (FlxG.scaleMode is MobileScaleMode && FlxG.width > 0 && FlxG.height > 0)
			FlxG.scaleMode = new MobileScaleMode();
	}
}