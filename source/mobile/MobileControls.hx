package mobile;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.group.FlxGroup;
import flixel.input.keyboard.FlxKey;
import flixel.input.touch.FlxTouch;

/**
 * Owns every on-screen gameplay button and turns raw touches into presses.
 *
 * Layout is delegated to `Hitbox` / `CustomPad`, this class only deals with the
 * shared lifecycle: multi-touch assignment, key dispatching, pause handling and
 * cleanup. It is a plain `FlxGroup` so children keep absolute coordinates and
 * can be drawn on the HUD camera without any group transform surprises.
 */
class MobileControls extends FlxGroup
{
	public static var instance:MobileControls = null;

	public var camera:FlxCamera;
	public var buttons:Array<TouchButton> = [];
	public var mode:MobileControlMode = MobileControlMode.HITBOX;
	public var onPause:Void->Void = null;

	/** False while a substate (pause menu) is open, so gameplay buttons ignore taps. */
	public var inputActive:Bool = true;

	public function new(camera:FlxCamera, ?onPause:Void->Void)
	{
		super();
		this.camera = camera;
		this.onPause = onPause;
		instance = this;
	}

	// ------------------------------------------------------------------
	// Building
	// ------------------------------------------------------------------

	/** (Re)builds the whole layout for the given mode (or the saved mode). */
	public function build(?newMode:MobileControlMode):Void
	{
		clearButtons();
		VirtualKeyboard.releaseAll();

		mode = newMode != null ? newMode : MobileConfig.getMode();

		try
		{
			switch (mode)
			{
				case MobileControlMode.CUSTOM_PAD:
					CustomPad.build(this, CustomPad.load());
				default:
					Hitbox.build(this, mode);
			}
		}
		catch (e:Dynamic)
		{
			trace('[MobileControls] Could not build "$mode" layout, falling back to Hitbox: $e');
			clearButtons();
			Hitbox.build(this, MobileControlMode.HITBOX);
		}

		if (onPause != null && MobileConfig.showPauseButton())
			createPauseButton();

		applyButtonAlpha();
		setInputActive(true);
	}

	public function addButton(id:String, ?control:String, ?key:FlxKey, x:Float, y:Float, width:Float, height:Float, ?label:String, ?shape:String):TouchButton
	{
		var button:TouchButton = new TouchButton(id, x, y, width, height, camera, control, key, label, shape);
		addButtonObject(button);
		return button;
	}

	public function addButtonObject(button:TouchButton):TouchButton
	{
		if (button == null) return null;
		buttons.push(button);
		if (button.bg != null) add(button.bg);
		if (button.label != null) add(button.label);
		return button;
	}

	function createPauseButton():Void
	{
		var size:Float = Math.round(FlxG.height * 0.105);
		if (size < 48) size = 48;
		if (size > 96) size = 96;
		var margin:Float = Math.round(FlxG.height * 0.022);

		addButtonObject(new MobilePauseButton(FlxG.width - margin - size, margin, size, camera, function()
		{
			if (onPause != null) onPause();
		}));
	}

	public function applyButtonAlpha():Void
	{
		var alpha:Float = MobileConfig.getButtonAlpha();
		for (button in buttons)
			button.setAlpha(alpha);
	}

	public function clearButtons():Void
	{
		for (button in buttons)
			removeButtonArt(button);
		buttons = [];
	}

	function removeButtonArt(button:TouchButton):Void
	{
		if (button == null) return;
		if (button.bg != null) remove(button.bg, true);
		if (button.label != null) remove(button.label, true);
		button.dispose();
	}

	// ------------------------------------------------------------------
	// Runtime
	// ------------------------------------------------------------------

	override public function update(elapsed:Float):Void
	{
		for (button in buttons)
			button.updateFrame();

		handleTouches();

		super.update(elapsed);
	}

	function handleTouches():Void
	{
		if (!inputActive) return;

		// Releases first, so a button can be reused by a new touch in the same frame.
		for (button in buttons)
		{
			if (button.touchID < 0) continue;

			var touch:FlxTouch = FlxG.touches.getByID(button.touchID);
			if (touch == null || !touch.pressed)
				button.release();
		}

		var list:Array<FlxTouch> = FlxG.touches.list;
		if (list == null) return;

		for (touch in list)
		{
			if (touch == null || !touch.justPressed) continue;

			var button:TouchButton = findButtonFor(touch);
			if (button != null)
			{
				button.touchID = touch.touchPointID;
				button.press();
			}
		}
	}

	/** Topmost button under the touch wins, so overlapping pads stay predictable. */
	public function findButtonFor(touch:FlxTouch):TouchButton
	{
		if (touch == null) return null;

		var i:Int = buttons.length - 1;
		while (i >= 0)
		{
			var button:TouchButton = buttons[i];
			if (button.touchID < 0 && button.containsTouch(touch))
				return button;
			i--;
		}
		return null;
	}

	public function setInputActive(value:Bool):Void
	{
		inputActive = value;
		if (!value) releaseAllButtons();
		setSpritesVisible(value);
	}

	function setSpritesVisible(value:Bool):Void
	{
		for (button in buttons)
		{
			if (button.bg != null) button.bg.visible = value;
			if (button.label != null) button.label.visible = value;
		}
	}

	public function releaseAllButtons():Void
	{
		for (button in buttons)
			button.release();
		VirtualKeyboard.releaseAll();
	}

	// ------------------------------------------------------------------
	// Queries (also used by the Lua/HScript hooks)
	// ------------------------------------------------------------------

	public function getButton(id:String):TouchButton
	{
		for (button in buttons)
			if (button.id == id) return button;
		return null;
	}

	public function isButtonDown(id:String):Bool
	{
		var button:TouchButton = getButton(id);
		return button != null && button.isDown;
	}

	public function isExtraDown(index:Int):Bool
	{
		return isButtonDown(index == 1 ? 'extra1' : 'extra2');
	}

	public function anyDirectionDown():Bool
	{
		return isButtonDown('left') || isButtonDown('down') || isButtonDown('up') || isButtonDown('right');
	}

	public static function isActive():Bool
	{
		return instance != null && instance.inputActive;
	}

	public static function isDown(id:String):Bool
	{
		return instance != null && instance.isButtonDown(id);
	}

	public static function extraDown(index:Int):Bool
	{
		return instance != null && instance.isExtraDown(index);
	}

	// ------------------------------------------------------------------
	// Cleanup
	// ------------------------------------------------------------------

	override public function destroy():Void
	{
		clearButtons();
		VirtualKeyboard.releaseAll();
		if (instance == this) instance = null;
		super.destroy();
	}
}
