package;

import hxemvideo.openfl.Video;
import openfl.display.Sprite;
import openfl.events.Event;

class Main extends Sprite
{
	var video:Video;

	public function new():Void
	{
		super();

		video = new Video();
		video.onVideoFormatSetup.add(resize);
		video.onEndReached.add(function():Void
		{
			trace('Done.');
		});
		video.onEncounteredError.add(function(message:String):Void
		{
			trace('Error: $message');
		});
		addChild(video);

		stage.addEventListener(Event.RESIZE, function(_):Void resize());

		if (video.load('assets/video.mp4'))
			video.play();
	}

	function resize():Void
	{
		if (video.bitmapData == null)
			return;

		final scale:Float = Math.min(stage.stageWidth / video.bitmapData.width, stage.stageHeight / video.bitmapData.height);

		video.width = video.bitmapData.width * scale;
		video.height = video.bitmapData.height * scale;
		video.x = (stage.stageWidth - video.width) / 2;
		video.y = (stage.stageHeight - video.height) / 2;
	}
}
