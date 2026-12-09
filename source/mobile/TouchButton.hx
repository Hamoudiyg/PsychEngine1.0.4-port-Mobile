package mobile;

import backend.ClientPrefs;
import backend.Paths;
import flixel.FlxCamera;
import flixel.FlxSprite;
import flixel.input.keyboard.FlxKey;
import flixel.input.touch.FlxTouch;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import openfl.display.BitmapData;
import openfl.utils.AssetType;

class TouchButton
{
	public var id:String;
	public var bg:FlxSprite;
	public var label:FlxText;

	public var control:String = null;
	public var key:FlxKey = FlxKey.NONE;

	public var onDown:Void->Void = null;
	public var onUp:Void->Void = null;

	public var touchID:Int = -1;
	public var isDown(default, null):Bool = false;
	public var enabled:Bool = true;

	var _camera:FlxCamera;
	var _heldKey:FlxKey = FlxKey.NONE;
	var _baseAlpha:Float = MobileConfig.DEFAULT_BUTTON_ALPHA;
	var _pressedThisFrame:Bool = false;
	var _pendingRelease:Bool = false;

	public function new(id:String, x:Float, y:Float, width:Float, height:Float, camera:FlxCamera, ?control:String, ?key:FlxKey, ?labelText:String,
			?shape:String)
	{
		this.id = id;
		this.control = control;
		// على الموبايل key لا يمكن أن يكون null، لذا نستخدم FlxKey.NONE كقيمة افتراضية
		this.key = (key == null) ? FlxKey.NONE : key;
		_camera = camera;

		var w:Int = Std.int(Math.max(24, width));
		var h:Int = Std.int(Math.max(24, height));

		bg = new FlxSprite(x, y);
		var custom:Bool = loadCustomTexture(bg, id);
		if (!custom) bg.loadGraphic(buildGraphic(w, h, shape == null ? '' : shape));
		bg.updateHitbox();
		bg.antialiasing = false;
		if (camera != null) bg.cameras = [camera];
		bg.scrollFactor.set(0, 0);

		if (labelText != null && labelText.length > 0)
		{
			label = new FlxText(0, 0, 0, labelText, 22);
			label.setFormat(Paths.font('vcr.ttf'), 22, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
			label.borderSize = 2;
			label.x = x + (bg.width - label.width) * 0.5;
			label.y = y + (bg.height - label.height) * 0.5;
			label.scrollFactor.set(0, 0);
			if (camera != null) label.cameras = [camera];
		}

		setAlpha(_baseAlpha);
	}

	public function updateFrame():Void
	{
		_pressedThisFrame = false;
		if (_pendingRelease)
		{
			_pendingRelease = false;
			releaseKey();
		}

		if (label != null && bg != null)
		{
			label.x = bg.x + (bg.width - label.width) * 0.5;
			label.y = bg.y + (bg.height - label.height) * 0.5;
		}
	}

	public function press():Void
	{
		if (isDown || !enabled) return;

		isDown = true;
		_pressedThisFrame = true;
		_pendingRelease = false;

		var resolved:FlxKey = resolveKey();
		if (resolved != FlxKey.NONE)
		{
			_heldKey = resolved;
			VirtualKeyboard.press(resolved);
		}

		if (onDown != null) onDown();
		refreshVisual();
	}

	public function release():Void
	{
		touchID = -1;
		if (!isDown) return;

		isDown = false;
		if (_pressedThisFrame) _pendingRelease = true;
		else releaseKey();

		if (onUp != null) onUp();
		refreshVisual();
	}

	public function dispose():Void
	{
		releaseKey();
		_pendingRelease = false;
		isDown = false;
		touchID = -1;
		onDown = null;
		onUp = null;
		bg = null;
		label = null;
	}

	public function setPosition(x:Float, y:Float):Void
	{
		if (bg == null) return;
		bg.x = x;
		bg.y = y;
		if (label != null)
		{
			label.x = x + (bg.width - label.width) * 0.5;
			label.y = y + (bg.height - label.height) * 0.5;
		}
	}

	public function setSize(width:Float, height:Float):Void
	{
		if (bg == null) return;
		bg.setGraphicSize(Std.int(width), Std.int(height));
		bg.updateHitbox();
	}

	public function setAlpha(value:Float):Void
	{
		_baseAlpha = MobileConfig.clampAlpha(value);
		refreshVisual();
	}

	public function containsTouch(touch:FlxTouch):Bool
	{
		if (bg == null || !enabled) return false;
		return touch.overlaps(bg, _camera);
	}

	public function overlapsPoint(screenX:Float, screenY:Float):Bool
	{
		if (bg == null) return false;
		var sx:Float = bg.x;
		var sy:Float = bg.y;
		var sw:Float = bg.width * Math.abs(bg.scale.x);
		var sh:Float = bg.height * Math.abs(bg.scale.y);
		return screenX >= sx && screenX <= sx + sw && screenY >= sy && screenY <= sy + sh;
	}

	public function refreshVisual():Void
	{
		if (bg == null) return;

		var alpha:Float = _baseAlpha;
		if (isDown) alpha = Math.min(1, alpha + 0.3);
		else if (_pendingRelease) alpha = Math.min(1, alpha + 0.15);

		bg.alpha = alpha;
		if (label != null) label.alpha = Math.min(1, alpha + 0.25);
	}

	// ------------------------------------------------------------------
	// Internals
	// ------------------------------------------------------------------

	function resolveKey():FlxKey
	{
		if (control != null)
		{
			var binds:Array<FlxKey> = ClientPrefs.keyBinds.get(control);
			if (binds != null && binds.length > 0 && binds[0] != FlxKey.NONE) return binds[0];
		}
		// key is already FlxKey, so just return it (default is FlxKey.NONE)
		return key;
	}

	function releaseKey():Void
	{
		if (_heldKey != FlxKey.NONE)
			VirtualKeyboard.release(_heldKey);
		_heldKey = FlxKey.NONE;
	}

	static function loadCustomTexture(spr:FlxSprite, id:String):Bool
	{
		if (!MobileConfig.useCustomTextures()) return false;

		try
		{
			var key:String = 'images/mobile/$id.png';
			if (!Paths.fileExists(key, AssetType.IMAGE, false)) return false;

			var graphic = Paths.image('mobile/$id');
			if (graphic == null) return false;

			spr.loadGraphic(graphic);
			return true;
		}
		catch (e:Dynamic)
		{
			trace('[TouchButton] Could not load a custom texture for "$id": $e');
		}
		return false;
	}

	public static function buildGraphic(width:Int, height:Int, shape:String):BitmapData
	{
		var bmp:BitmapData = new BitmapData(width, height, true, 0x00000000);

		var bodyColor:Int = 0xE8282733;
		var markColor:Int = 0xFFFFFFFF;

		drawRoundedRect(bmp, 2, 2, width - 4, height - 4, Math.min(width, height) * 0.22, bodyColor);

		var cx:Float = width * 0.5;
		var cy:Float = height * 0.5;
		var size:Float = Math.min(width, height) * 0.30;

		switch (shape)
		{
			case 'left':
				fillTriangle(bmp, cx - size, cy, cx + size * 0.55, cy - size, cx + size * 0.55, cy + size, markColor);
			case 'right':
				fillTriangle(bmp, cx + size, cy, cx - size * 0.55, cy - size, cx - size * 0.55, cy + size, markColor);
			case 'up':
				fillTriangle(bmp, cx, cy - size, cx - size, cy + size * 0.55, cx + size, cy + size * 0.55, markColor);
			case 'down':
				fillTriangle(bmp, cx, cy + size, cx - size, cy - size * 0.55, cx + size, cy - size * 0.55, markColor);
			case 'pause':
				var barW:Float = Math.max(4, size * 0.28);
				var barH:Float = size * 1.15;
				fillRect(bmp, cx - size * 0.55, cy - barH * 0.5, barW, barH, markColor);
				fillRect(bmp, cx + size * 0.55 - barW, cy - barH * 0.5, barW, barH, markColor);
			case 'dpad_up':
				fillTriangle(bmp, cx, cy - size, cx - size * 0.8, cy - size * 0.1, cx + size * 0.8, cy - size * 0.1, markColor);
			case 'dpad_down':
				fillTriangle(bmp, cx, cy + size, cx - size * 0.8, cy + size * 0.1, cx + size * 0.8, cy + size * 0.1, markColor);
			case 'dpad_left':
				fillTriangle(bmp, cx - size, cy, cx - size * 0.1, cy - size * 0.8, cx - size * 0.1, cy + size * 0.8, markColor);
			case 'dpad_right':
				fillTriangle(bmp, cx + size, cy, cx + size * 0.1, cy - size * 0.8, cx + size * 0.1, cy + size * 0.8, markColor);
			case 'extra', 'ok':
				drawRing(bmp, cx, cy, size * 0.95, Math.max(3, size * 0.22), markColor);
			case 'back':
				var thickness:Float = Math.max(3, size * 0.24);
				fillRect(bmp, cx - size * 0.7, cy - size, thickness, size * 2, markColor);
				fillRect(bmp, cx + size * 0.45, cy - size, thickness, size * 2, markColor);
			default:
				fillTriangle(bmp, cx, cy - size, cx - size, cy + size, cx + size, cy + size, markColor);
		}

		return bmp;
	}

	static function fillRect(bmp:BitmapData, x:Float, y:Float, w:Float, h:Float, color:Int):Void
	{
		var x0:Int = Std.int(Math.max(0, x));
		var y0:Int = Std.int(Math.max(0, y));
		var x1:Int = Std.int(Math.min(bmp.width, x + w));
		var y1:Int = Std.int(Math.min(bmp.height, y + h));

		for (px in x0...x1)
			for (py in y0...y1)
				bmp.setPixel32(px, py, color);
	}

	static function fillTriangle(bmp:BitmapData, x1:Float, y1:Float, x2:Float, y2:Float, x3:Float, y3:Float, color:Int):Void
	{
		var minX:Int = Std.int(Math.max(0, Math.min(x1, Math.min(x2, x3))));
		var maxX:Int = Std.int(Math.min(bmp.width - 1, Math.max(x1, Math.max(x2, x3))));
		var minY:Int = Std.int(Math.max(0, Math.min(y1, Math.min(y2, y3))));
		var maxY:Int = Std.int(Math.min(bmp.height - 1, Math.max(y1, Math.max(y2, y3))));

		for (px in minX...maxX + 1)
		{
			for (py in minY...maxY + 1)
			{
				var d1:Float = (px - x2) * (y1 - y2) - (x1 - x2) * (py - y2);
				var d2:Float = (px - x3) * (y2 - y3) - (x2 - x3) * (py - y3);
				var d3:Float = (px - x1) * (y3 - y1) - (x3 - x1) * (py - y1);

				var hasNeg:Bool = (d1 < 0) || (d2 < 0) || (d3 < 0);
				var hasPos:Bool = (d1 > 0) || (d2 > 0) || (d3 > 0);
				if (!(hasNeg && hasPos)) bmp.setPixel32(px, py, color);
			}
		}
	}

	static function drawRing(bmp:BitmapData, cx:Float, cy:Float, radius:Float, thickness:Float, color:Int):Void
	{
		var inner:Float = radius - thickness;
		var x0:Int = Std.int(Math.max(0, cx - radius));
		var x1:Int = Std.int(Math.min(bmp.width - 1, cx + radius));
		var y0:Int = Std.int(Math.max(0, cy - radius));
		var y1:Int = Std.int(Math.min(bmp.height - 1, cy + radius));

		for (px in x0...x1 + 1)
		{
			for (py in y0...y1 + 1)
			{
				var dx:Float = px - cx;
				var dy:Float = py - cy;
				var dist:Float = Math.sqrt(dx * dx + dy * dy);
				if (dist <= radius && dist >= inner) bmp.setPixel32(px, py, color);
			}
		}
	}

	static function drawRoundedRect(bmp:BitmapData, x:Float, y:Float, w:Float, h:Float, radius:Float, color:Int):Void
	{
		radius = Math.max(0, Math.min(radius, Math.min(w, h) * 0.5));
		var x0:Int = Std.int(Math.max(0, x));
		var y0:Int = Std.int(Math.max(0, y));
		var x1:Int = Std.int(Math.min(bmp.width, x + w));
		var y1:Int = Std.int(Math.min(bmp.height, y + h));

		for (px in x0...x1)
		{
			for (py in y0...y1)
			{
				var localX:Float = px - x;
				var localY:Float = py - y;
				var clampedX:Float = Math.max(radius, Math.min(w - radius, localX));
				var clampedY:Float = Math.max(radius, Math.min(h - radius, localY));
				var dx:Float = localX - clampedX;
				var dy:Float = localY - clampedY;
				if (dx * dx + dy * dy <= radius * radius) bmp.setPixel32(px, py, color);
			}
		}
	}
}