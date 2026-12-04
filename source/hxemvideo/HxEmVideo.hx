package hxemvideo;

#if !cpp
#error 'hxemvideo supports only C++ target platforms.'
#end

/**
 * The hxemvideo C API (`project/include/hxemvideo.h`): the browser's HTMLVideoElement, by id.
 * Functions and constants drop their `hxemvideo_` and `HXEMVIDEO_` prefixes; see the header for each one.
 */
@:buildXml('<include name="${haxelib:hxemvideo}/project/Build.xml" />')
@:include('hxemvideo.h')
@:unreflective
extern class HxEmVideo
{
	static inline final EVENT_NONE:Int = 0;

	static inline final EVENT_ABORT:Int = 1;

	static inline final EVENT_CANPLAY:Int = 2;

	static inline final EVENT_CANPLAYTHROUGH:Int = 3;

	static inline final EVENT_DURATIONCHANGE:Int = 4;

	static inline final EVENT_EMPTIED:Int = 5;

	static inline final EVENT_ENDED:Int = 6;

	static inline final EVENT_ERROR:Int = 7;

	static inline final EVENT_LOADEDDATA:Int = 8;

	static inline final EVENT_LOADEDMETADATA:Int = 9;

	static inline final EVENT_LOADSTART:Int = 10;

	static inline final EVENT_PAUSE:Int = 11;

	static inline final EVENT_PLAY:Int = 12;

	static inline final EVENT_PLAYING:Int = 13;

	static inline final EVENT_PROGRESS:Int = 14;

	static inline final EVENT_RATECHANGE:Int = 15;

	static inline final EVENT_RESIZE:Int = 16;

	static inline final EVENT_SEEKED:Int = 17;

	static inline final EVENT_SEEKING:Int = 18;

	static inline final EVENT_STALLED:Int = 19;

	static inline final EVENT_SUSPEND:Int = 20;

	static inline final EVENT_TIMEUPDATE:Int = 21;

	static inline final EVENT_VOLUMECHANGE:Int = 22;

	static inline final EVENT_WAITING:Int = 23;

	static inline final EVENT_STOPPED:Int = 24;

	static inline final EVENT_PLAY_REJECTED:Int = 25;

	static inline final HAVE_NOTHING:Int = 0;

	static inline final HAVE_METADATA:Int = 1;

	static inline final HAVE_CURRENT_DATA:Int = 2;

	static inline final HAVE_FUTURE_DATA:Int = 3;

	static inline final HAVE_ENOUGH_DATA:Int = 4;

	static inline final NETWORK_EMPTY:Int = 0;

	static inline final NETWORK_IDLE:Int = 1;

	static inline final NETWORK_LOADING:Int = 2;

	static inline final NETWORK_NO_SOURCE:Int = 3;

	static inline final MEDIA_ERR_NONE:Int = 0;

	static inline final MEDIA_ERR_ABORTED:Int = 1;

	static inline final MEDIA_ERR_NETWORK:Int = 2;

	static inline final MEDIA_ERR_DECODE:Int = 3;

	static inline final MEDIA_ERR_SRC_NOT_SUPPORTED:Int = 4;

	static inline final PRELOAD_NONE:Int = 0;

	static inline final PRELOAD_METADATA:Int = 1;

	static inline final PRELOAD_AUTO:Int = 2;

	static inline final CAN_PLAY_NO:Int = 0;

	static inline final CAN_PLAY_MAYBE:Int = 1;

	static inline final CAN_PLAY_PROBABLY:Int = 2;

	static inline final RANGES_BUFFERED:Int = 0;

	static inline final RANGES_SEEKABLE:Int = 1;

	static inline final RANGES_PLAYED:Int = 2;

	@:native('hxemvideo_create')
	static function create():Int;

	@:native('hxemvideo_dispose')
	static function dispose(id:Int):Void;

	@:native('hxemvideo_set_src_url')
	static function set_src_url(id:Int, url:cpp.ConstCharStar):Void;

	@:native('hxemvideo_set_src_file')
	static function set_src_file(id:Int, path:cpp.ConstCharStar):Void;

	@:native('hxemvideo_set_src_memory')
	static function set_src_memory(id:Int, data:cpp.RawConstPointer<cpp.UInt8>, length:cpp.SizeT):Void;

	@:native('hxemvideo_get_current_src')
	static function get_current_src(id:Int, buffer:Null<cpp.RawPointer<cpp.Char>>, size:Int):Int;

	@:native('hxemvideo_load')
	static function load(id:Int):Void;

	@:native('hxemvideo_play')
	static function play(id:Int):Void;

	@:native('hxemvideo_pause')
	static function pause(id:Int):Void;

	@:native('hxemvideo_resume')
	static function resume(id:Int):Void;

	@:native('hxemvideo_stop')
	static function stop(id:Int):Void;

	@:native('hxemvideo_fast_seek')
	static function fast_seek(id:Int, time:Float):Void;

	@:native('hxemvideo_can_play_type')
	static function can_play_type(type:cpp.ConstCharStar):Int;

	@:native('hxemvideo_poll_event')
	static function poll_event(id:Int):Int;

	@:native('hxemvideo_get_ready_state')
	static function get_ready_state(id:Int):Int;

	@:native('hxemvideo_get_network_state')
	static function get_network_state(id:Int):Int;

	@:native('hxemvideo_get_paused')
	static function get_paused(id:Int):Int;

	@:native('hxemvideo_get_ended')
	static function get_ended(id:Int):Int;

	@:native('hxemvideo_get_seeking')
	static function get_seeking(id:Int):Int;

	@:native('hxemvideo_get_video_width')
	static function get_video_width(id:Int):Int;

	@:native('hxemvideo_get_video_height')
	static function get_video_height(id:Int):Int;

	@:native('hxemvideo_get_error_code')
	static function get_error_code(id:Int):Int;

	@:native('hxemvideo_get_error_message')
	static function get_error_message(id:Int, buffer:Null<cpp.RawPointer<cpp.Char>>, size:Int):Int;

	@:native('hxemvideo_get_current_time')
	static function get_current_time(id:Int):Float;

	@:native('hxemvideo_set_current_time')
	static function set_current_time(id:Int, time:Float):Void;

	@:native('hxemvideo_get_duration')
	static function get_duration(id:Int):Float;

	@:native('hxemvideo_get_ranges_length')
	static function get_ranges_length(id:Int, ranges:Int):Int;

	@:native('hxemvideo_get_ranges_start')
	static function get_ranges_start(id:Int, ranges:Int, index:Int):Float;

	@:native('hxemvideo_get_ranges_end')
	static function get_ranges_end(id:Int, ranges:Int, index:Int):Float;

	@:native('hxemvideo_get_playback_rate')
	static function get_playback_rate(id:Int):Float;

	@:native('hxemvideo_set_playback_rate')
	static function set_playback_rate(id:Int, rate:Float):Void;

	@:native('hxemvideo_get_default_playback_rate')
	static function get_default_playback_rate(id:Int):Float;

	@:native('hxemvideo_set_default_playback_rate')
	static function set_default_playback_rate(id:Int, rate:Float):Void;

	@:native('hxemvideo_get_preserves_pitch')
	static function get_preserves_pitch(id:Int):Int;

	@:native('hxemvideo_set_preserves_pitch')
	static function set_preserves_pitch(id:Int, value:Int):Void;

	@:native('hxemvideo_get_volume')
	static function get_volume(id:Int):Float;

	@:native('hxemvideo_set_volume')
	static function set_volume(id:Int, volume:Float):Void;

	@:native('hxemvideo_get_muted')
	static function get_muted(id:Int):Int;

	@:native('hxemvideo_set_muted')
	static function set_muted(id:Int, value:Int):Void;

	@:native('hxemvideo_get_default_muted')
	static function get_default_muted(id:Int):Int;

	@:native('hxemvideo_set_default_muted')
	static function set_default_muted(id:Int, value:Int):Void;

	@:native('hxemvideo_get_loop')
	static function get_loop(id:Int):Int;

	@:native('hxemvideo_set_loop')
	static function set_loop(id:Int, value:Int):Void;

	@:native('hxemvideo_get_autoplay')
	static function get_autoplay(id:Int):Int;

	@:native('hxemvideo_set_autoplay')
	static function set_autoplay(id:Int, value:Int):Void;

	@:native('hxemvideo_get_preload')
	static function get_preload(id:Int):Int;

	@:native('hxemvideo_set_preload')
	static function set_preload(id:Int, preload:Int):Void;

	@:native('hxemvideo_get_cross_origin')
	static function get_cross_origin(id:Int, buffer:Null<cpp.RawPointer<cpp.Char>>, size:Int):Int;

	@:native('hxemvideo_set_cross_origin')
	static function set_cross_origin(id:Int, value:Null<cpp.ConstCharStar>):Void;

	@:native('hxemvideo_get_total_video_frames')
	static function get_total_video_frames(id:Int):Int;

	@:native('hxemvideo_get_dropped_video_frames')
	static function get_dropped_video_frames(id:Int):Int;

	@:native('hxemvideo_read_frame')
	static function read_frame(id:Int, pixels:cpp.RawPointer<cpp.UInt8>, width:Int, height:Int):Int;

	@:native('hxemvideo_has_webgpu')
	static function has_webgpu():Int;

	@:native('hxemvideo_copy_frame_webgpu')
	static function copy_frame_webgpu(id:Int, texture:Float, width:Int, height:Int):Int;
}
