package hxvlc.openfl;

#if openfl
class Texture extends hxemvideo.openfl.Texture
{
	public function new(context:openfl.display3D.Context3D, width:Int, height:Int, ?format:openfl.display3D.Context3DTextureFormat):Void
	{
		super(context, width, height, format);
	}
}
#end
