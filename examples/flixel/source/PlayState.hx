package;

import flixel.FlxG;
import flixel.FlxState;
import flixel.util.FlxTimer;
import hxemvideo.flixel.FlxVideoSprite;

class PlayState extends FlxState
{
	override public function create():Void
	{
		super.create();

		final video:FlxVideoSprite = new FlxVideoSprite(0, 0);
		video.antialiasing = true;
		video.bitmap.onVideoFormatSetup.add(function():Void
		{
			if (video.bitmap != null && video.bitmap.bitmapData != null)
			{
				final scale:Float = Math.min(FlxG.width / video.bitmap.bitmapData.width, FlxG.height / video.bitmap.bitmapData.height);

				video.setGraphicSize(video.bitmap.bitmapData.width * scale, video.bitmap.bitmapData.height * scale);
				video.updateHitbox();
				video.screenCenter();
			}
		});
		video.bitmap.onEndReached.add(video.destroy);
		add(video);

		if (video.load('assets/video.mp4'))
			FlxTimer.wait(0.001, () -> video.play());
	}
}
