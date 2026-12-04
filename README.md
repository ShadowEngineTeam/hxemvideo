# hxemvideo

A Video playback for OpenFL and HaxeFlixel on Emscripten.

## C API

The player is built on a C API over the browser's `HTMLVideoElement`, in `project/include/hxemvideo.h`, which
C or C++ code can use directly. Haxe code reaches it through `hxemvideo.HxEmVideo`, whose functions and constants
drop the `hxemvideo_` and `HXEMVIDEO_` prefixes (`hxemvideo_set_src_url` is `HxEmVideo.set_src_url`).

It covers sources (URL, Emscripten file, memory), playback, every media element event, ready and network state,
errors, times and time ranges (buffered, seekable, played), playback rate, pitch, volume, mute, loop, autoplay,
preload, CORS, playback quality, `canPlayType`, and copying frames to memory or straight to a WebGPU texture.

```haxe
import hxemvideo.HxEmVideo;

final id:Int = HxEmVideo.create();
HxEmVideo.set_src_url(id, 'assets/videos/intro.mp4');
HxEmVideo.set_volume(id, 0.5);
HxEmVideo.play(id);

var event:Int;
while ((event = HxEmVideo.poll_event(id)) != HxEmVideo.EVENT_NONE)
	if (event == HxEmVideo.EVENT_ENDED)
		HxEmVideo.dispose(id);
```
