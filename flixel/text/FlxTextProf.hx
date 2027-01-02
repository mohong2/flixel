package flixel.text;

#if lime
import lime.system.System as LimeSystem;
#end

#if SEIUN_PROF
/**
 * Per-stage timers for `FlxText` rebuilds.
 *
 * Compiled in only when the app is built with `-D SEIUN_PROF`; a normal (player) build contains
 * neither this class nor the `FlxText` call sites, so it pays nothing for the timers. In a
 * profiler build they are still off by default: turning `on` on costs four clock reads per
 * rebuild, which is nothing next to the rebuild itself, so the numbers stay honest;
 * `TextBenchState` (`SEIUN_TEXT_BENCH=1`) drives a fixed set of texts through it and reports
 * percentiles, so a change to the text pipeline can be checked against a recorded baseline
 * instead of by feel.
 *
 * Timers are millisecond floats, monotonic while the process runs.
 */
class FlxTextProf
{
	/** Whether `regenGraphic()` should record anything. */
	public static var on:Bool = false;

	/** Whole rebuild, from the first layout read to the end of the render pass. */
	public static var total:Float = 0;
	/** Forcing the TextField layout (`textWidth` / `textHeight`) - the OpenFL text shaper. */
	public static var layout:Float = 0;
	/** Allocating a new bitmap (a size change, or leaving the static-text page). */
	public static var alloc:Float = 0;
	/** Clearing the repainted rectangle and computing it. */
	public static var clear:Float = 0;
	/** Rasterizing the glyphs and compositing the border (`renderText()`). */
	public static var render:Float = 0;
	/** The TextField -> scratch bitmap draw (glyph rasterization + text texture upload). */
	public static var raster:Float = 0;
	/** The border/fill compositing pass (`FlxTextStamp`). */
	public static var stamp:Float = 0;

	public static var rebuilds:Int = 0;
	/** Rebuilds that had to allocate: what an auto-sized text pays when its width changes. */
	public static var reallocs:Int = 0;
	/** `set_text()` calls the content guard turned into a no-op: the work that was avoided. */
	public static var skips:Int = 0;

	public static inline function now():Float
	{
		#if lime
		return LimeSystem.getTimer();
		#else
		return haxe.Timer.stamp() * 1000.0;
		#end
	}

	public static function reset():Void
	{
		on = false;
		total = 0;
		layout = 0;
		alloc = 0;
		clear = 0;
		render = 0;
		raster = 0;
		stamp = 0;
		rebuilds = 0;
		reallocs = 0;
		skips = 0;
	}

	// --- in-game capture (SEIUN_TEXT_PROF=1) ------------------------------------------------
	public static var ready:Bool = false;
	static var _out:haxe.io.Output = null;
	static var _start:Float = 0;
	static var _tTotal:Float = 0;
	static var _tLayout:Float = 0;
	static var _tAlloc:Float = 0;
	static var _tClear:Float = 0;
	static var _tRender:Float = 0;
	static var _tRaster:Float = 0;
	static var _tStamp:Float = 0;

	/**
	 * Turns the profiler on for a normal run when `SEIUN_TEXT_PROF=1` and appends one CSV line per
	 * rebuild to `SEIUN_TEXT_PROF_LOG` (default `textprof.csv`). Those lines are the only way to see
	 * what the real game - as opposed to TextBenchState - asks of this pipeline: which text, how often,
	 * and which stage of it.
	 */
	public static function tryInit():Void
	{
		if (ready) return;
		ready = true;

		var env:String = null;
		try env = Sys.getEnv('SEIUN_TEXT_PROF') catch (e:Dynamic) {}
		if (env != '1') return;

		on = true;
		_start = now();
		var path:String = null;
		try path = Sys.getEnv('SEIUN_TEXT_PROF_LOG') catch (e:Dynamic) {}
		if (path == null || path.length == 0) path = 'textprof.csv';
		try
		{
			_out = sys.io.File.append(path, false);
			_out.writeString('t,total,layout,alloc,clear,render,raster,stamp,chars,text\n');
			_out.flush();
		}
		catch (e:Dynamic)
		{
			_out = null;
		}
	}

	static inline function fmt(v:Float):String
		return Std.string(Math.round(v * 1000) / 1000);

	/** Snapshots the accumulators so `endRebuild()` can log this rebuild's own stage times. */
	public static function beginRebuild():Void
	{
		_tTotal = total;
		_tLayout = layout;
		_tAlloc = alloc;
		_tClear = clear;
		_tRender = render;
		_tRaster = raster;
		_tStamp = stamp;
	}

	public static function endRebuild(chars:Int, text:String):Void
	{
		if (_out == null) return;
		var txt:String = (text == null) ? '' : text;
		if (txt.length > 48) txt = txt.substr(0, 48);
		txt = txt.split('\n').join(' ').split(',').join('|').split('"').join('\'');
		_out.writeString(fmt(now() - _start) + ',' + fmt(total - _tTotal) + ',' + fmt(layout - _tLayout) + ','
			+ fmt(alloc - _tAlloc) + ',' + fmt(clear - _tClear) + ',' + fmt(render - _tRender) + ','
			+ fmt(raster - _tRaster) + ',' + fmt(stamp - _tStamp) + ',' + chars + ',' + txt + '\n');
		_out.flush();
	}
}
#end
