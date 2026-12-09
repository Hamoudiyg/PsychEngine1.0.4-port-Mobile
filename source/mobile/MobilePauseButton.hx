package mobile;

import flixel.FlxCamera;

/**
 * The little PAUSE button in the top corner of the gameplay screen.
 *
 * It does not dispatch a keyboard key on purpose: pressing it calls the game's
 * own `openPauseMenu()` callback, so it behaves exactly like the real pause key
 * (including Lua `onPause` callbacks) without also triggering ACCEPT/BACK.
 */
class MobilePauseButton extends TouchButton
{
	public function new(x:Float, y:Float, size:Float, camera:FlxCamera, onPause:Void->Void)
	{
		super('pause', x, y, size, size, camera, null, null, null, 'pause');
		onDown = onPause;
	}
}
