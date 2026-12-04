#include <emscripten.h>

#include "hxemvideo.h"

EM_JS_DEPS(hxemvideo, "$UTF8ToString,$stringToUTF8,$lengthBytesUTF8,$WebGPU");

EM_JS(int, hxemvideo_create, (void), {
	var videos = Module.hxemvideoVideos || (Module.hxemvideoVideos = [null]);
	var video = document.createElement("video");
	video.playsInline = true;
	video.preload = "auto";
	var entry = { video: video, events: [], url: null, frame: false, canvas: null, context: null, started: false, stopped: false, stopping: false, copying: false, ready: null, spare: null };
	var names = ["abort", "canplay", "canplaythrough", "durationchange", "emptied", "ended", "error", "loadeddata", "loadedmetadata", "loadstart", "pause", "play", "playing", "progress", "ratechange", "resize", "seeked", "seeking", "stalled", "suspend", "timeupdate", "volumechange", "waiting"];
	names.forEach(function(name, index) {
		var code = index + 1;
		video.addEventListener(name, function() {
			if (name == "pause" && (video.ended || entry.stopping)) return;
			entry.events.push(code);
		});
	});
	if (video.requestVideoFrameCallback)
	{
		var onFrame = function() { entry.frame = true; video.requestVideoFrameCallback(onFrame); };
		video.requestVideoFrameCallback(onFrame);
	}
	entry.string = function(value, buffer, size) {
		if (value == null) return -1;
		if (buffer && size > 0) stringToUTF8(value, buffer, size);
		return lengthBytesUTF8(value);
	};
	entry.start = function() {
		var promise = video.play();
		if (promise) promise.catch(function(error) { if (error.name != "AbortError") entry.events.push(25); });
	};
	for (var i = 1; i < videos.length; i++)
	{
		if (!videos[i])
		{
			videos[i] = entry;
			return i;
		}
	}
	videos.push(entry);
	return videos.length - 1;
});

EM_JS(void, hxemvideo_dispose, (int id), {
	var entry = Module.hxemvideoVideos[id];
	entry.video.pause();
	entry.video.removeAttribute("src");
	entry.video.load();
	if (entry.url) URL.revokeObjectURL(entry.url);
	Module.hxemvideoVideos[id] = null;
});

EM_JS(void, hxemvideo_set_src_url, (int id, const char *url), {
	var entry = Module.hxemvideoVideos[id];
	if (entry.url) URL.revokeObjectURL(entry.url);
	entry.url = null;
	entry.video.src = UTF8ToString(url);
	entry.video.load();
});

EM_JS(void, hxemvideo_set_src_file, (int id, const char *path), {
	var entry = Module.hxemvideoVideos[id];
	if (entry.url) URL.revokeObjectURL(entry.url);
	entry.url = URL.createObjectURL(new Blob([FS.readFile(UTF8ToString(path))]));
	entry.video.src = entry.url;
	entry.video.load();
});

EM_JS(void, hxemvideo_set_src_memory, (int id, const unsigned char *data, size_t length), {
	var entry = Module.hxemvideoVideos[id];
	if (entry.url) URL.revokeObjectURL(entry.url);
	entry.url = URL.createObjectURL(new Blob([HEAPU8.slice(data, data + length)]));
	entry.video.src = entry.url;
	entry.video.load();
});

EM_JS(int, hxemvideo_get_current_src, (int id, char *buffer, int size), {
	var entry = Module.hxemvideoVideos[id];
	return entry.string(entry.video.currentSrc || null, buffer, size);
});

EM_JS(void, hxemvideo_load, (int id), { Module.hxemvideoVideos[id].video.load(); });

EM_JS(void, hxemvideo_play, (int id), {
	var entry = Module.hxemvideoVideos[id];
	entry.stopping = false;
	entry.started = true;
	entry.stopped = false;
	entry.frame = true;
	entry.start();
});

EM_JS(void, hxemvideo_pause, (int id), { Module.hxemvideoVideos[id].video.pause(); });

EM_JS(void, hxemvideo_resume, (int id), {
	var entry = Module.hxemvideoVideos[id];
	if (!entry.started || entry.stopped || entry.video.ended || !entry.video.paused) return;
	entry.stopping = false;
	entry.start();
});

EM_JS(void, hxemvideo_stop, (int id), {
	var entry = Module.hxemvideoVideos[id];
	entry.stopping = true;
	entry.stopped = true;
	entry.ready = null;
	entry.video.pause();
	if (entry.video.readyState > 0) entry.video.currentTime = 0;
	entry.events.push(24);
});

EM_JS(void, hxemvideo_fast_seek, (int id, double time), {
	var video = Module.hxemvideoVideos[id].video;
	if (video.readyState == 0) return;
	if (video.fastSeek) video.fastSeek(time);
	else video.currentTime = time;
});

EM_JS(int, hxemvideo_can_play_type, (const char *type), {
	var result = document.createElement("video").canPlayType(UTF8ToString(type));
	return result == "probably" ? 2 : result == "maybe" ? 1 : 0;
});

EM_JS(int, hxemvideo_poll_event, (int id), {
	var entry = Module.hxemvideoVideos[id];
	return entry.events.length > 0 ? entry.events.shift() : 0;
});

EM_JS(int, hxemvideo_get_ready_state, (int id), { return Module.hxemvideoVideos[id].video.readyState; });
EM_JS(int, hxemvideo_get_network_state, (int id), { return Module.hxemvideoVideos[id].video.networkState; });
EM_JS(int, hxemvideo_get_paused, (int id), { return Module.hxemvideoVideos[id].video.paused ? 1 : 0; });
EM_JS(int, hxemvideo_get_ended, (int id), { return Module.hxemvideoVideos[id].video.ended ? 1 : 0; });
EM_JS(int, hxemvideo_get_seeking, (int id), { return Module.hxemvideoVideos[id].video.seeking ? 1 : 0; });
EM_JS(int, hxemvideo_get_video_width, (int id), { return Module.hxemvideoVideos[id].video.videoWidth; });
EM_JS(int, hxemvideo_get_video_height, (int id), { return Module.hxemvideoVideos[id].video.videoHeight; });

EM_JS(int, hxemvideo_get_error_code, (int id), {
	var error = Module.hxemvideoVideos[id].video.error;
	return error ? error.code : 0;
});

EM_JS(int, hxemvideo_get_error_message, (int id, char *buffer, int size), {
	var entry = Module.hxemvideoVideos[id];
	var error = entry.video.error;
	return entry.string(error ? error.message : null, buffer, size);
});

EM_JS(double, hxemvideo_get_current_time, (int id), { return Module.hxemvideoVideos[id].video.currentTime; });

EM_JS(void, hxemvideo_set_current_time, (int id, double time), {
	var video = Module.hxemvideoVideos[id].video;
	if (video.readyState > 0) video.currentTime = time;
});

EM_JS(double, hxemvideo_get_duration, (int id), { return Module.hxemvideoVideos[id].video.duration; });

EM_JS(int, hxemvideo_get_ranges_length, (int id, int ranges), {
	var video = Module.hxemvideoVideos[id].video;
	return [video.buffered, video.seekable, video.played][ranges].length;
});

EM_JS(double, hxemvideo_get_ranges_start, (int id, int ranges, int index), {
	var video = Module.hxemvideoVideos[id].video;
	var list = [video.buffered, video.seekable, video.played][ranges];
	return index >= 0 && index < list.length ? list.start(index) : NaN;
});

EM_JS(double, hxemvideo_get_ranges_end, (int id, int ranges, int index), {
	var video = Module.hxemvideoVideos[id].video;
	var list = [video.buffered, video.seekable, video.played][ranges];
	return index >= 0 && index < list.length ? list.end(index) : NaN;
});

EM_JS(double, hxemvideo_get_playback_rate, (int id), { return Module.hxemvideoVideos[id].video.playbackRate; });
EM_JS(void, hxemvideo_set_playback_rate, (int id, double rate), { Module.hxemvideoVideos[id].video.playbackRate = rate; });
EM_JS(double, hxemvideo_get_default_playback_rate, (int id), { return Module.hxemvideoVideos[id].video.defaultPlaybackRate; });
EM_JS(void, hxemvideo_set_default_playback_rate, (int id, double rate), { Module.hxemvideoVideos[id].video.defaultPlaybackRate = rate; });
EM_JS(int, hxemvideo_get_preserves_pitch, (int id), { return Module.hxemvideoVideos[id].video.preservesPitch === false ? 0 : 1; });
EM_JS(void, hxemvideo_set_preserves_pitch, (int id, int value), { Module.hxemvideoVideos[id].video.preservesPitch = value != 0; });
EM_JS(double, hxemvideo_get_volume, (int id), { return Module.hxemvideoVideos[id].video.volume; });
EM_JS(void, hxemvideo_set_volume, (int id, double volume), { Module.hxemvideoVideos[id].video.volume = Math.min(Math.max(volume, 0), 1); });
EM_JS(int, hxemvideo_get_muted, (int id), { return Module.hxemvideoVideos[id].video.muted ? 1 : 0; });
EM_JS(void, hxemvideo_set_muted, (int id, int value), { Module.hxemvideoVideos[id].video.muted = value != 0; });
EM_JS(int, hxemvideo_get_default_muted, (int id), { return Module.hxemvideoVideos[id].video.defaultMuted ? 1 : 0; });
EM_JS(void, hxemvideo_set_default_muted, (int id, int value), { Module.hxemvideoVideos[id].video.defaultMuted = value != 0; });
EM_JS(int, hxemvideo_get_loop, (int id), { return Module.hxemvideoVideos[id].video.loop ? 1 : 0; });
EM_JS(void, hxemvideo_set_loop, (int id, int value), { Module.hxemvideoVideos[id].video.loop = value != 0; });
EM_JS(int, hxemvideo_get_autoplay, (int id), { return Module.hxemvideoVideos[id].video.autoplay ? 1 : 0; });
EM_JS(void, hxemvideo_set_autoplay, (int id, int value), { Module.hxemvideoVideos[id].video.autoplay = value != 0; });

EM_JS(int, hxemvideo_get_preload, (int id), {
	var preload = Module.hxemvideoVideos[id].video.preload;
	return preload == "none" ? 0 : preload == "metadata" ? 1 : 2;
});

EM_JS(void, hxemvideo_set_preload, (int id, int preload), {
	Module.hxemvideoVideos[id].video.preload = ["none", "metadata", "auto"][preload] || "auto";
});

EM_JS(int, hxemvideo_get_cross_origin, (int id, char *buffer, int size), {
	var entry = Module.hxemvideoVideos[id];
	return entry.string(entry.video.crossOrigin, buffer, size);
});

EM_JS(void, hxemvideo_set_cross_origin, (int id, const char *value), {
	Module.hxemvideoVideos[id].video.crossOrigin = value ? UTF8ToString(value) : null;
});

EM_JS(int, hxemvideo_get_total_video_frames, (int id), {
	var video = Module.hxemvideoVideos[id].video;
	return video.getVideoPlaybackQuality ? video.getVideoPlaybackQuality().totalVideoFrames : 0;
});

EM_JS(int, hxemvideo_get_dropped_video_frames, (int id), {
	var video = Module.hxemvideoVideos[id].video;
	return video.getVideoPlaybackQuality ? video.getVideoPlaybackQuality().droppedVideoFrames : 0;
});

EM_JS(int, hxemvideo_read_frame, (int id, unsigned char *pixels, int width, int height), {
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
	if (entry.async === undefined) entry.async = typeof VideoFrame != "undefined" && typeof createImageBitmap != "undefined";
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
			return frame.copyTo(buffer, { format: "RGBA" }).then(function() {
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
		entry.context = entry.canvas.getContext("2d", { willReadFrequently: true });
	}
	entry.context.drawImage(video, 0, 0, width, height);
	HEAPU8.set(entry.context.getImageData(0, 0, width, height).data, pixels);
	return 1;
});

EM_JS(int, hxemvideo_has_webgpu, (void), { return Module.preinitializedWebGPUDevice ? 1 : 0; });

EM_JS(int, hxemvideo_copy_frame_webgpu, (int id, double texture, int width, int height), {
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
	device.pushErrorScope("validation");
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

void hxemvideo_link(void)
{
}
