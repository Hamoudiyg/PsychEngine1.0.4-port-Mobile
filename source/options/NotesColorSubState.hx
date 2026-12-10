package options;

import flixel.addons.display.FlxBackdrop;
import flixel.addons.display.FlxGridOverlay;
import flixel.addons.display.shapes.FlxShapeCircle;
import flixel.input.keyboard.FlxKey;
import flixel.input.gamepad.FlxGamepadInputID;
import lime.system.Clipboard;
import flixel.util.FlxGradient;
import objects.StrumNote;
import objects.Note;

import shaders.RGBPalette;
import shaders.RGBPalette.RGBShaderReference;

// تم إضافة استيراد BitmapData هنا
import openfl.display.BitmapData;

class NotesColorSubState extends MusicBeatSubstate
{
	var onModeColumn:Bool = true;
	var curSelectedMode:Int = 0;
	var curSelectedNote:Int = 0;
	var onPixel:Bool = false;
	var dataArray:Array<Array<FlxColor>>;

	var hexTypeLine:FlxSprite;
	var hexTypeNum:Int = -1;
	var hexTypeVisibleTimer:Float = 0;

	var copyButton:FlxSprite;
	var pasteButton:FlxSprite;

	var colorGradient:FlxSprite;
	var colorGradientSelector:FlxSprite;
	var colorPalette:FlxSprite;
	var colorWheel:FlxSprite;
	var colorWheelSelector:FlxSprite;

	var alphabetR:Alphabet;
	var alphabetG:Alphabet;
	var alphabetB:Alphabet;
	var alphabetHex:Alphabet;

	var modeBG:FlxSprite;
	var notesBG:FlxSprite;

	var controllerPointer:FlxSprite;
	var _lastControllerMode:Bool = false;
	var tipTxt:FlxText;

	var modeNotes:FlxTypedGroup<FlxSprite>;
	var myNotes:FlxTypedGroup<StrumNote>;

	public function new() {
		super();
		
		#if DISCORD_ALLOWED
		DiscordClient.changePresence("Note Colors Menu", null);
		#end
		
		onPixel = PlayState.isPixelStage;
		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.color = 0xFFEA71FD;
		bg.screenCenter();
		bg.antialiasing = ClientPrefs.data.antialiasing;
		add(bg);

		var grid:FlxBackdrop = new FlxBackdrop(FlxGridOverlay.createGrid(80, 80, 160, 160, true, 0x33FFFFFF, 0x0));
		grid.velocity.set(40, 40);
		grid.alpha = 0;
		FlxTween.tween(grid, {alpha: 1}, 0.5, {ease: FlxEase.quadOut});
		add(grid);

		modeBG = new FlxSprite(215, 85).makeGraphic(315, 115, FlxColor.BLACK);
		modeBG.visible = false;
		modeBG.alpha = 0.4;
		add(modeBG);

		notesBG = new FlxSprite(140, 190).makeGraphic(480, 125, FlxColor.BLACK);
		notesBG.visible = false;
		notesBG.alpha = 0.4;
		add(notesBG);

		modeNotes = new FlxTypedGroup<FlxSprite>();
		add(modeNotes);

		myNotes = new FlxTypedGroup<StrumNote>();
		add(myNotes);

		var bg:FlxSprite = new FlxSprite(720).makeGraphic(FlxG.width - 720, FlxG.height, FlxColor.BLACK);
		bg.alpha = 0.25;
		add(bg);
		var bg:FlxSprite = new FlxSprite(750, 160).makeGraphic(FlxG.width - 780, 540, FlxColor.BLACK);
		bg.alpha = 0.25;
		add(bg);
		
		var text:Alphabet = new Alphabet(50, 86, 'CTRL', false);
		text.alignment = CENTERED;
		text.setScale(0.4);
		add(text);

		copyButton = new FlxSprite(760, 50).loadGraphic(Paths.image('noteColorMenu/copy'));
		copyButton.alpha = 0.6;
		add(copyButton);

		pasteButton = new FlxSprite(1180, 50).loadGraphic(Paths.image('noteColorMenu/paste'));
		pasteButton.alpha = 0.6;
		add(pasteButton);

		colorGradient = FlxGradient.createGradientFlxSprite(60, 360, [FlxColor.WHITE, FlxColor.BLACK]);
		colorGradient.setPosition(780, 200);
		add(colorGradient);

		colorGradientSelector = new FlxSprite(770, 200).makeGraphic(80, 10, FlxColor.WHITE);
		colorGradientSelector.offset.y = 5;
		add(colorGradientSelector);

		colorPalette = new FlxSprite(820, 580).loadGraphic(Paths.image('noteColorMenu/palette', false));
		colorPalette.scale.set(20, 20);
		colorPalette.updateHitbox();
		colorPalette.antialiasing = false;
		add(colorPalette);
		
		colorWheel = new FlxSprite(860, 200).loadGraphic(Paths.image('noteColorMenu/colorWheel'));
		colorWheel.setGraphicSize(360, 360);
		colorWheel.updateHitbox();
		add(colorWheel);

		colorWheelSelector = new FlxShapeCircle(0, 0, 8, {thickness: 0}, FlxColor.WHITE);
		colorWheelSelector.offset.set(8, 8);
		colorWheelSelector.alpha = 0.6;
		add(colorWheelSelector);

		var txtX = 980;
		var txtY = 90;
		alphabetR = makeColorAlphabet(txtX - 100, txtY);
		add(alphabetR);
		alphabetG = makeColorAlphabet(txtX, txtY);
		add(alphabetG);
		alphabetB = makeColorAlphabet(txtX + 100, txtY);
		add(alphabetB);
		alphabetHex = makeColorAlphabet(txtX, txtY - 55);
		add(alphabetHex);
		hexTypeLine = new FlxSprite(0, 20).makeGraphic(5, 62, FlxColor.WHITE);
		hexTypeLine.visible = false;
		add(hexTypeLine);

		spawnNotes();
		updateNotes(true);
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);

		var tipX = 20;
		var tipY = 660;
		var tip:FlxText = new FlxText(tipX, tipY, 0, Language.getPhrase('note_colors_tip', 'Press RESET to Reset the selected Note Part.'), 16);
		tip.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		tip.borderSize = 2;
		add(tip);

		tipTxt = new FlxText(tipX, tipY + 24, 0, '', 16);
		tipTxt.setFormat(Paths.font("vcr.ttf"), 16, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		tipTxt.borderSize = 2;
		add(tipTxt);
		updateTip();

		controllerPointer = new FlxShapeCircle(0, 0, 20, {thickness: 0}, FlxColor.WHITE);
		controllerPointer.offset.set(20, 20);
		controllerPointer.screenCenter();
		controllerPointer.alpha = 0.6;
		add(controllerPointer);
		
		FlxG.mouse.visible = !controls.controllerMode;
		controllerPointer.visible = controls.controllerMode;
		_lastControllerMode = controls.controllerMode;
	}

	function updateTip()
	{
		var key:String = !controls.controllerMode ? Language.getPhrase('note_colors_shift', 'Shift') : Language.getPhrase('note_colors_lb', 'Left Shoulder Button');
		tipTxt.text = Language.getPhrase('note_colors_hold_tip', 'Hold {1} + Press RESET key to fully reset the selected Note.', [key]);
	}

	var _storedColor:FlxColor;
	var changingNote:Bool = false;
	var holdingOnObj:FlxSprite;
	var allowedTypeKeys:Map<FlxKey, String> = [
		ZERO => '0', ONE => '1', TWO => '2', THREE => '3', FOUR => '4', FIVE => '5', SIX => '6', SEVEN => '7', EIGHT => '8', NINE => '9',
		NUMPADZERO => '0', NUMPADONE => '1', NUMPADTWO => '2', NUMPADTHREE => '3', NUMPADFOUR => '4', NUMPADFIVE => '5', NUMPADSIX => '6',
		NUMPADSEVEN => '7', NUMPADEIGHT => '8', NUMPADNINE => '9', A => 'A', B => 'B', C => 'C', D => 'D', E => 'E', F => 'F'];

	override function update(elapsed:Float) {
		if (controls.BACK) {
			FlxG.mouse.visible = false;
			FlxG.sound.play(Paths.sound('cancelMenu'));
			close();
			return;
		}

		super.update(elapsed);

		if(FlxG.gamepads.anyJustPressed(ANY)) controls.controllerMode = true;
		else if(FlxG.mouse.justPressed || FlxG.mouse.deltaScreenX != 0 || FlxG.mouse.deltaScreenY != 0) controls.controllerMode = false;
		
		var changedToController:Bool = false;
		if(controls.controllerMode != _lastControllerMode)
		{
			FlxG.mouse.visible = !controls.controllerMode;
			controllerPointer.visible = controls.controllerMode;

			if(controls.controllerMode)
			{
				controllerPointer.x = FlxG.mouse.x;
				controllerPointer.y = FlxG.mouse.y;
				changedToController = true;
			}
			_lastControllerMode = controls.controllerMode;
			updateTip();
		}

		var analogX:Float = 0;
		var analogY:Float = 0;
		var analogMoved:Bool = false;
		if(controls.controllerMode && (changedToController || FlxG.gamepads.anyInput()))
		{
			for (gamepad in FlxG.gamepads.getActiveGamepads())
			{
				analogX = gamepad.getXAxis(LEFT_ANALOG_STICK);
				analogY = gamepad.getYAxis(LEFT_ANALOG_STICK);
				analogMoved = (analogX != 0 || analogY != 0);
				if(analogMoved) break;
			}
			controllerPointer.x = Math.max(0, Math.min(FlxG.width, controllerPointer.x + analogX * 1000 * elapsed));
			controllerPointer.y = Math.max(0, Math.min(FlxG.height, controllerPointer.y + analogY * 1000 * elapsed));
		}
		var controllerPressed:Bool = (controls.controllerMode && controls.ACCEPT);

		if(FlxG.keys.justPressed.CONTROL)
		{
			onPixel = !onPixel;
			spawnNotes();
			updateNotes(true);
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
		}

		if(hexTypeNum > -1)
		{
			var keyPressed:FlxKey = cast (FlxG.keys.firstJustPressed(), FlxKey);
			hexTypeVisibleTimer += elapsed;
			var changed:Bool = false;
			if(changed = FlxG.keys.justPressed.LEFT)
				hexTypeNum--;
			else if(changed = FlxG.keys.justPressed.RIGHT)
				hexTypeNum++;
			else if(allowedTypeKeys.exists(keyPressed))
			{
				var curColor:String = alphabetHex.text;
				var newColor:String = curColor.substring(0, hexTypeNum) + allowedTypeKeys.get(keyPressed) + curColor.substring(hexTypeNum + 1);

				var colorHex:FlxColor = FlxColor.fromString('#' + newColor);
				setShaderColor(colorHex);
				_storedColor = getShaderColor();
				updateColors();
				
				hexTypeNum++;
				changed = true;
			}
			else if(FlxG.keys.justPressed.ENTER)
				hexTypeNum = -1;
			
			var end:Bool = false;
			if(changed)
			{
				if (hexTypeNum > 5)
				{
					hexTypeNum = -1;
					end = true;
					hexTypeLine.visible = false;
				}
				else
				{
					if(hexTypeNum < 0) hexTypeNum = 0;
					else if(hexTypeNum > 5) hexTypeNum = 5;
					centerHexTypeLine();
					hexTypeLine.visible = true;
				}
				FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
			}
			if(!end) hexTypeLine.visible = Math.floor(hexTypeVisibleTimer * 2) % 2 == 0;
		}
		else
		{
			var add:Int = 0;
			if(analogX == 0 && !changedToController)
			{
				if(controls.UI_LEFT_P) add = -1;
				else if(controls.UI_RIGHT_P) add = 1;
			}

			if(analogY == 0 && !changedToController)
			{
				if(controls.UI_UP_P) add = -1;
				else if(controls.UI_DOWN_P) add = 1;
			}

			if(add != 0)
			{
				if(onModeColumn)
				{
					curSelectedMode += add;
					if(curSelectedMode < 0) curSelectedMode = 3;
					if(curSelectedMode > 3) curSelectedMode = 0;
					FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
					updateNotes(true);
				}
				else
				{
					curSelectedNote += add;
					if(curSelectedNote < 0) curSelectedNote = 3;
					if(curSelectedNote > 3) curSelectedNote = 0;
					FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
					updateNotes(true);
				}
			}

			// Touch/Mouse clicking and dragging
			var canClick:Bool = (!controls.controllerMode && FlxG.mouse.justPressed) || controllerPressed;
			if(canClick)
			{
				if(colorWheel.overlapsPoint(getMousePos()))
				{
					changingNote = true;
					holdingOnObj = colorWheel;
					updateColorWheel();
					FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
				}
				else if(colorGradient.overlapsPoint(getMousePos()))
				{
					changingNote = true;
					holdingOnObj = colorGradient;
					updateColorGradient();
					FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
				}
				else if(colorPalette.overlapsPoint(getMousePos()))
				{
					updateColorPalette();
					FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
				}
				else if(copyButton.overlapsPoint(getMousePos()))
				{
					Clipboard.text = alphabetHex.text;
					FlxG.sound.play(Paths.sound('confirmMenu'), 0.6);
				}
				else if(pasteButton.overlapsPoint(getMousePos()))
				{
					var clipText:String = Clipboard.text.trim();
					if(clipText.startsWith('#')) clipText = clipText.substr(1);
					if(clipText.length == 6)
					{
						try {
							var col:FlxColor = FlxColor.fromString('#' + clipText);
							setShaderColor(col);
							_storedColor = getShaderColor();
							updateColors();
							FlxG.sound.play(Paths.sound('confirmMenu'), 0.6);
						} catch(e:Dynamic) { trace('Invalid color'); }
					}
				}
			}

			if((FlxG.mouse.justReleased || (controls.controllerMode && controls.justReleased('accept'))) && changingNote)
			{
				changingNote = false;
				holdingOnObj = null;
			}

			if(changingNote && (FlxG.mouse.pressed || controls.controllerMode))
			{
				if(holdingOnObj == colorWheel) updateColorWheel();
				else if(holdingOnObj == colorGradient) updateColorGradient();
			}
		}

		if(controls.RESET)
		{
			if(!FlxG.keys.pressed.SHIFT && !FlxG.gamepads.anyPressed(LEFT_SHOULDER))
			{
				if(onModeColumn)
				{
					ClientPrefs.data.arrowRGB[curSelectedNote] = [FlxColor.fromRGB(148,0,132), FlxColor.fromRGB(0,255,255), FlxColor.fromRGB(18,250,5), FlxColor.fromRGB(249,57,63)];
					if(onPixel)
					{
						ClientPrefs.data.arrowRGBPixel[curSelectedNote] = [FlxColor.fromRGB(148,0,132), FlxColor.fromRGB(0,255,255), FlxColor.fromRGB(18,250,5), FlxColor.fromRGB(249,57,63)];
						ClientPrefs.data.arrowRGBPixel[curSelectedNote] = ClientPrefs.data.arrowRGBPixel[curSelectedNote].map(function(c) {
							return FlxColor.fromRGB(c.red, c.green, c.blue);
						});
					}
				}
				else
				{
					if(onPixel)
						ClientPrefs.data.arrowRGBPixel[curSelectedNote][curSelectedMode] = FlxColor.fromRGB(148,0,132);
					else
						ClientPrefs.data.arrowRGB[curSelectedNote][curSelectedMode] = FlxColor.fromRGB(148,0,132);
				}
			}
			else
			{
				ClientPrefs.data.arrowRGB = [[FlxColor.fromRGB(148,0,132), FlxColor.fromRGB(0,255,255), FlxColor.fromRGB(18,250,5), FlxColor.fromRGB(249,57,63)], [FlxColor.fromRGB(148,0,132), FlxColor.fromRGB(0,255,255), FlxColor.fromRGB(18,250,5), FlxColor.fromRGB(249,57,63)], [FlxColor.fromRGB(148,0,132), FlxColor.fromRGB(0,255,255), FlxColor.fromRGB(18,250,5), FlxColor.fromRGB(249,57,63)], [FlxColor.fromRGB(148,0,132), FlxColor.fromRGB(0,255,255), FlxColor.fromRGB(18,250,5), FlxColor.fromRGB(249,57,63)]];
				ClientPrefs.data.arrowRGBPixel = [[FlxColor.fromRGB(148,0,132), FlxColor.fromRGB(0,255,255), FlxColor.fromRGB(18,250,5), FlxColor.fromRGB(249,57,63)], [FlxColor.fromRGB(148,0,132), FlxColor.fromRGB(0,255,255), FlxColor.fromRGB(18,250,5), FlxColor.fromRGB(249,57,63)], [FlxColor.fromRGB(148,0,132), FlxColor.fromRGB(0,255,255), FlxColor.fromRGB(18,250,5), FlxColor.fromRGB(249,57,63)], [FlxColor.fromRGB(148,0,132), FlxColor.fromRGB(0,255,255), FlxColor.fromRGB(18,250,5), FlxColor.fromRGB(249,57,63)]];
			}
			_storedColor = getShaderColor();
			updateNotes(true);
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.6);
		}

		if(controls.ACCEPT)
		{
			if(onModeColumn)
			{
				onModeColumn = false;
				FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
			}
			else
			{
				onModeColumn = true;
				FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
			}
			updateNotes(true);
		}
	}

	function getMousePos():FlxPoint
	{
		if(controls.controllerMode) return controllerPointer.getScreenPosition();
		else return FlxG.mouse.getScreenPosition();
	}

	function updateColorWheel()
	{
		var pos:FlxPoint = getMousePos();
		var dx:Float = pos.x - (colorWheel.x + colorWheel.width/2);
		var dy:Float = pos.y - (colorWheel.y + colorWheel.height/2);
		var dist:Float = Math.sqrt(dx*dx + dy*dy);
		
		colorWheelSelector.x = pos.x;
		colorWheelSelector.y = pos.y;
		
		var angle:Float = Math.atan2(dy, dx);
		var hue:Float = (angle / Math.PI) * 180;
		if(hue < 0) hue += 360;
		
		var sat:Float = Math.min(1, dist / (colorWheel.width/2));
		var val:Float = 1 - ((colorGradientSelector.y - 200) / 360);
		if(val < 0) val = 0;
		if(val > 1) val = 1;

		var col:FlxColor = FlxColor.fromHSB(hue, sat, val);
		setShaderColor(col);
		_storedColor = getShaderColor();
		updateColors();
	}

	function updateColorGradient()
	{
		var pos:FlxPoint = getMousePos();
		colorGradientSelector.y = Math.max(200, Math.min(560, pos.y));
		
		var val:Float = 1 - ((colorGradientSelector.y - 200) / 360);
		var hue:Float = FlxColor.fromInt(getShaderColor()).hue;
		var sat:Float = FlxColor.fromInt(getShaderColor()).saturation;
		var col:FlxColor = FlxColor.fromHSB(hue, sat, val);
		
		setShaderColor(col);
		_storedColor = getShaderColor();
		updateColors();
	}

	function updateColorPalette()
	{
		var pos:FlxPoint = getMousePos();
		var bmpData:BitmapData = colorPalette.pixels;
		var x:Int = Std.int(((pos.x - colorPalette.x) / colorPalette.width) * bmpData.width);
		var y:Int = Std.int(((pos.y - colorPalette.y) / colorPalette.height) * bmpData.height);
		if(x >= 0 && x < bmpData.width && y >= 0 && y < bmpData.height)
		{
			var col:FlxColor = bmpData.getPixel32(x, y);
			setShaderColor(col);
			_storedColor = getShaderColor();
			updateColors();
		}
	}
	
	function makeColorAlphabet(x:Float, y:Float):Alphabet
	{
		var alpha:Alphabet = new Alphabet(x, y, '000', false);
		alpha.alignment = CENTERED;
		return alpha;
	}

	function centerHexTypeLine()
	{
		var letterWidth:Float = alphabetHex.letters[0].width;
		hexTypeLine.x = alphabetHex.x + (letterWidth * hexTypeNum) + (letterWidth / 2) - (hexTypeLine.width / 2) + 10;
		hexTypeLine.y = alphabetHex.y - 5;
	}

	function spawnNotes()
	{
		modeNotes.clear();
		myNotes.clear();

		var colors:Array<FlxColor> = ClientPrefs.data.arrowRGB[0];
		var pixelColors:Array<FlxColor> = ClientPrefs.data.arrowRGBPixel[0];
		
		for (i in 0...4)
		{
			var spr:FlxSprite = new FlxSprite(225 + (i * 75), 110);
			spr.makeGraphic(60, 60, colors[i]);
			modeNotes.add(spr);

			var strum:StrumNote = new StrumNote(150 + (i * 110), 210, i, 0);
			strum.antialiasing = ClientPrefs.data.antialiasing;
			myNotes.add(strum);
		}
	}

	var _lastArrowRGB:Array<Array<FlxColor>>;
	function updateNotes(?resetColor:Bool = false)
	{
		for (i in 0...4)
		{
			var col:FlxColor = onPixel ? ClientPrefs.data.arrowRGBPixel[curSelectedNote][i] : ClientPrefs.data.arrowRGB[curSelectedNote][i];
			myNotes.members[i].color = col;
		}

		if(resetColor)
		{
			_storedColor = getShaderColor();
		}
	}

	function getShaderColor():FlxColor
	{
		return ClientPrefs.data.arrowRGB[curSelectedNote][curSelectedMode];
	}

	function setShaderColor(color:FlxColor)
	{
		if(onPixel)
			ClientPrefs.data.arrowRGBPixel[curSelectedNote][curSelectedMode] = color;
		else
			ClientPrefs.data.arrowRGB[curSelectedNote][curSelectedMode] = color;
	}

	function updateColors()
	{
		if(!onPixel)
		{
			myNotes.members[curSelectedMode].color = getShaderColor();
			modeNotes.members[curSelectedMode].color = getShaderColor();
		}
		var col:FlxColor = getShaderColor();
		alphabetR.text = Std.string(col.red);
		alphabetG.text = Std.string(col.green);
		alphabetB.text = Std.string(col.blue);
		// تم إصلاح استدعاء toHex هنا
		alphabetHex.text = StringTools.hex(col.rgb, 6).toUpperCase();
	}
}