package hxvlc.flixel;

#if flixel
class FlxVideo extends hxemvideo.flixel.FlxVideo
{
	public function new(?instance:hxvlc.impl.Instance, smoothing:Bool = true):Void
	{
		super(instance, smoothing);
	}
}
#end
