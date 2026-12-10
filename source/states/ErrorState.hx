package states;

#if mobile
import flixel.input.touch.FlxTouch;
#end

class ErrorState extends MusicBeatState
{
	public var acceptCallback:Void->Void;
	public var backCallback:Void->Void;
	public var errorMsg:String;

	public function new(error:String, accept:Void->Void = null, back:Void->Void = null)
	{
		this.errorMsg = error;
		this.acceptCallback = accept;
		this.backCallback = back;

		super();
	}

	public var errorSine:Float = 0;
	public var errorText:FlxText;
	override function create()
	{
		var bg = new FlxSprite().loadGraphic(Paths.image('menuDesat'));
		bg.color = FlxColor.GRAY;
		bg.antialiasing = ClientPrefs.data.antialiasing;
		add(bg);
		bg.screenCenter();

		errorText = new FlxText(0, 0, FlxG.width - 300, errorMsg, 32);
		errorText.setFormat(Paths.font("vcr.ttf"), 32, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		errorText.scrollFactor.set();
		errorText.borderSize = 2;
		errorText.screenCenter();
		add(errorText);
		super.create();
	}

	override function update(elapsed:Float)
	{
		errorSine += 180 * elapsed;
		errorText.alpha = 1 - Math.sin((Math.PI * errorSine) / 180);

		#if mobile
		// النقر في أي مكان يعمل كـ Accept
		var touchJustPressed:Bool = false;
		var touchList:Array<FlxTouch> = FlxG.touches.list;
		if (touchList != null) {
			for (touch in touchList) {
				if (touch != null && touch.justPressed) {
					touchJustPressed = true;
					break;
				}
			}
		}
		if (touchJustPressed || FlxG.mouse.justPressed) {
			if (acceptCallback != null) acceptCallback();
			else if (backCallback != null) backCallback();
		}
		#end

		if(controls.ACCEPT && acceptCallback != null)
			acceptCallback();
		else if(controls.BACK && backCallback != null)
			backCallback();

		super.update(elapsed);
	}
}