package flixel.text;

#if lime
import lime.system.System as LimeSystem;
#end

/**
 * Per-stage timers for `FlxText` rebuilds.
 *
 * Off by default. Turning it on costs four clock reads per rebuild, which is nothing next to the
 * rebuild itself, so the numbers stay honest; `TextBenchState` (`SEIUN_TEXT_BENCH=1`) drives a
 * fixed set of texts through it and reports percentiles, so a change to the text pipeline can be
 * checked against a recorded baseline instead of by feel.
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
	}
}
