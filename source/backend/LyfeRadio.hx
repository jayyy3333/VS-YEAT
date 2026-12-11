package backend;

import openfl.media.Sound;
import openfl.utils.Assets;
import openfl.utils.AssetType;
import states.StoryMenuState;

typedef RadioTrack = { var title:String; var album:String; var id:String; var folder:String; }

class LyfeRadio {
 public static var tracks:Array<RadioTrack> = [];
 public static var index:Int = 0;
 public static var paused:Bool = false;
 public static var active:Bool = false;
 public static var revision:Int = 0;
 static var ended:Bool = false;
 static var ids = ['up-2-me','2-alive','afterlyfe','2093','lyfestyle','adl','cocoon'];
 public static function enter():Void {
  var old = current();
  WeekData.reloadWeekFiles(null);
  tracks = [];
  for(id in ids) {
   //if(id != 'up-2-me' && StoryMenuState.weekCompleted.get(id) != true) continue;
   var week = WeekData.weeksLoaded.get(id);
   if(week == null) continue;
   for(song in week.songs) tracks.push({title:Std.string(song[0]),album:week.weekName,id:id,folder:week.folder});
  }
  index = 0;
  if(old != null) for(i in 0...tracks.length) if(tracks[i].id == old.id && tracks[i].title == old.title) {index=i; break;}
  if(!active || old == null || current() == null || old.title != current().title) start(1);
 }
 public static function current():RadioTrack return tracks.length > index ? tracks[index] : null;
 public static function leave():Void {active=false; paused=false; ended=false;}
 static function load(track:RadioTrack):Sound {
  var previous=Mods.currentModDirectory;
  Mods.currentModDirectory=track.folder;
  var name=Paths.formatToSongPath(track.title);
  var plain=name.replace('ë','e').replace('ä','a').replace('ö','o');
  var result:Sound=null;
  for(key in [name,plain]) {
   var path=Paths.getPath(key+'/Inst.'+Paths.SOUND_EXT,AssetType.SOUND,'songs');
   try {
    #if sys
    if(sys.FileSystem.exists(path)) result=Sound.fromFile(path);
    else #end
    if(Assets.exists(path,AssetType.SOUND)) result=Assets.getSound(path);
   } catch(e:Dynamic) {trace(e);}
   if(result!=null) break;
  }
  Mods.currentModDirectory=previous;
  return result;
 }
 static function start(direction:Int):Void {
  paused=false; ended=false; active=false; revision++;
  if(tracks.length==0) return;
  for(i in 0...tracks.length) {
   var sound=load(tracks[index]);
   if(sound!=null) {
    FlxG.sound.playMusic(sound,0.8,false);
    active=true;
    FlxG.sound.music.onComplete=function() {if(active) ended=true;};
    return;
   }
   index=(index+direction+tracks.length)%tracks.length;
  }
  // Keep the existing menu theme when no instrumentals are installed.
  if(FlxG.sound.music==null || !FlxG.sound.music.playing) FlxG.sound.playMusic(Paths.music('freakyMenu'),0.8);
 }
 public static function skip(direction:Int):Void {
  if(tracks.length==0) return;
  index=(index+direction+tracks.length)%tracks.length; start(direction);
 }
 public static function toggle():Void {
  if(!active || FlxG.sound.music==null) return;
  paused=!paused;
  if(paused) FlxG.sound.music.pause(); else FlxG.sound.music.resume();
  revision++;
 }
 public static function update():Void {if(active && ended) skip(1);}
}
