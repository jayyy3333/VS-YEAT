package states;

import backend.LyfeRadio;

import backend.WeekData;
import backend.Song;
import backend.Highscore;
import flixel.util.FlxDestroyUtil;
import flixel.util.FlxTimer;

class FreeplayState extends MusicBeatState
{
 public static var vocals:FlxSound = null;
 public static var opponentVocals:FlxSound = null;
 var songIndex:Int = 0;
 var mainComplete:Bool = false;
 public static function destroyFreeplayVocals() {
  if(vocals != null) vocals.stop();
  vocals = FlxDestroyUtil.destroy(vocals);
  if(opponentVocals != null) opponentVocals.stop();
  opponentVocals = FlxDestroyUtil.destroy(opponentVocals);
 }
 static var remembered:Int = 0;
 var ids:Array<String> = ['up-2-me','2-alive','afterlyfe','2093','lyfestyle','adl','cocoon'];
 var names:Array<String> = ['UP 2 MË','2 ALIVË','AFTËRLYFE','2093','LYFESTYLE','ADL','COCOON'];
 var index:Int = 0;
 var curDifficulty:Int = 0;
 var choosing:Bool = false;
 var busy:Bool = false;
 var secret:Bool = false;
 var visuals:Array<FlxSprite> = [];
 var outline:Array<FlxSprite> = [];
 var targetX:Float = 0;
 var targetY:Float = 0;
 var status:FlxText;
 override function create() {
  LyfeRadio.enter();
  Paths.clearStoredMemory(); Paths.clearUnusedMemory();
  persistentUpdate = persistentDraw = true;
  PlayState.isStoryMode = false;
  WeekData.reloadWeekFiles(false);
  secret = TitleState.cocoonSessionUnlocked && WeekData.weeksLoaded.exists('cocoon');
  mainComplete = StoryMenuState.weekCompleted.exists('adl') && StoryMenuState.weekCompleted.get('adl');
  if(!secret) { ids.pop(); names.pop(); }
  if(mainComplete) for(id in WeekData.weeksList) {
   if(ids.indexOf(id)<0 && id!='cocoon') {
    ids.push(id); names.push(id.toUpperCase());
   }
  }
  index = Std.int(Math.min(remembered, ids.length-1));
  var bg = new FlxSprite().loadGraphic(Paths.image('yeatstory/background'));
  bg.setGraphicSize(FlxG.width,FlxG.height); bg.updateHitbox(); add(bg);
  redraw(); super.create();
 }
 function unlocked(i:Int):Bool {
  var id=ids[i];
  if(id=='cocoon') return secret;
  if(i>=6) return mainComplete;
  if(i==0) return true;
  return StoryMenuState.weekCompleted.exists(ids[i-1]) && StoryMenuState.weekCompleted.get(ids[i-1]);
 }
 function pageOf(i:Int):Int {
  if(i<6) return Std.int(i/3);
  if(secret && i==6) return 2;
  return (secret?3:2)+Std.int((i-(secret?7:6))/3);
 }
 function sx(v:Float):Float return v*FlxG.width/1280;
 function sy(v:Float):Float return v*FlxG.height/720;
 function picture(key:String,x:Float,y:Float,w:Int,h:Int):FlxSprite {
  var s = new FlxSprite(sx(x),sy(y)).loadGraphic(Paths.image('yeatstory/'+key));
  s.setGraphicSize(Std.int(sx(w)),Std.int(sy(h))); s.updateHitbox(); s.antialiasing=true; add(s); visuals.push(s); return s;
 }
 function label(t:String,x:Float,y:Float,w:Int,size:Int,color:FlxColor=FlxColor.WHITE):FlxText {
  var s = new FlxText(sx(x),sy(y),sx(w),t,Std.int(sy(size)));
  s.setFormat(Paths.font('vcr.ttf'),Std.int(sy(size)),color,CENTER); add(s); visuals.push(s); return s;
 }
 function bar(x:Float,y:Float,w:Float,h:Float):FlxSprite {
  var s = new FlxSprite(sx(x),sy(y)).makeGraphic(Std.int(sx(w)),Std.int(sy(h)),0xFF39FF00); add(s); visuals.push(s); return s;
 }
 function redraw() {
  for(s in visuals) { remove(s,true); s.destroy(); } visuals=[]; outline=[];
  label('FREEPLAY',0,105,1280,24);
  var page=pageOf(index);
  var entries:Array<Int>=[];
  for(i in 0...ids.length) if(pageOf(i)==page) entries.push(i);
  var size=entries.length==1?350:320; var y=195;
  for(j in 0...entries.length) {
   var i=entries[j]; var x=(1280-(entries.length*size+(entries.length-1)*55))/2+j*(size+55);
   var locked=!unlocked(i);
   if(i<6 || ids[i]=='cocoon') picture(ids[i]+(locked && i>0 && i<6?'-locked':''),x,y,size,size);
   else picture('bonus',x,y,size,size);
   label(names[i],x,y+size+8,size,25);
   if(i==index) {
    outline=[bar(x-5,y-5,size+10,5),bar(x-5,y+size,size+10,5),bar(x-5,y,5,size),bar(x+size,y,5,size)];
    if(choosing) {
     label('DIFFICULTY:',x,130,size,20);
     label((ids[i]=='cocoon'?'':'<  ')+Difficulty.getString(curDifficulty,false).toUpperCase()+(ids[i]=='cocoon'?'':'  >'),x,158,size,24,0xFF39FF00);
     var week=WeekData.weeksLoaded.get(ids[i]);
     if(week!=null) {
      var first=Std.int(Math.max(0,Math.min(songIndex-2,week.songs.length-5)));
      var last=Std.int(Math.min(first+5,week.songs.length));
      for(k in first...last) label((k==songIndex?'> ':'')+Std.string(week.songs[k][0]).toUpperCase(),x,y+size+36+(k-first)*22,size,19,k==songIndex?0xFF39FF00:FlxColor.WHITE);
     }
    }
   }
  }
  if(page>0) label('<',5,340,85,54,0xFF39FF00);
  if(page<pageOf(ids.length-1)) label('>',1190,340,85,54,0xFF39FF00);
  status=label('',250,700,780,15);
 }
 function prepare():Bool {
  var week=WeekData.weeksLoaded.get(ids[index]);
  if(week==null) { status.text='WEEK FILE NOT FOUND: '+ids[index]; return false; }
  WeekData.setDirectoryFromWeek(week);
  PlayState.storyWeek=WeekData.weeksList.indexOf(ids[index]);
  Difficulty.loadFromWeek();
  curDifficulty=Difficulty.list.indexOf(ids[index]=='cocoon'?'COCOON':Difficulty.getDefault());
  if(curDifficulty<0) curDifficulty=0;
  if(ids[index]=='cocoon' && Difficulty.list.indexOf('COCOON')<0) { status.text='COCOON DIFFICULTY MISSING'; return false; }
  if(week.songs.length==0 || Difficulty.list.length==0) { status.text='NO SONGS OR DIFFICULTIES'; return false; }
  return true;
 }
 override function update(elapsed:Float) {
  if(!busy) {
   var step=controls.UI_LEFT_P?-1:(controls.UI_RIGHT_P?1:0);
   if(step!=0) {
    if(choosing) { if(ids[index]!='cocoon') curDifficulty=(curDifficulty+step+Difficulty.list.length)%Difficulty.list.length; }
    else { index=Std.int(Math.max(0,Math.min(ids.length-1,index+step))); remembered=index; }
    FlxG.sound.play(Paths.sound('scrollMenu')); redraw();
   }
   if(choosing && (controls.UI_UP_P || controls.UI_DOWN_P)) {
    var count=WeekData.weeksLoaded.get(ids[index]).songs.length;
    songIndex=(songIndex+(controls.UI_UP_P?-1:1)+count)%count;
    FlxG.sound.play(Paths.sound('scrollMenu')); redraw();
   }
   if(controls.BACK) {
    FlxG.sound.play(Paths.sound('cancelMenu'));
    if(choosing) { choosing=false; redraw(); } else { busy=true; MusicBeatState.switchState(new MainMenuState()); }
   } else if(controls.ACCEPT) {
    if(!unlocked(index)) FlxG.sound.play(Paths.sound('cancelMenu'));
    else if(!choosing) { if(prepare()) { songIndex=0; choosing=true; redraw(); FlxG.sound.play(Paths.sound('confirmMenu')); } }
    else launchSong();
   }
  }
  super.update(elapsed);
 }
 function launchSong() {
  var week=WeekData.weeksLoaded.get(ids[index]);
  WeekData.setDirectoryFromWeek(week);
  var songLowercase=Paths.formatToSongPath(Std.string(week.songs[songIndex][0]));
  try {
   Song.loadFromJson(Highscore.formatSong(songLowercase,curDifficulty),songLowercase);
   PlayState.isStoryMode=false;
   PlayState.storyWeek=WeekData.weeksList.indexOf(ids[index]);
   PlayState.storyDifficulty=curDifficulty;
  } catch(e:Dynamic) { status.text='CHART NOT FOUND: '+songLowercase; trace(e); return; }
  LyfeRadio.leave();
  busy=true; persistentUpdate=false;
  @:privateAccess if(PlayState._lastLoadedModDirectory!=Mods.currentModDirectory) Paths.freeGraphicsFromMemory();
  LoadingState.prepareToSong();
  LoadingState.loadAndSwitchState(new PlayState());
  #if !SHOW_LOADING_SCREEN FlxG.sound.music.stop(); #end
  destroyFreeplayVocals();
  #if (MODS_ALLOWED && DISCORD_ALLOWED)
  DiscordClient.loadModRPC();
  #end
 }
}
class SongMetadata
{
	public var songName:String = "";
	public var week:Int = 0;
	public var songCharacter:String = "";
	public var color:Int = -7179779;
	public var folder:String = "";
	public var lastDifficulty:String = null;

	public function new(song:String, week:Int, songCharacter:String, color:Int)
	{
		this.songName = song;
		this.week = week;
		this.songCharacter = songCharacter;
		this.color = color;
		this.folder = Mods.currentModDirectory;
		if(this.folder == null) this.folder = '';
	}
}