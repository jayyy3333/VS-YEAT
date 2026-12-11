package states;

import backend.LyfeRadio;

import states.editors.MasterEditorMenu;
import options.OptionsState;
import flixel.util.FlxTimer;

enum MainMenuColumn { LEFT; CENTER; RIGHT; }

class MainMenuState extends MusicBeatState
{
 public static var psychEngineVersion:String = '1.0.4';
 public static var curSelected:Int = 0;
 public static var curColumn:MainMenuColumn = CENTER;
 var names:Array<String> = ['story_mode','freeplay', #if MODS_ALLOWED 'mods', #end 'credits','options'];
 var glows:Array<FlxSprite> = [];
 var areas:Array<FlxSprite> = [];
 var clock:Float = 0;
 var busy:Bool = false;
 var code:Array<String> = ['UP','DOWN','DOWN','LEFT','RIGHT','RIGHT'];
 var progress:Int = 0;
 var radioPanel:FlxSprite;
 var radioCover:FlxSprite;
 var radioTitle:FlxText;
 var radioAlbum:FlxText;
 var radioButtons:Array<FlxText> = [];
 var radioRevision:Int = -1;
 function buildRadio() {
  var x=FlxG.width-320; var y=FlxG.height-112;
  radioPanel=new FlxSprite(x,y).makeGraphic(308,100,0xEE161616); add(radioPanel);
  radioCover=new FlxSprite(x+8,y+8).makeGraphic(82,82,0xFF333333); add(radioCover);
  radioTitle=new FlxText(x+98,y+7,202,'',17); add(radioTitle);
  radioAlbum=new FlxText(x+98,y+31,202,'',12); radioAlbum.color=0xFF39FF00; add(radioAlbum);
  for(i in 0...3) {
   var b=new FlxText(x+98+i*67,y+62,64,['|<','II','>|'][i],20);
   b.alignment=CENTER; b.color=FlxColor.WHITE; add(b); radioButtons.push(b);
  }
  refreshRadio();
 }
 function refreshRadio() {
  radioRevision=LyfeRadio.revision;
  var track=LyfeRadio.current();
  radioTitle.text=LyfeRadio.active && track!=null ? track.title : 'No instrumentals';
  radioAlbum.text=LyfeRadio.active && track!=null ? 'LYFE RADIO | '+track.album : 'LYFE RADIO | Add Inst.ogg';
  radioButtons[1].text=LyfeRadio.paused ? '>' : 'II';
  var graphic=track==null ? null : Paths.image('yeatstory/'+track.id);
  if(graphic==null && track!=null) graphic=Paths.image('storymenu/'+track.id);
  if(graphic!=null) {radioCover.loadGraphic(graphic); radioCover.setGraphicSize(82,82); radioCover.updateHitbox();}
 }

 override function create() {
  super.create();
  #if MODS_ALLOWED
  Mods.pushGlobalMods();
  #end
  Mods.loadTopMod();
  #if DISCORD_ALLOWED
  DiscordClient.changePresence("In the Menus", null);
  #end
  persistentUpdate = persistentDraw = true;
  var bg = new FlxSprite().loadGraphic(Paths.image('yeatmenu/bandana'));
  bg.setGraphicSize(FlxG.width, FlxG.height); bg.updateHitbox(); bg.scrollFactor.set(); bg.antialiasing = true; add(bg);
  for (name in names) {
   var glow = new FlxSprite().loadGraphic(Paths.image('yeatmenu/glow_' + name));
   glow.setGraphicSize(FlxG.width, FlxG.height); glow.updateHitbox(); glow.scrollFactor.set(); glow.antialiasing = true; glow.alpha = 0; add(glow); glows.push(glow);
   var r = switch(name) {
    case 'story_mode': [0.2089643,0.3211207,0.1889764,0.1325431];
    case 'freeplay': [0.2089643,0.5786638,0.1992732,0.1346983];
    case 'mods': [0.5960024,0.3211207,0.1913992,0.1314655];
    case 'credits': [0.5990309,0.5786638,0.1901878,0.1314655];
    case 'options': [0.3749243,0.7219828,0.2489400,0.1271552];
    default: [0.,0.,0.,0.];
   };
   var area = new FlxSprite(r[0]*FlxG.width,r[1]*FlxG.height);
   area.makeGraphic(Std.int(r[2]*FlxG.width),Std.int(r[3]*FlxG.height),0x00000000); area.scrollFactor.set(); areas.push(area);
  }
  curSelected = Std.int(Math.max(0,Math.min(curSelected,names.length-1)));
  FlxG.mouse.visible = true;
  LyfeRadio.enter(); buildRadio();
 }
 function choose(name:String) {
  var i = names.indexOf(name); if(i < 0 || i == curSelected) return;
  curSelected = i; clock = 0; FlxG.sound.play(Paths.sound('scrollMenu'));
 }
 function direction(key:String) {
  if(key == code[progress]) progress++; else progress = key == code[0] ? 1 : 0;
  if(progress == code.length) { progress = 0; unlockCocoon(); }
  var n = names[curSelected];
  switch(key) {
   case 'UP': choose(switch(n) {case 'freeplay': 'story_mode'; case 'credits': names.indexOf('mods') >= 0 ? 'mods' : 'story_mode'; case 'options': 'freeplay'; default: 'options';});
   case 'DOWN': choose(switch(n) {case 'story_mode': 'freeplay'; case 'mods': 'credits'; case 'options': 'story_mode'; default: 'options';});
   case 'LEFT': choose(switch(n) {case 'mods': 'story_mode'; case 'credits': 'freeplay'; case 'options': 'freeplay'; default: n;});
   case 'RIGHT': choose(switch(n) {case 'story_mode': names.indexOf('mods') >= 0 ? 'mods' : 'credits'; case 'freeplay','options': 'credits'; default: n;});
  }
 }
 function unlockCocoon() {
  #if sys
  var root = 'mods/VS YEAT/';
  var template = root + 'cocoon-unlock/week-template.txt';
  var target = root + 'weeks/cocoon.json';
  try {
   if(sys.FileSystem.exists(template) && !sys.FileSystem.exists(target)) {
    sys.io.File.saveContent(target,sys.io.File.getContent(template));
    FlxG.sound.play(Paths.sound('confirmMenu'));
   }
  } catch(e:Dynamic) { trace(e); }
  #end
 }
 override function update(elapsed:Float) {
  super.update(elapsed);
  clock += elapsed;
  if(FlxG.sound.music != null && FlxG.sound.music.volume < 0.8) FlxG.sound.music.volume = Math.min(0.8,FlxG.sound.music.volume + elapsed*0.5);
  for(i in 0...glows.length) glows[i].alpha = i == curSelected ? (busy ? 1 : 0.38 + 0.55*(0.5+0.5*Math.sin(clock*3.5))) : 0;
  if(radioRevision!=LyfeRadio.revision) refreshRadio();
  if(busy) return;
  if(FlxG.mouse.justPressed && FlxG.mouse.overlaps(radioPanel)) {
   for(i in 0...radioButtons.length) if(FlxG.mouse.overlaps(radioButtons[i])) {
    if(i==1) LyfeRadio.toggle(); else LyfeRadio.skip(i==0?-1:1);
    refreshRadio(); break;
   }
   return;
  }
  if(controls.UI_UP_P) direction('UP');
  if(controls.UI_DOWN_P) direction('DOWN');
  if(controls.UI_LEFT_P) direction('LEFT');
  if(controls.UI_RIGHT_P) direction('RIGHT');
  var click = false;
  if(FlxG.mouse.deltaScreenX != 0 || FlxG.mouse.deltaScreenY != 0 || FlxG.mouse.justPressed) {
   for(i in 0...areas.length) if(FlxG.mouse.overlaps(areas[i])) {choose(names[i]); click = FlxG.mouse.justPressed; break;}
  }
  if(controls.BACK) {busy = true; FlxG.mouse.visible = false; FlxG.sound.play(Paths.sound('cancelMenu')); MusicBeatState.switchState(new TitleState()); return;}
  #if desktop
  if(controls.justPressed('debug_1')) {busy = true; FlxG.mouse.visible = false; MusicBeatState.switchState(new MasterEditorMenu()); return;}
  #end
  if(controls.ACCEPT || click) {
   busy = true; FlxG.mouse.visible = false; FlxG.sound.play(Paths.sound('confirmMenu'));
   new FlxTimer().start(0.25,function(t:FlxTimer) {
    switch(names[curSelected]) {
     case 'story_mode': MusicBeatState.switchState(new StoryMenuState());
     case 'freeplay': MusicBeatState.switchState(new FreeplayState());
     #if MODS_ALLOWED
     case 'mods': MusicBeatState.switchState(new ModsMenuState());
     #end
     case 'credits': MusicBeatState.switchState(new CreditsState());
     case 'options':
      OptionsState.onPlayState = false;
      if(PlayState.SONG != null) {PlayState.SONG.arrowSkin = null; PlayState.SONG.splashSkin = null; PlayState.stageUI = 'normal';}
      MusicBeatState.switchState(new OptionsState());
    }
   });
  }
 }
}
