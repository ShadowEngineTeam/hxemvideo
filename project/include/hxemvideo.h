#ifndef HXEMVIDEO_H
#define HXEMVIDEO_H

/*
 * hxemvideo: a C API over the browser's HTMLVideoElement for Emscripten builds.
 *
 * Every video is a hidden <video> element named by an id above 0. Its events are queued and read with
 * hxemvideo_poll_event, and its frames are copied into memory (hxemvideo_read_frame) or a WebGPU texture
 * (hxemvideo_copy_frame_webgpu). Strings come back through a caller's buffer: the functions that fill one return
 * the length the whole string needs in bytes, without the terminator, or -1 when there is no string.
 */

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

/* Events, as hxemvideo_poll_event returns them. Each matches the media element event of the same name. */
#define HXEMVIDEO_EVENT_NONE 0
#define HXEMVIDEO_EVENT_ABORT 1
#define HXEMVIDEO_EVENT_CANPLAY 2
#define HXEMVIDEO_EVENT_CANPLAYTHROUGH 3
#define HXEMVIDEO_EVENT_DURATIONCHANGE 4
#define HXEMVIDEO_EVENT_EMPTIED 5
#define HXEMVIDEO_EVENT_ENDED 6
#define HXEMVIDEO_EVENT_ERROR 7
#define HXEMVIDEO_EVENT_LOADEDDATA 8
#define HXEMVIDEO_EVENT_LOADEDMETADATA 9
#define HXEMVIDEO_EVENT_LOADSTART 10
/* Not sent for hxemvideo_stop or when the media ends. */
#define HXEMVIDEO_EVENT_PAUSE 11
#define HXEMVIDEO_EVENT_PLAY 12
#define HXEMVIDEO_EVENT_PLAYING 13
#define HXEMVIDEO_EVENT_PROGRESS 14
#define HXEMVIDEO_EVENT_RATECHANGE 15
#define HXEMVIDEO_EVENT_RESIZE 16
#define HXEMVIDEO_EVENT_SEEKED 17
#define HXEMVIDEO_EVENT_SEEKING 18
#define HXEMVIDEO_EVENT_STALLED 19
#define HXEMVIDEO_EVENT_SUSPEND 20
#define HXEMVIDEO_EVENT_TIMEUPDATE 21
#define HXEMVIDEO_EVENT_VOLUMECHANGE 22
#define HXEMVIDEO_EVENT_WAITING 23
/* Sent by hxemvideo_stop. */
#define HXEMVIDEO_EVENT_STOPPED 24
/* play() was refused, by the autoplay policy or a source that can not play. */
#define HXEMVIDEO_EVENT_PLAY_REJECTED 25

/* readyState */
#define HXEMVIDEO_HAVE_NOTHING 0
#define HXEMVIDEO_HAVE_METADATA 1
#define HXEMVIDEO_HAVE_CURRENT_DATA 2
#define HXEMVIDEO_HAVE_FUTURE_DATA 3
#define HXEMVIDEO_HAVE_ENOUGH_DATA 4

/* networkState */
#define HXEMVIDEO_NETWORK_EMPTY 0
#define HXEMVIDEO_NETWORK_IDLE 1
#define HXEMVIDEO_NETWORK_LOADING 2
#define HXEMVIDEO_NETWORK_NO_SOURCE 3

/* MediaError codes, 0 when there is no error. */
#define HXEMVIDEO_MEDIA_ERR_NONE 0
#define HXEMVIDEO_MEDIA_ERR_ABORTED 1
#define HXEMVIDEO_MEDIA_ERR_NETWORK 2
#define HXEMVIDEO_MEDIA_ERR_DECODE 3
#define HXEMVIDEO_MEDIA_ERR_SRC_NOT_SUPPORTED 4

/* preload */
#define HXEMVIDEO_PRELOAD_NONE 0
#define HXEMVIDEO_PRELOAD_METADATA 1
#define HXEMVIDEO_PRELOAD_AUTO 2

/* canPlayType */
#define HXEMVIDEO_CAN_PLAY_NO 0
#define HXEMVIDEO_CAN_PLAY_MAYBE 1
#define HXEMVIDEO_CAN_PLAY_PROBABLY 2

/* Time ranges */
#define HXEMVIDEO_RANGES_BUFFERED 0
#define HXEMVIDEO_RANGES_SEEKABLE 1
#define HXEMVIDEO_RANGES_PLAYED 2

/* Lifetime */
int hxemvideo_create(void);
void hxemvideo_dispose(int id);

/* Sources. Each replaces the last one and starts loading it. */
void hxemvideo_set_src_url(int id, const char *url);
/* A file in the Emscripten file system. */
void hxemvideo_set_src_file(int id, const char *path);
/* Media in memory, copied before the call returns. */
void hxemvideo_set_src_memory(int id, const unsigned char *data, size_t length);
int hxemvideo_get_current_src(int id, char *buffer, int size);
void hxemvideo_load(int id);

/* Playback */
void hxemvideo_play(int id);
void hxemvideo_pause(int id);
/* Plays again after hxemvideo_pause; does nothing when the video was stopped, has ended or never played. */
void hxemvideo_resume(int id);
/* Pauses, rewinds and sends HXEMVIDEO_EVENT_STOPPED. Frames stop until hxemvideo_play. */
void hxemvideo_stop(int id);
/* Seeks to a time in seconds, to the nearest keyframe where the browser can. */
void hxemvideo_fast_seek(int id, double time);
/* One of HXEMVIDEO_CAN_PLAY_*, for a MIME type such as "video/mp4; codecs=avc1.42E01E". */
int hxemvideo_can_play_type(const char *type);

/* Events */
int hxemvideo_poll_event(int id);

/* State */
int hxemvideo_get_ready_state(int id);
int hxemvideo_get_network_state(int id);
int hxemvideo_get_paused(int id);
int hxemvideo_get_ended(int id);
int hxemvideo_get_seeking(int id);
int hxemvideo_get_video_width(int id);
int hxemvideo_get_video_height(int id);
int hxemvideo_get_error_code(int id);
int hxemvideo_get_error_message(int id, char *buffer, int size);

/* Times in seconds. The duration is NaN before metadata and Infinity for streams. */
double hxemvideo_get_current_time(int id);
void hxemvideo_set_current_time(int id, double time);
double hxemvideo_get_duration(int id);
int hxemvideo_get_ranges_length(int id, int ranges);
double hxemvideo_get_ranges_start(int id, int ranges, int index);
double hxemvideo_get_ranges_end(int id, int ranges, int index);

/* Settings */
double hxemvideo_get_playback_rate(int id);
void hxemvideo_set_playback_rate(int id, double rate);
double hxemvideo_get_default_playback_rate(int id);
void hxemvideo_set_default_playback_rate(int id, double rate);
int hxemvideo_get_preserves_pitch(int id);
void hxemvideo_set_preserves_pitch(int id, int value);
double hxemvideo_get_volume(int id);
/* Clamped to 0 to 1. */
void hxemvideo_set_volume(int id, double volume);
int hxemvideo_get_muted(int id);
void hxemvideo_set_muted(int id, int value);
int hxemvideo_get_default_muted(int id);
void hxemvideo_set_default_muted(int id, int value);
int hxemvideo_get_loop(int id);
void hxemvideo_set_loop(int id, int value);
int hxemvideo_get_autoplay(int id);
void hxemvideo_set_autoplay(int id, int value);
int hxemvideo_get_preload(int id);
void hxemvideo_set_preload(int id, int preload);
/* null for none, else "anonymous" or "use-credentials". */
int hxemvideo_get_cross_origin(int id, char *buffer, int size);
void hxemvideo_set_cross_origin(int id, const char *value);

/* Playback quality */
int hxemvideo_get_total_video_frames(int id);
int hxemvideo_get_dropped_video_frames(int id);

/*
 * Copies the newest frame, scaled to width by height, into pixels as RGBA (width * height * 4 bytes).
 * Returns 1 when pixels changed, 0 when there is no new frame. Frames can arrive a call late.
 */
int hxemvideo_read_frame(int id, unsigned char *pixels, int width, int height);

/* 1 when the page has a WebGPU device (Module.preinitializedWebGPUDevice). */
int hxemvideo_has_webgpu(void);

/*
 * Copies the newest frame into a WebGPU texture of the video's own size, its handle as Emscripten's WebGPU
 * bindings give it. Returns 1 when copied, 0 when there is no new frame, -1 when the copy can not be done
 * (no device, another size, or the browser refused it); use hxemvideo_read_frame then.
 */
int hxemvideo_copy_frame_webgpu(int id, double texture, int width, int height);

/*
 * EM_JS functions are imports, so a call to one never pulls hxemvideo.cpp out of a static library.
 * This reference does, for every file that includes the header.
 */
void hxemvideo_link(void);
__attribute__((used)) static void (*const hxemvideo_link_ref)(void) = hxemvideo_link;

#ifdef __cplusplus
}
#endif

#endif
