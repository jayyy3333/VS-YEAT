package states;

import backend.WeekData;

import flixel.input.keyboard.FlxKey;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.graphics.frames.FlxFrame;
import flixel.group.FlxGroup;
import flixel.input.gamepad.FlxGamepad;
import haxe.Json;

import openfl.Assets;
import openfl.display.Bitmap;
import openfl.display.BitmapData;

import shaders.ColorSwap;

import states.StoryMenuState;
import states.MainMenuState;

typedef TitleData =
{
	var titlex:Float;
	var titley:Float;
	var startx:Float;
	var starty:Float;
	var gfx:Float;
	var gfy:Float;
	var backgroundSprite:String;
	var bpm:Float;
	
	@:optional var animation:String;
	@:optional var dance_left:Array<Int>;
	@:optional var dance_right:Array<Int>;
	@:optional var idle:Bool;
}

class TitleState extends MusicBeatState
{
	public static var muteKeys:Array<FlxKey> = [FlxKey.ZERO];
	public static var volumeDownKeys:Array<FlxKey> = [FlxKey.NUMPADMINUS, FlxKey.MINUS];
	public static var volumeUpKeys:Array<FlxKey> = [FlxKey.NUMPADPLUS, FlxKey.PLUS];

	public static var initialized:Bool = false;

 public static var closedState:Bool = false;
 var logoGlow:FlxSprite;
 var symbolGlow:FlxSprite;
 var promptGlow:FlxSprite;
 var smoke:FlxSprite;
 var clock:Float = 0;
 var transitioning:Bool = false;
	static var cocoonSessionReset:Bool = false;

 override public function create():Void
 {
  if (!cocoonSessionReset)
  {
   cocoonSessionReset = true;
   #if sys
   var cocoonFile = 'mods/VS YEAT/weeks/cocoon.json';
   try
   {
    if (sys.FileSystem.exists(cocoonFile) && !sys.FileSystem.isDirectory(cocoonFile))
     sys.FileSystem.deleteFile(cocoonFile);
   }
   catch (e:Dynamic) { trace('COCOON reset failed: ' + e); }
   #end
  }
		Paths.clearStoredMemory();
		super.create();
		Paths.clearUnusedMemory();

		if(!initialized)
		{
			ClientPrefs.loadPrefs();
			Language.reloadPhrases();
		}


		if(!initialized)
		{
			if(FlxG.save.data != null && FlxG.save.data.fullscreen)
			{
				FlxG.fullscreen = FlxG.save.data.fullscreen;
				//trace('LOADED FULLSCREEN SETTING!!');
			}
			persistentUpdate = true;
			persistentDraw = true;
		}

		if (FlxG.save.data.weekCompleted != null)
		{
			StoryMenuState.weekCompleted = FlxG.save.data.weekCompleted;
		}

		FlxG.mouse.visible = false;
		#if FREEPLAY
		MusicBeatState.switchState(new FreeplayState());
		#elseif CHARTING
		MusicBeatState.switchState(new ChartingState());
		#else
		if(FlxG.save.data.flashing == null && !FlashingState.leftState)
		{
			FlxTransitionableState.skipNextTransIn = true;
			FlxTransitionableState.skipNextTransOut = true;
			MusicBeatState.switchState(new FlashingState());
		}
		else
			startIntro();
		#end
	}

 function layer(name:String):FlxSprite {
  var sprite = new FlxSprite().loadGraphic(Paths.image('yeattitle/' + name));
  sprite.setGraphicSize(FlxG.width, FlxG.height);
  sprite.updateHitbox(); sprite.scrollFactor.set(); sprite.antialiasing = true;
  add(sprite); return sprite;
 }
 function startIntro():Void {
  persistentUpdate = persistentDraw = true;
  initialized = true; closedState = false;
  Conductor.bpm = 102;
  if (FlxG.sound.music == null || !FlxG.sound.music.playing) {
   FlxG.sound.playMusic(Paths.music('freakyMenu'), 0);
   FlxG.sound.music.fadeIn(2, 0, 0.7);
  }
  layer('artwork');
  logoGlow = layer('logo_glow'); symbolGlow = layer('symbol_glow'); promptGlow = layer('prompt_glow');
  smoke = new FlxSprite().loadGraphic(Paths.image('yeattitle/smoke'));
  smoke.setGraphicSize(Std.int(165 * FlxG.width / 1671), Std.int(62 * FlxG.height / 941));
  smoke.updateHitbox(); smoke.scrollFactor.set(); smoke.antialiasing = true; add(smoke);
 }
 override function update(elapsed:Float):Void {
  if (FlxG.sound.music != null) Conductor.songPosition = FlxG.sound.music.time;
  super.update(elapsed);
  if (logoGlow == null || transitioning) return;
  clock += elapsed;
  logoGlow.alpha = 0.2 + 0.7 * (0.5 + 0.5 * Math.sin(clock * 2.4));
  symbolGlow.alpha = 0.15 + 0.5 * (0.5 + 0.5 * Math.sin(clock * 2.0));
  promptGlow.alpha = 0.1 + 0.9 * (0.5 + 0.5 * Math.sin(clock * 3.0));
  smoke.x = (845 - 12 * Math.sin(clock * 0.8)) * FlxG.width / 1671;
  smoke.y = (145 - 6 * Math.sin(clock * 0.8)) * FlxG.height / 941;
  smoke.alpha = 0.45 + 0.3 * Math.sin(clock * 0.8);
  var pressed = FlxG.keys.justPressed.ENTER || controls.ACCEPT;
  var pad = FlxG.gamepads.lastActive;
  if (pad != null && pad.justPressed.START) pressed = true;
  if (pressed) {
   transitioning = true; promptGlow.alpha = 1;
   FlxG.sound.play(Paths.sound('confirmMenu'), 0.7);
   var black = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
   black.scale.set(FlxG.width, FlxG.height); black.updateHitbox(); black.scrollFactor.set(); black.alpha = 0; add(black);
   FlxTween.tween(black, {alpha: 1}, 0.65, {onComplete: function(t:FlxTween) {
    closedState = true; MusicBeatState.switchState(new MainMenuState());
   }});
  }
 }
}
