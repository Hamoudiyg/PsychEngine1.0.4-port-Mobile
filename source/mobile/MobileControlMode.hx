package mobile;

enum abstract MobileControlMode(String) from String to String
{
	var HITBOX = 'HITBOX';
	var HITBOX_EXTRA_SINGLE = 'HITBOX_EXTRA_SINGLE';
	var HITBOX_EXTRA_TWO = 'HITBOX_EXTRA_TWO';
	var CUSTOM_PAD = 'CUSTOM_PAD';
}