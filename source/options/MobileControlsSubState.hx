package options;

import mobile.CustomPadState;
import mobile.MobileConfig;
import mobile.MobileControlMode;

/**
 * Mobile-only options page: control mode, extra buttons, opacity and the
 * Custom Pad editor. Added to `OptionsState` behind `#if mobile` so desktop
 * builds are untouched.
 */
class MobileControlsSubState extends BaseOptionsMenu
{
	public function new()
	{
		title = Language.getPhrase('mobile_menu', 'Mobile Controls');
		rpcTitle = 'Mobile Controls';

		var mode:Option = new MobileModeOption();
		addOption(mode);

		var extra1:Option = new Option('Extra Button 1',
			'Key triggered by EXTRA_1 in the "Hitbox Extra Single"\nand "Hitbox Extra Two" layouts.\nSPACE is what most mods use for dodges/mechanics.',
			'mobileExtra1Key', STRING, MobileConfig.EXTRA_KEY_CHOICES);
		addOption(extra1);

		var extra2:Option = new Option('Extra Button 2',
			'Key triggered by EXTRA_2 in the "Hitbox Extra Two" layout.',
			'mobileExtra2Key', STRING, MobileConfig.EXTRA_KEY_CHOICES);
		addOption(extra2);

		var opacity:Option = new Option('Button Opacity',
			'How visible the on-screen buttons are.',
			'mobileButtonAlpha', PERCENT);
		opacity.minValue = 0.15;
		opacity.maxValue = 1;
		opacity.changeValue = 0.05;
		opacity.scrollSpeed = 0.4;
		opacity.decimals = 2;
		addOption(opacity);
		opacity.onChange = function() MobileConfig.setButtonAlpha(ClientPrefs.data.mobileButtonAlpha);

		var pauseButton:Option = new Option('Pause Button',
			'Shows the PAUSE button in the top corner during gameplay.',
			'mobilePauseButton', BOOL);
		addOption(pauseButton);

		var menuButtons:Option = new Option('Menu Buttons',
			'Shows the A / B / D-Pad buttons in menus.\nTapping menu entries directly always works.',
			'mobileMenuButtons', BOOL);
		addOption(menuButtons);

		var textures:Option = new Option('Custom Button Textures',
			'Uses "images/mobile/<button>.png" when present instead of\nthe procedurally generated buttons.',
			'mobileCustomTextures', BOOL);
		addOption(textures);

		var editor:Option = new Option('Custom Pad Layout',
			'Open the touch-only editor to move/resize the Custom Pad buttons.',
			'mobilePadEditorAction', STRING, ['Open Editor']);
		addOption(editor);
		editor.onChange = openPadEditor;

		super();
	}

	function openPadEditor():Void
	{
		// The editor is a full state: it needs the whole screen and its own camera.
		MusicBeatState.switchState(new CustomPadState());
	}
}

/**
 * `Option` stores the *label* in the dropdown while `ClientPrefs` keeps the
 * canonical enum value, so the saved data stays stable even if labels change.
 */
class MobileModeOption extends Option
{
	public function new()
	{
		super('Control Mode',
			'Which on-screen layout is used during gameplay:\nHitbox, Hitbox + 1 extra button, Hitbox + 2 extra buttons, or a Custom Pad.',
			'mobileControlMode', STRING, ['Hitbox', 'Hitbox Extra Single', 'Hitbox Extra Two', 'Custom Pad']);
	}

	override public function getValue():Dynamic
	{
		return MobileConfig.modeLabel(MobileConfig.getMode());
	}

	override public function setValue(value:Dynamic):Dynamic
	{
		MobileConfig.setMode(modeFromLabel(Std.string(value)));
		return value;
	}

	static function modeFromLabel(label:String):MobileControlMode
	{
		if (label == null) return MobileControlMode.HITBOX;

		var normalized:String = label.toUpperCase().replace(' ', '_');
		return switch (normalized)
		{
			case 'HITBOX_EXTRA_SINGLE': MobileControlMode.HITBOX_EXTRA_SINGLE;
			case 'HITBOX_EXTRA_TWO': MobileControlMode.HITBOX_EXTRA_TWO;
			case 'CUSTOM_PAD': MobileControlMode.CUSTOM_PAD;
			default: MobileControlMode.HITBOX;
		}
	}
}
