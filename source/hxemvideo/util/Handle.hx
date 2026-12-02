package hxemvideo.util;

import hxemvideo.impl.Instance;

class Handle
{
	public static var sharedInstance:Null<Instance>;

	public static var loading(default, null):Bool = false;

	public static function init(?options:Array<String>):Bool
	{
		return true;
	}

	public static function initAsync(?options:Array<String>, ?finishCallback:Bool->Void):Void
	{
		if (finishCallback != null)
			finishCallback(true);
	}

	public static function dispose():Void {}
}
