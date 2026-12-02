# hxemvideo

Video playback for OpenFL and HaxeFlixel on Emscripten. Videos play in a hidden `<video>` element, using the browser's decoder, and each new frame goes into the video's texture. Under WebGPU the frame is copied on the GPU; otherwise it is read back to the CPU.

- `hxemvideo.openfl.Video`, `hxemvideo.flixel.FlxVideo` and `hxemvideo.flixel.FlxVideoSprite` play videos.
- `hxvlc.*`, `hxcodec.*`, `vlc.*`, `VideoHandler` and `VideoSprite` are kept, so code written for hxvlc or hxCodec runs unchanged. Use hxemvideo instead of hxvlc on the web, not alongside it.

Needs ShadowEngineTeam's lime and OpenFL (bgfx). Based on [hxvlc](https://github.com/MAJigsaw77/hxvlc) by Mihai Alexandru (MAJigsaw77), see `LICENSE-hxvlc`.
