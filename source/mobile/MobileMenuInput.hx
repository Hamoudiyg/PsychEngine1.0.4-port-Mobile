package mobile;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxState;
import flixel.group.FlxGroup;
import flixel.input.keyboard.FlxKey;
import flixel.input.touch.FlxTouch;

class MobileMenuInput extends FlxGroup
{
	public static var instance:MobileMenuInput = null;

	public var buttons:Array<TouchButton> = [];
	// حذف camera (موجود في FlxBasic)
	public var parentState:FlxState = null;

	var screenW:Float = 0;
	var screenH:Float = 0;

	public function new(camera:FlxCamera)
	{
		super();
		this.camera = camera;
		screenW = FlxG.width;
		screenH = FlxG.height;
		build();
	}

	public static function attach(state:FlxState, ?camera:FlxCamera):MobileMenuInput
	{
		if (!MobileConfig.showMenuButtons()) return null;
		if (state == null) return null;

		detach();

		var cam:FlxCamera = camera != null ? camera : FlxG.camera;
		var menu:MobileMenuInput = new MobileMenuInput(cam);
		menu.parentState = state;
		instance = menu;

		state.insert(state.members.length, menu);
		return menu;
	}

	public static function detach():Void
	{
		if (instance == null) return;

		var menu:MobileMenuInput = instance;
		instance = null;

		try
		{
			var parent:FlxState = menu.parentState;
			if (parent != null && parent.members != null && parent.members.indexOf(menu) >= 0)
				parent.remove(menu, true);
			else
				menu.destroy();
		}
		catch (e:Dynamic)
		{
			trace('[MobileMenuInput] Could not destroy the menu overlay: $e');
		}
	}

	function build():Void
	{
		var margin:Float = Math.round(screenH * 0.018);
		if (margin < 8) margin = 8;

		var cell:Float = Math.round(screenH * 0.095);
		if (cell < 44) cell = 44;
		if (cell > 88) cell = 88;

		var gap:Float = 4;
		var blockSize:Float = cell * 3 + gap * 2;

		var originX:Float = margin;
		var originY:Float = screenH - margin - blockSize;

		addButton('dpad_up', FlxKey.UP, originX + cell + gap, originY, cell, 'dpad_up');
		addButton('dpad_left', FlxKey.LEFT, originX, originY + cell + gap, cell, 'dpad_left');
		addButton('dpad_right', FlxKey.RIGHT, originX + (cell + gap) * 2, originY + cell + gap, cell, 'dpad_right');
		addButton('dpad_down', FlxKey.DOWN, originX + cell + gap, originY + (cell + gap) * 2, cell, 'dpad_down');

		var action:Float = Math.round(cell * 1.15);
		var actionY:Float = screenH - margin - action;
		addButton('menu_b', FlxKey.ESCAPE, screenW - margin - action * 2 - gap, actionY, action, 'back');
		addButton('menu_a', FlxKey.ENTER, screenW - margin - action, actionY, action, 'ok');

		var alpha:Float = MobileConfig.getButtonAlpha();
		for (button in buttons)
			button.setAlpha(alpha);
	}

	function addButton(id:String, key:FlxKey, x:Float, y:Float, size:Float, shape:String):Void
	{
		var button:TouchButton = new TouchButton(id, x, y, size, size, camera, null, key, null, shape);
		buttons.push(button);
		if (button.bg != null) add(button.bg);
		if (button.label != null) add(button.label);
	}

	// tapIndex now accepts Array<Dynamic> to work with any FlxBasic subclass
	public static function tapIndex(sprites:Array<Dynamic>, ?camera:FlxCamera):Int
	{
		if (sprites == null || sprites.length == 0) return -1;

		var cam:FlxCamera = camera != null ? camera : FlxG.camera;
		var list:Array<FlxTouch> = FlxG.touches.list;
		if (list == null) return -1;

		for (touch in list)
		{
			if (touch == null || !touch.justPressed) continue;
			if (hitsOverlay(touch)) continue;

			for (i in 0...sprites.length)
			{
				var sprite:Dynamic = sprites[i];
				if (sprite == null) continue;
				var basic:FlxBasic = cast sprite;
				if (basic.exists && basic.visible && touch.overlaps(cast sprite, cam))
					return i;
			}
		}
		return -1;
	}

	public static function anyTap():Bool
	{
		var list:Array<FlxTouch> = FlxG.touches.list;
		if (list == null) return false;

		for (touch in list)
		{
			if (touch == null || !touch.justPressed) continue;
			if (!hitsOverlay(touch)) return true;
		}
		return false;
	}

	static function hitsOverlay(touch:FlxTouch):Bool
	{
		return instance != null && instance.hitAnyButton(touch);
	}

	public function hitAnyButton(touch:FlxTouch):Bool
	{
		for (button in buttons)
			if (button.containsTouch(touch)) return true;
		return false;
	}

	override public function update(elapsed:Float):Void
	{
		for (button in buttons)
			button.updateFrame();

		handleTouches();

		super.update(elapsed);
	}

	function handleTouches():Void
	{
		for (button in buttons)
		{
			if (button.touchID < 0) continue;

			var touch:FlxTouch = FlxG.touches.getByID(button.touchID);
			if (touch == null || !touch.pressed) button.release();
		}

		var list:Array<FlxTouch> = FlxG.touches.list;
		if (list == null) return;

		for (touch in list)
		{
			if (touch == null || !touch.justPressed) continue;

			var i:Int = buttons.length - 1;
			while (i >= 0)
			{
				var button:TouchButton = buttons[i];
				if (button.touchID < 0 && button.containsTouch(touch))
				{
					button.touchID = touch.touchPointID;
					button.press();
					break;
				}
				i--;
			}
		}
	}

	override public function destroy():Void
	{
		for (button in buttons)
		{
			if (button.bg != null) remove(button.bg, true);
			if (button.label != null) remove(button.label, true);
			button.dispose();
		}
		buttons = [];

		VirtualKeyboard.releaseAll();
		if (instance == this) instance = null;
		parentState = null;

		super.destroy();
	}
}