package;

import hxemvideo.HxEmVideo;
import openfl.display.Sprite;
import openfl.events.Event;

/**
 * Plays a video through the C API without drawing it, and traces its events and state.
 */
class Main extends Sprite
{
	static final EVENTS:Array<String> = [
		'none', 'abort', 'canplay', 'canplaythrough', 'durationchange', 'emptied', 'ended', 'error', 'loadeddata', 'loadedmetadata', 'loadstart',
		'pause', 'play', 'playing', 'progress', 'ratechange', 'resize', 'seeked', 'seeking', 'stalled', 'suspend', 'timeupdate', 'volumechange',
		'waiting', 'stopped', 'play rejected'
	];

	var id:Int;

	public function new():Void
	{
		super();

		trace('Can play H.264: ' + HxEmVideo.can_play_type('video/mp4; codecs="avc1.42E01E"'));
		trace('Can play VP9: ' + HxEmVideo.can_play_type('video/webm; codecs="vp9"'));

		id = HxEmVideo.create();
		HxEmVideo.set_volume(id, 0.5);
		HxEmVideo.set_src_url(id, 'assets/video.mp4');
		HxEmVideo.play(id);

		addEventListener(Event.ENTER_FRAME, update);
	}

	function update(_):Void
	{
		var event:Int;

		while ((event = HxEmVideo.poll_event(id)) != HxEmVideo.EVENT_NONE)
		{
			switch (event)
			{
				case HxEmVideo.EVENT_TIMEUPDATE:
					continue;
				case HxEmVideo.EVENT_LOADEDMETADATA:
					trace('${HxEmVideo.get_video_width(id)}x${HxEmVideo.get_video_height(id)}, ${HxEmVideo.get_duration(id)} seconds');
				case HxEmVideo.EVENT_ENDED:
					trace('Ended at ${HxEmVideo.get_current_time(id)}, ${HxEmVideo.get_dropped_video_frames(id)} of ${HxEmVideo.get_total_video_frames(id)} frames dropped');
					HxEmVideo.dispose(id);
					removeEventListener(Event.ENTER_FRAME, update);
					return;
				default:
			}

			trace(EVENTS[event]);
		}
	}
}
