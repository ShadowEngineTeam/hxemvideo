package hxvlc.openfl;

#if openfl
class Video extends hxemvideo.openfl.Video
{
	public function new(?instance:hxvlc.impl.Instance, smoothing:Bool = true):Void
	{
		super(instance, smoothing);
	}
}
#end
