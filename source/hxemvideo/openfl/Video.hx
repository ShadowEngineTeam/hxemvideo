package hxemvideo.openfl;

#if openfl
import haxe.Int64;
import haxe.io.Bytes;
import haxe.io.BytesData;

import hxemvideo.impl.Instance;
import hxemvideo.impl.Media;
import hxemvideo.impl.Stats;
import hxemvideo.impl.TrackDescription;
import hxemvideo.openfl.Location;

import lime.app.Event;
import lime.utils.UInt8Array;

import openfl.Lib;
import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.events.Event as OpenFLEvent;
import openfl.utils.Assets;

import sys.FileSystem;

using StringTools;

/**
 * This class is a video player that uses the browser's video decoder on the web, where LibVLC does not run.
 * It plays the media in a hidden `<video>` element and copies every new frame into its `BitmapData`.
 */
@:access(openfl.display3D.textures.TextureBase)
@:access(openfl.display.BitmapData)
@:cppFileCode("
#include <emscripten.h>

EM_JS_DEPS(hxemvideo, \"$UTF8ToString,$WebGPU\");

EM_JS(int, hxemvideo_create, (), {
	var videos = Module.hxemvideoVideos || (Module.hxemvideoVideos = [null]);
	var video = document.createElement(\"video\");
	video.playsInline = true;
	video.preload = \"auto\";
	var entry = { video: video, events: [], url: null, frame: false, canvas: null, context: null, started: false, stopped: false, copying: false, ready: null, spare: null };
	var push = function(code) { entry.events.push(code); };
	video.addEventListener(\"loadstart\", function() { push(1); });
	video.addEventListener(\"playing\", function() { push(2); });
	video.addEventListener(\"pause\", function() { if (!video.ended && !entry.stopping) push(4); });
	video.addEventListener(\"ended\", function() { push(5); });
	video.addEventListener(\"error\", function() { push(6); });
	video.addEventListener(\"durationchange\", function() { push(7); });
	video.addEventListener(\"timeupdate\", function() { push(8); });
	video.addEventListener(\"loadedmetadata\", function() { push(9); });
	if (video.requestVideoFrameCallback)
	{
		var onFrame = function() { entry.frame = true; video.requestVideoFrameCallback(onFrame); };
		video.requestVideoFrameCallback(onFrame);
	}
	videos.push(entry);
	return videos.length - 1;
});

EM_JS(void, hxemvideo_set_source, (int id, const char *url, const char *path, const unsigned char *data, int length), {
	var entry = Module.hxemvideoVideos[id];
	if (entry.url) URL.revokeObjectURL(entry.url);
	entry.url = null;
	if (url)
	{
		entry.video.src = UTF8ToString(url);
	}
	else
	{
		var bytes = path ? FS.readFile(UTF8ToString(path)) : HEAPU8.slice(data, data + length);
		entry.url = URL.createObjectURL(new Blob([bytes]));
		entry.video.src = entry.url;
	}
	entry.video.load();
});

EM_JS(int, hxemvideo_event, (int id), {
	var entry = Module.hxemvideoVideos[id];
	return entry.events.length > 0 ? entry.events.shift() : 0;
});

EM_JS(int, hxemvideo_width, (int id), { return Module.hxemvideoVideos[id].video.videoWidth; });
EM_JS(int, hxemvideo_height, (int id), { return Module.hxemvideoVideos[id].video.videoHeight; });
EM_JS(int, hxemvideo_gpu, (), { return Module.preinitializedWebGPUDevice ? 1 : 0; });

EM_JS(int, hxemvideo_frame, (int id, unsigned char *pixels, int width, int height), {
	var entry = Module.hxemvideoVideos[id];
	var video = entry.video;
	if (!entry.started) return 0;
	if (video.readyState < 2) return 0;
	var size = width * height * 4;
	var copied = 0;
	if (entry.ready)
	{
		if (entry.ready.length == size)
		{
			HEAPU8.set(entry.ready, pixels);
			copied = 1;
		}
		entry.spare = entry.ready;
		entry.ready = null;
	}
	if (video.requestVideoFrameCallback)
	{
		if (!entry.frame) return copied;
		entry.frame = false;
	}
	if (entry.async === undefined) entry.async = typeof VideoFrame != \"undefined\" && typeof createImageBitmap != \"undefined\";
	if (entry.async)
	{
		if (entry.copying)
		{
			entry.frame = true;
			return copied;
		}
		entry.copying = true;
		createImageBitmap(video, { resizeWidth: width, resizeHeight: height }).then(function(bitmap) {
			var frame = new VideoFrame(bitmap, { timestamp: 0 });
			bitmap.close();
			var buffer = entry.spare && entry.spare.length == size ? entry.spare : new Uint8Array(size);
			entry.spare = null;
			return frame.copyTo(buffer, { format: \"RGBA\" }).then(function() {
				frame.close();
				entry.ready = buffer;
			}, function(error) {
				frame.close();
				throw error;
			});
		}).catch(function() {
			entry.async = false;
			entry.frame = true;
		}).finally(function() {
			entry.copying = false;
		});
		return copied;
	}
	if (!entry.canvas || entry.canvas.width != width || entry.canvas.height != height)
	{
		entry.canvas = new OffscreenCanvas(width, height);
		entry.context = entry.canvas.getContext(\"2d\", { willReadFrequently: true });
	}
	entry.context.drawImage(video, 0, 0, width, height);
	HEAPU8.set(entry.context.getImageData(0, 0, width, height).data, pixels);
	return 1;
});

EM_JS(int, hxemvideo_frame_gpu, (int id, double texture, int width, int height), {
	var entry = Module.hxemvideoVideos[id];
	var video = entry.video;
	var device = Module.preinitializedWebGPUDevice;
	if (!texture || !device || entry.gpu === false || video.videoWidth != width || video.videoHeight != height) return -1;
	if (!entry.started || video.readyState < 2) return 0;
	if (video.requestVideoFrameCallback)
	{
		if (!entry.frame) return 0;
		entry.frame = false;
	}
	device.pushErrorScope(\"validation\");
	try
	{
		device.queue.copyExternalImageToTexture({ source: video }, { texture: WebGPU.getJsObject(texture) }, [width, height]);
	}
	catch (error)
	{
		entry.gpu = false;
	}
	device.popErrorScope().then(function(error) {
		if (error)
		{
			entry.gpu = false;
			entry.frame = true;
		}
	});
	if (entry.gpu === false)
	{
		entry.frame = true;
		return -1;
	}
	return 1;
});

EM_JS(void, hxemvideo_play, (int id), {
	var entry = Module.hxemvideoVideos[id];
	entry.stopping = false;
	entry.started = true;
	entry.stopped = false;
	entry.frame = true;
	var promise = entry.video.play();
	if (promise) promise.catch(function(error) { if (error.name != \"AbortError\") entry.events.push(6); });
});

EM_JS(void, hxemvideo_pause, (int id), { Module.hxemvideoVideos[id].video.pause(); });

EM_JS(void, hxemvideo_resume, (int id), {
	var entry = Module.hxemvideoVideos[id];
	if (!entry.started || entry.stopped || entry.video.ended || !entry.video.paused) return;
	entry.stopping = false;
	var promise = entry.video.play();
	if (promise) promise.catch(function(error) { if (error.name != \"AbortError\") entry.events.push(6); });
});

EM_JS(void, hxemvideo_stop, (int id), {
	var entry = Module.hxemvideoVideos[id];
	entry.stopping = true;
	entry.stopped = true;
	entry.ready = null;
	entry.video.pause();
	if (entry.video.readyState > 0) entry.video.currentTime = 0;
	entry.events.push(3);
});

EM_JS(double, hxemvideo_get, (int id, int what), {
	var video = Module.hxemvideoVideos[id].video;
	switch (what)
	{
		case 0: return video.currentTime * 1000;
		case 1: return isFinite(video.duration) ? video.duration * 1000 : -1;
		case 2: return video.playbackRate;
		case 3: return !video.paused && !video.ended ? 1 : 0;
		case 4: return isFinite(video.duration) && video.seekable.length > 0 ? 1 : 0;
	}
	return 0;
});

EM_JS(void, hxemvideo_set, (int id, int what, double value), {
	var video = Module.hxemvideoVideos[id].video;
	switch (what)
	{
		case 0: if (video.readyState > 0) video.currentTime = value / 1000; break;
		case 2: video.playbackRate = value; break;
		case 5: video.volume = Math.min(Math.max(value, 0), 1); break;
	}
});

EM_JS(void, hxemvideo_dispose, (int id), {
	var entry = Module.hxemvideoVideos[id];
	entry.video.pause();
	entry.video.removeAttribute(\"src\");
	entry.video.load();
	if (entry.url) URL.revokeObjectURL(entry.url);
	Module.hxemvideoVideos[id] = null;
});
")
@:haxe.warning("-WDeprecated")
class Video extends Bitmap
{
	/**
	 * Caps the height of the frame that is copied to the GPU on the web, `0` keeps the video's own size.
	 * Without WebGPU every frame is read back from the browser's decoder, so a smaller value makes large videos much cheaper.
	 * WebGPU copies frames on the GPU and ignores it.
	 * Set it before loading a media.
	 */
	public static var webMaxHeight:Int = 0;

	/** The media resource locator (MRL). */
	public var mrl(get, never):Null<String>;

	/** Duration of the media in milliseconds. */
	public var duration(get, never):Int64;

	/** Statistics related to the media, which the browser does not provide. */
	public var stats(get, never):Null<Stats>;

	/** Indicates whether the media is currently playing. */
	public var isPlaying(get, never):Bool;

	/** Length of the media in milliseconds. */
	public var length(get, never):Int64;

	/** Current time position in the media in milliseconds. */
	public var time(get, set):Int64;

	/** Current playback position as a percentage (0.0 to 1.0). */
	public var position(get, set):Single;

	/** Playback rate of the media. */
	public var rate(get, set):Single;

	/** Volume of the media, from 0 to 1. */
	public var volume(get, set):Float;

	/** Indicates whether seeking is supported. */
	public var isSeekable(get, never):Bool;

	/** Total number of available video tracks. */
	public var videoTrackCount(get, never):Int;

	/** Selected video track. */
	public var videoTrack(get, set):Int;

	/** Total number of available audio tracks. */
	public var audioTrackCount(get, never):Int;

	/** Selected audio track. */
	public var audioTrack(get, set):Int;

	/** Total number of available subtitle tracks. */
	public var spuTrackCount(get, never):Int;

	/** Selected subtitle track. */
	public var spuTrack(get, set):Int;

	/** Event triggered when the media is opening. */
	public var onOpening(default, null):Event<Void->Void> = new Event<Void->Void>();

	/** Event triggered when playback starts. */
	public var onPlaying(default, null):Event<Void->Void> = new Event<Void->Void>();

	/** Event triggered when playback stops. */
	public var onStopped(default, null):Event<Void->Void> = new Event<Void->Void>();

	/** Event triggered when playback is paused. */
	public var onPaused(default, null):Event<Void->Void> = new Event<Void->Void>();

	/** Event triggered when the end of the media is reached. */
	public var onEndReached(default, null):Event<Void->Void> = new Event<Void->Void>();

	/** Event triggered when an error occurs. */
	public var onEncounteredError(default, null):Event<String->Void> = new Event<String->Void>();

	/** Event triggered when a new elementary stream is added. */
	public var onESAdded(default, null):Event<Int->Int->Void> = new Event<Int->Int->Void>();

	/** Event triggered when an elementary stream is deleted. */
	public var onESDeleted(default, null):Event<Int->Int->Void> = new Event<Int->Int->Void>();

	/** Event triggered when an elementary stream is selected. */
	public var onESSelected(default, null):Event<Int->Int->Void> = new Event<Int->Int->Void>();

	/** Event triggered when the media player is corked. */
	public var onCorked(default, null):Event<Void->Void> = new Event<Void->Void>();

	/** Event triggered when the media player is uncorked. */
	public var onUncorked(default, null):Event<Void->Void> = new Event<Void->Void>();

	/** Event triggered when the time changes. */
	public var onTimeChanged(default, null):Event<Int64->Void> = new Event<Int64->Void>();

	/** Event triggered when the position changes. */
	public var onPositionChanged(default, null):Event<Single->Void> = new Event<Single->Void>();

	/** Event triggered when the length changes. */
	public var onLengthChanged(default, null):Event<Int64->Void> = new Event<Int64->Void>();

	/** Event triggered when the media changes. */
	public var onMediaChanged(default, null):Event<Media->Void> = new Event<Media->Void>();

	/** Event triggered when the media metadata changes. */
	public var onMediaMetaChanged(default, null):Event<Int->Void> = new Event<Int->Void>();

	/** Event triggered when the media is parsed. */
	public var onMediaParsedChanged(default, null):Event<Int->Void> = new Event<Int->Void>();

	/** Event triggered when a media sub-item is added. */
	public var onMediaSubItemAdded(default, null):Event<Media->Void> = new Event<Media->Void>();

	/** Event triggered when the duration of the media changes. */
	public var onMediaDurationChanged(default, null):Event<Int64->Void> = new Event<Int64->Void>();

	/** Event triggered when a media sub-item tree is added. */
	public var onMediaSubItemTreeAdded(default, null):Event<Media->Void> = new Event<Media->Void>();

	/** Event triggered when the format setup is initialized. */
	@:deprecated("onFormatSetup is deprecated, use onVideoFormatSetup instead")
	public var onFormatSetup(default, null):Event<Void->Void> = new Event<Void->Void>();

	/** Event triggered when the video format setup is initialized. */
	public var onVideoFormatSetup(default, null):Event<Void->Void> = new Event<Void->Void>();

	/** Event triggered when the audio format setup is initialized. */
	public var onAudioFormatSetup(default, null):Event<Void->Void> = new Event<Void->Void>();

	@:noCompletion
	private var id:Int;

	@:noCompletion
	private var currentMrl:Null<String>;

	@:noCompletion
	private var pixels:Null<Bytes>;

	@:noCompletion
	private var pixelsArray:Null<UInt8Array>;

	@:noCompletion
	private var currentVolume:Float = 1;

	/**
	 * Initializes a Video object.
	 *
	 * @param instance Unused on the web.
	 * @param smoothing Whether or not the object is smoothed when scaled.
	 */
	public function new(?instance:Instance, smoothing:Bool = true):Void
	{
		super(new BitmapData(1, 1, true, 0x000000), NEVER, smoothing);

		id = untyped __cpp__('hxemvideo_create()');

		Lib.current.stage.addEventListener(OpenFLEvent.ENTER_FRAME, webUpdate);
	}

	/**
	 * Loads a media from the specified location.
	 *
	 * @param location The location of the media file or stream.
	 * @param options Unused on the web.
	 * @return `true` if the media was loaded successfully, `false` otherwise.
	 */
	public function load(location:Location, ?options:Array<String>):Bool
	{
		if (location == null)
			return false;

		if ((location is Bytes))
		{
			final bytes:Bytes = cast(location, Bytes);
			final data:BytesData = bytes.getData();

			untyped __cpp__('hxemvideo_set_source({0}, nullptr, nullptr, (const unsigned char *){1}->GetBase(), {2})', id, data, bytes.length);

			currentMrl = null;

			return true;
		}

		final location:String = cast(location, String);

		if (location.contains('://'))
			untyped __cpp__('hxemvideo_set_source({0}, {1}.utf8_str(), nullptr, nullptr, 0)', id, location);
		else if (FileSystem.exists(location))
			untyped __cpp__('hxemvideo_set_source({0}, nullptr, {1}.utf8_str(), nullptr, 0)', id, location);
		else if (Assets.exists(location))
		{
			final url:String = Assets.getPath(location) ?? location;

			untyped __cpp__('hxemvideo_set_source({0}, {1}.utf8_str(), nullptr, nullptr, 0)', id, url);
		}
		else
			return false;

		currentMrl = location;

		return true;
	}

	/**
	 * Loads a media and gets it ready to play, paused.
	 *
	 * @param location The location of the media file or stream.
	 * @param options Unused on the web.
	 * @return `true` if the media was loaded successfully, `false` otherwise.
	 */
	public function precache(location:Location, ?options:Array<String>):Bool
	{
		return load(location, options);
	}

	/** Sub-items are not available on the web. */
	public function loadFromSubItem(index:Int, ?options:Array<String>):Bool
	{
		return false;
	}

	/** Parsing is not available on the web. */
	public function parseWithOptions(parse_flag:Int, timeout:Int):Bool
	{
		return false;
	}

	/** Parsing is not available on the web. */
	public function parseStop():Void {}

	/** Slaves are not available on the web. */
	public function addSlave(type:Int, location:String, select:Bool):Bool
	{
		return false;
	}

	/** Track descriptions are not available on the web. */
	public function getVideoDescription():Array<TrackDescription>
	{
		return [];
	}

	/** Track descriptions are not available on the web. */
	public function getAudioDescription():Array<TrackDescription>
	{
		return [];
	}

	/** Track descriptions are not available on the web. */
	public function getSpuDescription():Array<TrackDescription>
	{
		return [];
	}

	/**
	 * Starts playback.
	 *
	 * @return `true` if playback started successfully, `false` otherwise.
	 */
	public function play():Bool
	{
		untyped __cpp__('hxemvideo_play({0})', id);

		return true;
	}

	/** Stops playback. */
	public function stop():Void
	{
		untyped __cpp__('hxemvideo_stop({0})', id);
	}

	/** Pauses playback. */
	public function pause():Void
	{
		untyped __cpp__('hxemvideo_pause({0})', id);
	}

	/** Resumes playback. */
	public function resume():Void
	{
		untyped __cpp__('hxemvideo_resume({0})', id);
	}

	/** Toggles the pause state. */
	public function togglePaused():Void
	{
		if (isPlaying)
			pause();
		else
			resume();
	}

	/** Metadata is not available on the web. */
	public function getMeta(e_meta:Int):Null<String>
	{
		return null;
	}

	/** Metadata is not available on the web. */
	public function setMeta(e_meta:Int, value:String):Void {}

	/** Metadata is not available on the web. */
	public function saveMeta():Bool
	{
		return false;
	}

	/** Frees the memory that is used to store the Video object. */
	public function dispose():Void
	{
		Lib.current.stage.removeEventListener(OpenFLEvent.ENTER_FRAME, webUpdate);

		if (id > 0)
		{
			untyped __cpp__('hxemvideo_dispose({0})', id);

			id = 0;
		}

		pixels = null;
		pixelsArray = null;

		bitmapData.dispose();
	}

	@:noCompletion
	private function webUpdate(_:OpenFLEvent):Void
	{
		if (id <= 0)
			return;

		var event:Int = untyped __cpp__('hxemvideo_event({0})', id);

		while (event != 0)
		{
			switch (event)
			{
				case 1:
					onOpening.dispatch();
				case 2:
					onPlaying.dispatch();
				case 3:
					onStopped.dispatch();
				case 4:
					onPaused.dispatch();
				case 5:
					onEndReached.dispatch();
				case 6:
					onEncounteredError.dispatch('The browser could not play the media');
				case 7:
					onLengthChanged.dispatch(length);
					onMediaDurationChanged.dispatch(duration);
				case 8:
					onTimeChanged.dispatch(time);
					onPositionChanged.dispatch(position);
				case 9:
					var frameWidth:Int = untyped __cpp__('hxemvideo_width({0})', id);
					var frameHeight:Int = untyped __cpp__('hxemvideo_height({0})', id);

					if (webMaxHeight > 0 && frameHeight > webMaxHeight && untyped __cpp__('hxemvideo_gpu()') == 0)
					{
						frameWidth = Std.int(frameWidth * webMaxHeight / frameHeight);
						frameHeight = webMaxHeight;
					}

					setupFrame(frameWidth, frameHeight);
			}

			if (id <= 0)
				return;

			event = untyped __cpp__('hxemvideo_event({0})', id);
		}

		if (bitmapData != null && bitmapData.__texture != null && bitmapData.__texture.__context.isBGFX)
		{
			final texture:Float = bitmapData.__texture.__context.bgfx.getInternalTexture(bitmapData.__texture.__textureID);
			final copied:Int = untyped __cpp__('hxemvideo_frame_gpu({0}, {1}, {2}, {3})', id, texture, bitmapData.width, bitmapData.height);

			if (copied >= 0)
			{
				if (copied > 0)
					__setRenderDirty();

				return;
			}
		}

		if (pixels != null && pixelsArray != null && bitmapData != null && bitmapData.__texture != null)
		{
			final copied:Int = untyped __cpp__('hxemvideo_frame({0}, (unsigned char *){1}->GetBase(), {2}, {3})', id, pixels.getData(),
				bitmapData.width, bitmapData.height);

			if (copied != 0)
			{
				cast(bitmapData.__texture, Texture).uploadFromTypedArray(pixelsArray);

				__setRenderDirty();
			}
		}
	}

	@:noCompletion
	private function setupFrame(width:Int, height:Int):Void
	{
		if (width <= 0 || height <= 0 || Lib.current.stage?.context3D == null)
			return;

		if (bitmapData != null && bitmapData.__texture != null && bitmapData.width == width && bitmapData.height == height)
			return;

		if (bitmapData != null)
			bitmapData.dispose();

		bitmapData = new BitmapData(0, 0, true, 0);

		bitmapData.rect.setTo(0, 0, width, height);

		bitmapData.__texture = new Texture(Lib.current.stage.context3D, width, height, RGBA);
		bitmapData.__textureContext = bitmapData.__texture.__textureContext;
		bitmapData.__resize(width, height);
		bitmapData.__isValid = true;

		pixels = Bytes.alloc(width * height * 4);
		pixelsArray = UInt8Array.fromBytes(pixels);

		onVideoFormatSetup.dispatch();

		onFormatSetup.dispatch();
	}

	@:noCompletion
	private override function __enterFrame(_):Void {}

	@:noCompletion
	private function getNumber(what:Int):Float
	{
		return id > 0 ? untyped __cpp__('hxemvideo_get({0}, {1})', id, what) : 0;
	}

	@:noCompletion
	private function setNumber(what:Int, value:Float):Void
	{
		if (id > 0)
			untyped __cpp__('hxemvideo_set({0}, {1}, {2})', id, what, value);
	}

	@:noCompletion
	private function get_mrl():Null<String>
	{
		return currentMrl;
	}

	@:noCompletion
	private function get_stats():Null<Stats>
	{
		return null;
	}

	@:noCompletion
	private function get_duration():Int64
	{
		return Int64.fromFloat(Math.max(getNumber(1), -1));
	}

	@:noCompletion
	private function get_isPlaying():Bool
	{
		return getNumber(3) != 0;
	}

	@:noCompletion
	private function get_length():Int64
	{
		return Int64.fromFloat(Math.max(getNumber(1), -1));
	}

	@:noCompletion
	private function get_time():Int64
	{
		return Int64.fromFloat(getNumber(0));
	}

	@:noCompletion
	private function set_time(value:Int64):Int64
	{
		setNumber(0, Int64.toInt(value));

		return value;
	}

	@:noCompletion
	private function get_position():Single
	{
		final length:Float = getNumber(1);

		return length > 0 ? getNumber(0) / length : 0;
	}

	@:noCompletion
	private function set_position(value:Single):Single
	{
		final length:Float = getNumber(1);

		if (length > 0)
			setNumber(0, value * length);

		return value;
	}

	@:noCompletion
	private function get_rate():Single
	{
		return getNumber(2);
	}

	@:noCompletion
	private function set_rate(value:Single):Single
	{
		setNumber(2, value);

		return value;
	}

	@:noCompletion
	private function get_volume():Float
	{
		return currentVolume;
	}

	@:noCompletion
	private function set_volume(value:Float):Float
	{
		setNumber(5, value);

		return currentVolume = value;
	}

	@:noCompletion
	private function get_isSeekable():Bool
	{
		return getNumber(4) != 0;
	}

	@:noCompletion
	private function get_videoTrackCount():Int
	{
		return 1;
	}

	@:noCompletion
	private function get_videoTrack():Int
	{
		return 0;
	}

	@:noCompletion
	private function set_videoTrack(value:Int):Int
	{
		return value;
	}

	@:noCompletion
	private function get_audioTrackCount():Int
	{
		return 1;
	}

	@:noCompletion
	private function get_audioTrack():Int
	{
		return 0;
	}

	@:noCompletion
	private function set_audioTrack(value:Int):Int
	{
		return value;
	}

	@:noCompletion
	private function get_spuTrackCount():Int
	{
		return 0;
	}

	@:noCompletion
	private function get_spuTrack():Int
	{
		return -1;
	}

	@:noCompletion
	private function set_spuTrack(value:Int):Int
	{
		return value;
	}
}
#end
