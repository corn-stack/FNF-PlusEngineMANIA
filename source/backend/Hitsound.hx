package backend;

import flixel.FlxG;
import flixel.sound.FlxSound;
import openfl.media.Sound;
import objects.Note;

class Hitsound
{
	private static var pools:Map<String, Array<FlxSound>> = new Map();
	private static var indices:Map<String, Int> = new Map();
	private static inline var POOL_SIZE:Int = 4;

	private static function playPooled(soundName:String, volume:Float = 1.0):Void
	{
		if (soundName == null || soundName == '' || volume <= 0)
			return;

		var pool = pools.get(soundName);
		if (pool == null || pool.length == 0 || pool[0].exists == false)
		{
			var asset:Sound = Paths.sound(soundName);
			if (asset == null)
				return;

			pool = [];
			for (i in 0...POOL_SIZE)
			{
				var snd = new FlxSound().loadEmbedded(asset);
				snd.persist = false;
				FlxG.sound.list.add(snd);
				pool.push(snd);
			}
			pools.set(soundName, pool);
			indices.set(soundName, 0);
		}

		var idx:Int = indices.exists(soundName) ? indices.get(soundName) : 0;
		var snd = pool[idx];
		if (snd == null || !snd.exists)
		{
			var asset:Sound = Paths.sound(soundName);
			if (asset == null)
				return;
			snd = new FlxSound().loadEmbedded(asset);
			FlxG.sound.list.add(snd);
			pool[idx] = snd;
		}

		snd.volume = volume;
		snd.play(true);
		indices.set(soundName, (idx + 1) % pool.length);
	}

	public static function playKey():Void
	{
		if (ClientPrefs.data.hitsoundEnabled && ClientPrefs.data.hitsoundMode == 'Keys')
			playPooled('hitsound', ClientPrefs.data.hitsoundVolume);
	}

	public static function playNote(note:Note):Void
	{
		if (note == null || note.hitsoundDisabled || (note.isSustainNote && !note.hitsoundForce))
			return;
		if (!note.hitsoundForce && (!ClientPrefs.data.hitsoundEnabled || ClientPrefs.data.hitsoundMode != 'Notes'))
			return;
		var volume = note.hitsoundVolume;
		if (volume > 0)
			playPooled(note.hitsound, volume);
	}
}
