package states;

import backend.LyfeRadio;

import backend.WeekData;
import backend.Song;
import backend.StageData;
import flixel.util.FlxTimer;

class StoryMenuState extends MusicBeatState
{
 public static var weekCompleted:Map<String, Bool> = new Map<String, Bool>();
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
  PlayState.isStoryMode = true;
  // Match Freeplay's COCOON visibility check, then restore Story Mode weeks.
  WeekData.reloadWeekFiles(false);
  secret = WeekData.weeksLoaded.exists('cocoon');
  WeekData.reloadWeekFiles(true);
  secret = TitleState.cocoonSessionUnlocked && WeekData.weeksLoaded.exists('cocoon');
  index = Std.int(Math.min(remembered, secret ? 6 : 5));
  var bg = new FlxSprite().loadGraphic(Paths.image('yeatstory/background'));
  bg.setGraphicSize(FlxG.width,FlxG.height); bg.updateHitbox(); add(bg);
  redraw(); super.create();
 }
 function unlocked(i:Int):Bool {
  if(i==6) return secret;
  if(i==0) return true;
  return weekCompleted.exists(ids[i-1]) && weekCompleted.get(ids[i-1]);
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
  var page=Std.int(index/3); var start=page*3; var count=page==2?1:3;
  var size=page==2?350:320; var y=195;
  for(j in 0...count) {
   var i=start+j; var x=page==2?465:105+j*375;
   var locked=!unlocked(i);
   picture(ids[i]+(locked && i>0 && i<6?'-locked':''),x,y,size,size);
   label(names[i],x,y+size+8,size,25);
   if(i==index) {
    targetX=x; targetY=y;
    outline=[bar(x-5,y-5,size+10,5),bar(x-5,y+size,size+10,5),bar(x-5,y,5,size),bar(x+size,y,5,size)];
    if(choosing) {
     label('DIFFICULTY:',x,130,size,20);
     label((i==6?'':'<  ')+Difficulty.getString(curDifficulty,false).toUpperCase()+(i==6?'':'  >'),x,158,size,24,0xFF39FF00);
     var week=WeekData.weeksLoaded.get(ids[i]);
     if(week!=null) { var songs:Array<String>=[]; for(song in week.songs) songs.push(Std.string(song[0]).toUpperCase()); label(songs.join('\n'),x,y+size+43,size,19); }
    }
   }
  }
  if(page>0) label('<',5,340,85,54,0xFF39FF00);
  if(page==0 || (page==1 && secret)) label('>',1190,340,85,54,0xFF39FF00);
  status=label('',250,680,780,16);
 }
 function prepare():Bool {
  var week=WeekData.weeksLoaded.get(ids[index]);
  if(week==null) { status.text='WEEK FILE NOT FOUND: '+ids[index]; return false; }
  WeekData.setDirectoryFromWeek(week);
  PlayState.storyWeek=WeekData.weeksList.indexOf(ids[index]);
  Difficulty.loadFromWeek();
  curDifficulty=Difficulty.list.indexOf(index==6?'COCOON':Difficulty.getDefault());
  if(curDifficulty<0) curDifficulty=0;
  if(index==6 && Difficulty.list.indexOf('COCOON')<0) { status.text='COCOON DIFFICULTY MISSING'; return false; }
  return true;
 }
 override function update(elapsed:Float) {
  if(!busy) {
   var step=controls.UI_LEFT_P?-1:(controls.UI_RIGHT_P?1:0);
   if(step!=0) {
    if(choosing) { if(index!=6) curDifficulty=(curDifficulty+step+Difficulty.list.length)%Difficulty.list.length; }
    else { index=Std.int(Math.max(0,Math.min(secret?6:5,index+step))); remembered=index; }
    FlxG.sound.play(Paths.sound('scrollMenu')); redraw();
   }
   if(controls.BACK) {
    FlxG.sound.play(Paths.sound('cancelMenu'));
    if(choosing) { choosing=false; redraw(); } else { busy=true; MusicBeatState.switchState(new MainMenuState()); }
   } else if(controls.ACCEPT) {
    if(!unlocked(index)) FlxG.sound.play(Paths.sound('cancelMenu'));
    else if(!choosing) { if(prepare()) { choosing=true; redraw(); FlxG.sound.play(Paths.sound('confirmMenu')); } }
    else launchWeek();
   }
  }
  super.update(elapsed);
 }
 function launchWeek() {
  var week=WeekData.weeksLoaded.get(ids[index]);
  WeekData.setDirectoryFromWeek(week);
  var songs:Array<String>=[]; for(song in week.songs) songs.push(song[0]);
  if(songs.length==0) { status.text='NO SONGS IN WEEK'; return; }
  try {
   PlayState.storyPlaylist=songs; PlayState.isStoryMode=true;
   PlayState.storyWeek=WeekData.weeksList.indexOf(ids[index]);
   PlayState.storyDifficulty=curDifficulty;
   var suffix=Difficulty.getFilePath(curDifficulty); if(suffix==null) suffix='';
   Song.loadFromJson(songs[0].toLowerCase()+suffix,songs[0].toLowerCase());
   PlayState.campaignScore=0; PlayState.campaignMisses=0;
  } catch(e:Dynamic) { status.text='CHART NOT FOUND'; trace(e); return; }
  LyfeRadio.leave();
  busy=true; FlxG.sound.play(Paths.sound('confirmMenu'));
  var directory=StageData.forceNextDirectory; LoadingState.loadNextDirectory(); StageData.forceNextDirectory=directory;
  @:privateAccess if(PlayState._lastLoadedModDirectory!=Mods.currentModDirectory) Paths.freeGraphicsFromMemory();
  LoadingState.prepareToSong();
  new FlxTimer().start(0.5,function(tmr:FlxTimer) {
   #if !SHOW_LOADING_SCREEN FlxG.sound.music.stop(); #end
   LoadingState.loadAndSwitchState(new PlayState(),true); FreeplayState.destroyFreeplayVocals();
  });
 }
}
