package mobile;

import backend.MusicBeatState;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.input.touch.FlxTouch;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import options.OptionsState;

/**
 * Tiny, touch-only editor for the Custom Pad layout.
 *
 * Drag any pad button to move it, use SIZE +/- to resize the selected one, then
 * SAVE. Positions are stored as fractions of the screen inside
 * `<external files>/custompad.json`, so the layout stays correct on every
 * resolution and can also be edited by hand.
 */
class CustomPadState extends MusicBeatState
{
	var data:CustomPadData;
	var padSprites:Array<FlxSprite> = [];

	var selectedIndex:Int = -1;
	var dragTouchID:Int = -1;
	var dragOffsetX:Float = 0;
	var dragOffsetY:Float = 0;

	var tapTargets:Array<FlxSprite> = [];
	var tapActions:Array<Void->Void> = [];

	var infoText:FlxText;
	var feedbackText:FlxText;
	var feedbackTimer:Float = 0;

	override function create():Void
	{
		super.create();

		var bg:FlxSprite = new FlxSprite().makeGraphic(1, 1, 0xFF101018);
		bg.scale.set(FlxG.width, FlxG.height);
		bg.updateHitbox();
		bg.scrollFactor.set();
		add(bg);

		var title:FlxText = new FlxText(0, 10, FlxG.width, 'CUSTOM PAD EDITOR', 26);
		title.setFormat(Paths.font('vcr.ttf'), 26, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		title.scrollFactor.set();
		add(title);

		infoText = new FlxText(0, 44, FlxG.width, '', 18);
		infoText.setFormat(Paths.font('vcr.ttf'), 18, FlxColor.YELLOW, CENTER);
		infoText.scrollFactor.set();
		add(infoText);

		feedbackText = new FlxText(0, FlxG.height - 48, FlxG.width, '', 18);
		feedbackText.setFormat(Paths.font('vcr.ttf'), 18, FlxColor.LIME, CENTER);
		feedbackText.scrollFactor.set();
		add(feedbackText);

		var buttonY:Float = 84;
		var buttonW:Float = 150;
		var buttonH:Float = 52;
		var startX:Float = (FlxG.width - (buttonW * 5 + 10 * 4)) * 0.5;

		addTapButton('SAVE', startX, buttonY, buttonW, buttonH, saveLayout);
		addTapButton('RELOAD', startX + (buttonW + 10), buttonY, buttonW, buttonH, reloadLayout);
		addTapButton('RESET', startX + (buttonW + 10) * 2, buttonY, buttonW, buttonH, resetLayout);
		addTapButton('SIZE -', startX + (buttonW + 10) * 3, buttonY, buttonW, buttonH, function() changeSize(-0.02));
		addTapButton('SIZE +', startX + (buttonW + 10) * 4, buttonY, buttonW, buttonH, function() changeSize(0.02));

		addTapButton('BACK', FlxG.width - 150 - 16, FlxG.height - 108, 150, 52, goBack);

		loadLayout();
	}

	// ------------------------------------------------------------------
	// Layout
	// ------------------------------------------------------------------

	function loadLayout():Void
	{
		data = CustomPad.load();
		selectedIndex = -1;
		rebuildSprites();
		updateInfo();
	}

	function reloadLayout():Void
	{
		loadLayout();
		showFeedback('Layout reloaded from disk.');
	}

	function resetLayout():Void
	{
		data = CustomPad.defaultData();
		selectedIndex = -1;
		rebuildSprites();
		updateInfo();
		showFeedback('Default layout applied (not saved yet).');
	}

	function saveLayout():Void
	{
		var ok:Bool = CustomPad.save(data);
		showFeedback(ok ? 'Saved to ${CustomPad.FILE_NAME}' : 'Could not save the layout!');
	}

	function goBack():Void
	{
		CustomPad.save(data);
		MusicBeatState.switchState(new OptionsState());
	}

	function rebuildSprites():Void
	{
		for (sprite in padSprites)
		{
			remove(sprite, true);
		}
		padSprites = [];
		if (data == null) return;

		for (button in data.buttons)
		{
			var width:Int = Std.int(Math.max(24, button.w * FlxG.width));
			var height:Int = Std.int(Math.max(24, button.h * FlxG.height));

			var sprite:FlxSprite = new FlxSprite(button.x * FlxG.width, button.y * FlxG.height);
			sprite.loadGraphic(TouchButton.buildGraphic(width, height, button.shape == null ? 'extra' : button.shape));
			sprite.updateHitbox();
			sprite.alpha = button.visible == false ? 0.2 : 0.75;
			sprite.scrollFactor.set();
			add(sprite);
			padSprites.push(sprite);
		}
		refreshSelection();
	}

	function refreshSelection():Void
	{
		for (i in 0...padSprites.length)
		{
			if (i == selectedIndex) padSprites[i].alpha = 1;
			else padSprites[i].alpha = (data.buttons[i].visible == false) ? 0.2 : 0.55;
		}
	}

	function updateInfo():Void
	{
		if (data == null)
		{
			infoText.text = '';
			return;
		}

		if (selectedIndex >= 0 && selectedIndex < data.buttons.length)
		{
			var button:CustomPadButtonData = data.buttons[selectedIndex];
			infoText.text = 'Selected: ${button.id}  |  size ${Math.round(button.w * 100)}% x ${Math.round(button.h * 100)}%';
		}
		else
		{
			infoText.text = 'Drag a button to move it. Tap to select.';
		}
	}

	function changeSize(amount:Float):Void
	{
		if (selectedIndex < 0 || selectedIndex >= data.buttons.length) return;

		var button:CustomPadButtonData = data.buttons[selectedIndex];
		button.w = Math.max(0.03, Math.min(0.6, button.w + amount));
		button.h = Math.max(0.05, Math.min(0.6, button.h + amount));

		rebuildSprites();
		updateInfo();
	}

	function showFeedback(message:String):Void
	{
		feedbackText.text = message;
		feedbackTimer = 2.5;
	}

	// ------------------------------------------------------------------
	// Touch
	// ------------------------------------------------------------------

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (feedbackTimer > 0)
		{
			feedbackTimer -= elapsed;
			if (feedbackTimer <= 0) feedbackText.text = '';
		}

		var list:Array<FlxTouch> = FlxG.touches.list;
		if (list == null) return;

		for (touch in list)
		{
			if (touch == null || !touch.justPressed) continue;
			if (handleTap(touch)) continue;
		}

		updateDrag();
	}

	function handleTap(touch:FlxTouch):Bool
	{
		for (i in 0...tapTargets.length)
		{
			var target:FlxSprite = tapTargets[i];
			if (target != null && touch.overlaps(target))
			{
				tapActions[i]();
				return true;
			}
		}

		// Topmost pad button under the finger wins.
		var i:Int = padSprites.length - 1;
		while (i >= 0)
		{
			var sprite:FlxSprite = padSprites[i];
			if (sprite != null && touch.overlaps(sprite))
			{
				selectedIndex = i;
				dragTouchID = touch.touchPointID;
				dragOffsetX = touch.screenX - sprite.x;
				dragOffsetY = touch.screenY - sprite.y;
				refreshSelection();
				updateInfo();
				return true;
			}
			i--;
		}
		return false;
	}

	function updateDrag():Void
	{
		if (dragTouchID < 0 || selectedIndex < 0 || selectedIndex >= padSprites.length) return;

		var touch:FlxTouch = FlxG.touches.getByID(dragTouchID);
		if (touch == null || !touch.pressed)
		{
			dragTouchID = -1;
			return;
		}

		var sprite:FlxSprite = padSprites[selectedIndex];
		var button:CustomPadButtonData = data.buttons[selectedIndex];

		var newX:Float = touch.screenX - dragOffsetX;
		var newY:Float = touch.screenY - dragOffsetY;

		// Keep the whole button on screen.
		newX = Math.max(0, Math.min(FlxG.width - sprite.width, newX));
		newY = Math.max(0, Math.min(FlxG.height - sprite.height, newY));

		sprite.x = newX;
		sprite.y = newY;

		button.x = newX / FlxG.width;
		button.y = newY / FlxG.height;
	}

	// ------------------------------------------------------------------
	// Helpers
	// ------------------------------------------------------------------

	function addTapButton(label:String, x:Float, y:Float, width:Float, height:Float, action:Void->Void):Void
	{
		var bg:FlxSprite = new FlxSprite(x, y).makeGraphic(Std.int(width), Std.int(height), 0xFF2B2B3A);
		bg.scrollFactor.set();
		add(bg);

		var text:FlxText = new FlxText(x, y + height * 0.5 - 11, width, label, 20);
		text.setFormat(Paths.font('vcr.ttf'), 20, FlxColor.WHITE, CENTER);
		text.scrollFactor.set();
		add(text);

		tapTargets.push(bg);
		tapActions.push(action);
	}
}
