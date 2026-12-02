package hxvlc.flixel;

#if flixel
class FlxVideoSprite extends hxemvideo.flixel.FlxVideoSprite
{
	public function new(?instance:hxvlc.impl.Instance, ?x:Float = 0, ?y:Float = 0):Void
	{
		super(instance, x, y);
	}
}
#end
