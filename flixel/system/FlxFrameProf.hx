package flixel.system;

#if (cpp && sys && SEIUN_PROF)
import flixel.FlxG;
import flixel.graphics.tile.FlxDrawBaseItem;
import openfl.display.Stage;

/**
 * Dev-only per-frame profiler for flixel's own game loop, its draw pass and OpenFL's render.
 *
 * It answers "where did this frame go?" without a debugger: every ENTER_FRAME it
 * records the wall time of the logic step(s) and of each sub-phase of `FlxGame.doDraw()`,
 * plus the number of quads/draw calls submitted and the current state name. Because the
 * ENTER_FRAME handler is only the first part of a lime `onRender`, the two OpenFL phases
 * that follow it (`Stage.__update` and the renderer's display-list render) are measured
 * through `Stage.__profBegin` / `Stage.__profEnd`, so the whole callback is covered.
 *
 * Compiled in only when the app is built with `-D SEIUN_PROF` (see Project.xml); a normal
 * player build contains neither the hooks nor this class. In a profiler build every hook is
 * still an `if (enabled)` check on a static Bool, and recording only starts with:
 *   SEIUN_FRAME_PROF=1            install the profiler
 *   SEIUN_FRAME_PROF_OUT=<path>   CSV output (default: frame_prof.csv, overwritten)
 *   SEIUN_FRAME_PROF_SECONDS=15   seconds to record after the warmup (0 = no limit)
 *   SEIUN_FRAME_PROF_WARMUP=0     seconds to skip after the first frame
 *   SEIUN_FRAME_PROF_EVERY=1      record every Nth frame
 *   SEIUN_FRAME_PROF_EXIT=0       exit(0) once recording finishes (for scripts)
 *   SEIUN_FRAME_PROF_TAG=<text>   tag written to every row (labels a run)
 *   SEIUN_FRAME_PROF_HEAP=1       also sample the GC heap around every phase (set 0 to skip)
 *
 * Output: one CSV row per sampled frame (columns in `HEADER`), then
 * `<out>.summary.txt` with count/mean/p50/p90/p99/max per metric.
 *
 * Time columns are milliseconds of wall time per frame. The nested ones include their
 * children: `update` covers input/sound/plugins/state/cameras, `draw` covers the whole
 * draw pass, `handler` covers everything the ENTER_FRAME handler ran; `oflUpdate` and
 * `oflRender` are the OpenFL share that follows it. A row is written when `oflRender`
 * ends (or at the next frame's start when OpenFL did not render that frame).
 *
 * Heap columns (appended after `tag`, so positional readers of the original 25 columns
 * keep working): `gc` is 1 when the heap shrank inside the frame (a collection ran, so
 * the deltas are not allocations), `heapTotal` is the whole lime callback's net delta and
 * the `h_*` columns are the net heap delta of each phase in bytes, nested the same way.
 * The two OpenFL phases close the row with their wall times in milliseconds.
 *
 * The profiler only touches `Sys`, `StringBuf`, hxcpp's used-bytes counter, flixel and
 * OpenFL's two hook slots, so it can stay in the fork as a permanent diagnostic.
 */
@:noCompletion
class FlxFrameProf
{
	public static var enabled:Bool = false;

	// Phase ids. Keep in sync with `PHASE_COUNT` and `HEADER`.
	public static inline var PH_UPDATE = 0;
	public static inline var PH_INPUT = 1;
	public static inline var PH_SOUND = 2;
	public static inline var PH_PLUG_UPDATE = 3;
	public static inline var PH_STATE_UPDATE = 4;
	public static inline var PH_CAM_UPDATE = 5;
	public static inline var PH_DRAW = 6;
	public static inline var PH_PRE_DRAW = 7;
	public static inline var PH_LOCK = 8;
	public static inline var PH_PLUG_DRAW = 9;
	public static inline var PH_STATE_DRAW = 10;
	public static inline var PH_CAM_RENDER = 11;
	public static inline var PH_UNLOCK = 12;
	public static inline var PH_POST_DRAW = 13;
	public static inline var PH_OFL_UPDATE = 14;
	public static inline var PH_OFL_RENDER = 15;
	/** Ad-hoc attribution slots (`userBegin(k)` / `userEnd(k)`, k in 0...USER_COUNT) for whatever is being investigated. */
	public static inline var PH_USER_0 = 16;
	static inline var USER_COUNT = 8;
	static inline var PHASE_COUNT = 24;

	static inline var HEADER = 'frame,t,dt,handler,steps,update,input,sound,plugUpd,stateUpd,camUpd,draw,preDraw,lock,plugDraw,stateDraw,camRender,unlock,postDraw,skipped,drawCalls,quads,cameras,members,state,tag,heap,gc,heapTotal,h_update,h_input,h_sound,h_plugUpd,h_stateUpd,h_camUpd,h_draw,h_preDraw,h_lock,h_plugDraw,h_stateDraw,h_camRender,h_unlock,h_postDraw,h_oflUpdate,h_oflRender,h_u0,h_u1,h_u2,h_u3,h_u4,h_u5,h_u6,h_u7,oflUpdate,oflRender,u0,u1,u2,u3,u4,u5,u6,u7\n';

	static var phaseStart:Array<Float> = [for (i in 0...PHASE_COUNT) 0.0];
	static var phaseAcc:Array<Float> = [for (i in 0...PHASE_COUNT) 0.0];

	/** Heap delta of each phase over the frame's logic steps / draw pass, in bytes (negative after a collection). */
	static var phaseHeapAcc:Array<Int> = [for (i in 0...PHASE_COUNT) 0];
	static var phaseHeapStart:Array<Int> = [for (i in 0...PHASE_COUNT) 0];
	static var frameHeapStart:Int = 0;
	static var heapOn:Bool = true;

	/**
	 * A frame's row is written after OpenFL's render, which runs once the ENTER_FRAME
	 * handler (and with it `endFrame()`) has already returned. The handler's own values
	 * wait here until `openflEnd(OFL render)` emits the row; a frame OpenFL does not
	 * render is emitted at the start of the next one.
	 */
	static var pending:Bool = false;
	static var pendSteps:Int = 0;
	static var pendSkipped:Bool = false;
	static var pendDt:Float = 0;
	static var pendHandler:Float = 0;
	static var openflHooked:Bool = false;

	/** Quads submitted by the current frame, accumulated from `FlxDrawQuadsItem.render()`. */
	public static var quads:Int = 0;

	// Counters used by the summary.
	static inline var METRIC_DT = 0;
	static inline var METRIC_HANDLER = 1;
	static inline var METRIC_UPDATE = 2;
	static inline var METRIC_STATE_UPDATE = 3;
	static inline var METRIC_DRAW = 4;
	static inline var METRIC_STATE_DRAW = 5;
	static inline var METRIC_CAM_RENDER = 6;
	static inline var METRIC_LOCK = 7;
	static inline var METRIC_QUADS = 8;
	static inline var METRIC_DRAW_CALLS = 9;
	static inline var METRIC_OFL_UPDATE = 10;
	static inline var METRIC_OFL_RENDER = 11;
	static inline var METRIC_COUNT = 12;
	static var METRIC_NAMES:Array<String> = [
		'dt', 'handler', 'update', 'stateUpdate', 'draw', 'stateDraw', 'camRender', 'lock', 'quads', 'drawCalls',
		'oflUpdate', 'oflRender'
	];

	static var outPath:String = 'frame_prof.csv';
	static var tag:String = '';
	static var seconds:Float = 15.0;
	static var warmup:Float = 0.0;
	static var everyN:Int = 1;
	static var exitAtEnd:Bool = false;

	static var t0:Float = 0;
	static var recordFrom:Float = 0;
	static var stopAt:Float = 0;
	static var started:Bool = false;
	static var finished:Bool = false;
	static var frameIdx:Int = 0;
	static var inRangeFrames:Int = 0;
	static var frameStart:Float = 0;
	static var lastFlush:Float = 0;
	static var rows:StringBuf = new StringBuf();

	static var metricSamples:Array<Array<Float>> = [for (i in 0...METRIC_COUNT) []];

	static var stateName:String = '';
	static var stateMembers:Int = 0;
	static var cameraCount:Int = 0;

	/** Reads the environment and, when enabled, truncates the output file and writes the header. */
	public static function install():Void
	{
		if (enabled)
			return;

		var on:Bool = false;
		try on = (Sys.getEnv('SEIUN_FRAME_PROF') == '1') catch (e:Dynamic) {}

		if (!on)
			return;

		enabled = true;

		try
		{
			var out:String = Sys.getEnv('SEIUN_FRAME_PROF_OUT');
			if (out != null && out.length > 0)
				outPath = out;

			var tagEnv:String = Sys.getEnv('SEIUN_FRAME_PROF_TAG');
			if (tagEnv != null)
				tag = tagEnv;

			var sec:Null<Int> = Std.parseInt(Sys.getEnv('SEIUN_FRAME_PROF_SECONDS'));
			if (sec != null && sec >= 0)
				seconds = sec; // 0 = record forever (until exit flag)

			var warm:Null<Int> = Std.parseInt(Sys.getEnv('SEIUN_FRAME_PROF_WARMUP'));
			if (warm != null && warm >= 0)
				warmup = warm;

			var every:Null<Int> = Std.parseInt(Sys.getEnv('SEIUN_FRAME_PROF_EVERY'));
			if (every != null && every >= 1)
				everyN = every;

			exitAtEnd = (Sys.getEnv('SEIUN_FRAME_PROF_EXIT') == '1');

			heapOn = (Sys.getEnv('SEIUN_FRAME_PROF_HEAP') != '0');

			sys.io.File.saveContent(outPath, HEADER);

			// OpenFL reports its own two phases through these slots (no openfl -> flixel dependency).
			Stage.__profBegin = openflBegin;
			Stage.__profEnd = openflEnd;
			Stage.__profUserBegin = userBegin;
			Stage.__profUserEnd = userEnd;
			openflHooked = true;
		}
		catch (e:Dynamic)
		{
			enabled = false;
			return;
		}

		try Sys.println('[frameProf] recording to ' + outPath + ' (' + seconds + 's after ' + warmup + 's warmup)') catch (e:Dynamic) {}
	}

	/**
	 * High-resolution wall clock, in seconds.
	 *
	 * `Sys.time()` in Haxe 4.3.7 on cpp is backed by a millisecond clock
	 * (`__time_stamp_ms`), which is far too coarse to split a 16 ms frame. hxcpp
	 * exposes the QPC/gettimeofday based `__time_stamp()` (seconds since the first
	 * call) for exactly this purpose.
	 */
	public static inline function now():Float
	{
		return untyped __cpp__('__time_stamp()');
	}

	static inline function resetPhases():Void
	{
		// Every phase, including the two OpenFL ones: a frame OpenFL does not render must not
		// carry their previous time forward.
		var acc = phaseAcc;
		for (i in 0...PHASE_COUNT)
			acc[i] = 0;

		var heaps = phaseHeapAcc;
		for (i in 0...PHASE_COUNT)
			heaps[i] = 0;
	}

	/** Bytes currently in use on the hxcpp GC heap. A plain counter read, it allocates nothing. */
	static inline function heapNow():Int
	{
		return untyped __global__.__hxcpp_gc_used_bytes();
	}

	/** Called once per ENTER_FRAME, before the logic step(s). */
	public static inline function beginFrame():Void
	{
		if (!enabled)
			return;

		var now:Float = now();

		if (!started)
		{
			started = true;
			t0 = now;
			recordFrom = now + warmup;
			stopAt = (seconds > 0) ? recordFrom + seconds : 0;
		}

		if (pending)
			emitRow(); // OpenFL did not render the previous frame, so its row is still waiting

		frameStart = now;
		quads = 0;
		resetPhases();
		if (heapOn)
			frameHeapStart = heapNow();
	}

	public static inline function beginPhase(id:Int):Void
	{
		if (!enabled)
			return;

		if (heapOn)
			phaseHeapStart[id] = heapNow();
		phaseStart[id] = now();
	}

	public static inline function endPhase(id:Int):Void
	{
		if (!enabled)
			return;

		phaseAcc[id] += now() - phaseStart[id];
		if (heapOn)
			phaseHeapAcc[id] += heapNow() - phaseHeapStart[id];
	}

	/** `Stage.__profBegin` target: `id` is 0 for the stage update and 1 for the display-list render. */
	public static function openflBegin(id:Int):Void
	{
		if (!enabled)
			return;

		beginPhase(PH_OFL_UPDATE + id);
	}

	/** `Stage.__profEnd` target. The render phase closes the frame, so its row is written here. */
	public static function openflEnd(id:Int):Void
	{
		if (!enabled)
			return;

		endPhase(PH_OFL_UPDATE + id);

		if (id == 1 && pending)
			emitRow();
	}

	/** Ad-hoc attribution slot; wrap the region under investigation with `userBegin(k)` / `userEnd(k)`. */
	public static function userBegin(k:Int):Void
	{
		if (enabled)
			beginPhase(PH_USER_0 + k);
	}

	public static function userEnd(k:Int):Void
	{
		if (enabled)
			endPhase(PH_USER_0 + k);
	}

	/** Called by `FlxDrawQuadsItem.render()` with the number of quads in the batch. */
	public static inline function addQuads(n:Int):Void
	{
		if (!enabled)
			return;

		quads += n;
	}

	/**
	 * Called once per ENTER_FRAME, after the draw (or after a skipped draw). The row is
	 * not written yet: OpenFL's update and render still follow in the same lime callback.
	 *
	 * @param steps        Logic steps run by this tick.
	 * @param drawSkipped  True when the draw list was reused instead of rebuilt.
	 * @param frameDeltaMs Real interval between this tick and the previous one (from FlxGame's
	 *                     millisecond clock), so the CSV shows how much of a frame flixel owns.
	 */
	public static function endFrame(steps:Int, drawSkipped:Bool, frameDeltaMs:Float):Void
	{
		if (!enabled || finished)
			return;

		var now:Float = now();

		if (now < recordFrom)
			return; // warmup: loading / state creation is not what we are measuring

		pendSteps = steps;
		pendSkipped = drawSkipped;
		pendDt = frameDeltaMs;
		pendHandler = (now - frameStart) * 1000.0;
		pending = true;

		if (!openflHooked)
			emitRow();
	}

	/** Writes the CSV row of the frame whose ENTER_FRAME handler has finished. */
	public static function emitRow():Void
	{
		if (!pending || finished)
			return;

		pending = false;

		var now:Float = now();
		frameIdx++;
		inRangeFrames++;

		if (frameIdx % everyN != 0)
			return;

		var handler:Float = pendHandler;
		var dt:Float = pendDt;
		var steps:Int = pendSteps;
		var drawSkipped:Bool = pendSkipped;
		var upd:Float = phaseAcc[PH_UPDATE] * 1000.0;
		var input:Float = phaseAcc[PH_INPUT] * 1000.0;
		var sound:Float = phaseAcc[PH_SOUND] * 1000.0;
		var plugUpd:Float = phaseAcc[PH_PLUG_UPDATE] * 1000.0;
		var stateUpd:Float = phaseAcc[PH_STATE_UPDATE] * 1000.0;
		var camUpd:Float = phaseAcc[PH_CAM_UPDATE] * 1000.0;
		var draw:Float = phaseAcc[PH_DRAW] * 1000.0;
		var preDraw:Float = phaseAcc[PH_PRE_DRAW] * 1000.0;
		var lock:Float = phaseAcc[PH_LOCK] * 1000.0;
		var plugDraw:Float = phaseAcc[PH_PLUG_DRAW] * 1000.0;
		var stateDraw:Float = phaseAcc[PH_STATE_DRAW] * 1000.0;
		var camRender:Float = phaseAcc[PH_CAM_RENDER] * 1000.0;
		var unlock:Float = phaseAcc[PH_UNLOCK] * 1000.0;
		var postDraw:Float = phaseAcc[PH_POST_DRAW] * 1000.0;

		readScene();

		var drawCalls:Int = FlxDrawBaseItem.drawCalls;

		rows.add(frameIdx);
		rows.add(',');
		rows.add(r3(now - t0));
		rows.add(',');
		rows.add(r3(dt));
		rows.add(',');
		rows.add(r3(handler));
		rows.add(',');
		rows.add(steps);
		rows.add(',');
		rows.add(r3(upd));
		rows.add(',');
		rows.add(r3(input));
		rows.add(',');
		rows.add(r3(sound));
		rows.add(',');
		rows.add(r3(plugUpd));
		rows.add(',');
		rows.add(r3(stateUpd));
		rows.add(',');
		rows.add(r3(camUpd));
		rows.add(',');
		rows.add(r3(draw));
		rows.add(',');
		rows.add(r3(preDraw));
		rows.add(',');
		rows.add(r3(lock));
		rows.add(',');
		rows.add(r3(plugDraw));
		rows.add(',');
		rows.add(r3(stateDraw));
		rows.add(',');
		rows.add(r3(camRender));
		rows.add(',');
		rows.add(r3(unlock));
		rows.add(',');
		rows.add(r3(postDraw));
		rows.add(',');
		rows.add(drawSkipped ? 1 : 0);
		rows.add(',');
		rows.add(drawCalls);
		rows.add(',');
		rows.add(quads);
		rows.add(',');
		rows.add(cameraCount);
		rows.add(',');
		rows.add(stateMembers);
		rows.add(',');
		rows.add(escape(stateName));
		rows.add(',');
		rows.add(escape(tag));

		if (heapOn)
		{
			// Net delta over the whole handler. Negative means a collection ran inside this
			// frame and freed more than was allocated; such frames are flagged and every
			// per-phase delta of the frame is unreliable (a phase may still have allocated).
			var heapTotal:Int = heapNow() - frameHeapStart;

			rows.add(',');
			rows.add(1);
			rows.add(',');
			rows.add(heapTotal < 0 ? 1 : 0);
			rows.add(',');
			rows.add(heapTotal);
		}
		else
		{
			// Same column count as the header, all zero.
			rows.add(',');
			rows.add(0);
			rows.add(',');
			rows.add(0);
			rows.add(',');
			rows.add(0);
		}

		// Zero when heap sampling is off (`phaseHeapAcc` is never written then).
		for (i in 0...PHASE_COUNT)
		{
			rows.add(',');
			rows.add(phaseHeapAcc[i]);
		}

		rows.add(',');
		rows.add(r3(phaseAcc[PH_OFL_UPDATE] * 1000.0));
		rows.add(',');
		rows.add(r3(phaseAcc[PH_OFL_RENDER] * 1000.0));
		for (i in 0...USER_COUNT)
		{
			rows.add(',');
			rows.add(r3(phaseAcc[PH_USER_0 + i] * 1000.0));
		}
		rows.add('\n');

		metricSamples[METRIC_DT].push(dt);
		metricSamples[METRIC_HANDLER].push(handler);
		metricSamples[METRIC_UPDATE].push(upd);
		metricSamples[METRIC_STATE_UPDATE].push(stateUpd);
		metricSamples[METRIC_DRAW].push(draw);
		metricSamples[METRIC_STATE_DRAW].push(stateDraw);
		metricSamples[METRIC_CAM_RENDER].push(camRender);
		metricSamples[METRIC_LOCK].push(lock);
		metricSamples[METRIC_QUADS].push(quads);
		metricSamples[METRIC_DRAW_CALLS].push(drawCalls);
		metricSamples[METRIC_OFL_UPDATE].push(phaseAcc[PH_OFL_UPDATE] * 1000.0);
		metricSamples[METRIC_OFL_RENDER].push(phaseAcc[PH_OFL_RENDER] * 1000.0);

		if (now - lastFlush >= 1.0)
		{
			lastFlush = now;
			flush();
		}

		if (stopAt > 0 && now >= stopAt)
			finish();
	}

	/** Writes whatever is buffered to the CSV. Safe to call from anywhere. */
	public static function flush():Void
	{
		if (rows.length == 0)
			return;

		try
		{
			var f:sys.io.FileOutput = sys.io.File.append(outPath, false);
			f.writeString(rows.toString());
			f.close();
		}
		catch (e:Dynamic)
		{
			try Sys.println('[frameProf] flush failed: ' + Std.string(e)) catch (e2:Dynamic) {}
		}

		rows = new StringBuf();
	}

	/** Flushes, writes the percentile summary next to the CSV and, with EXIT=1, ends the process. */
	public static function finish():Void
	{
		if (finished)
			return;

		finished = true;
		flush();

		var sb:StringBuf = new StringBuf();
		sb.add('# flixel frame profile\n');
		sb.add('csv=' + outPath + '\n');
		sb.add('tag=' + tag + '\n');
		sb.add('frames=' + inRangeFrames + '\n\n');
		sb.add('metric,count,mean,p50,p90,p99,max\n');

		for (i in 0...METRIC_COUNT)
		{
			var values:Array<Float> = metricSamples[i];
			if (values.length == 0)
				continue;

			values.sort(function(a:Float, b:Float) return a < b ? -1 : (a > b ? 1 : 0));

			var sum:Float = 0.0;
			for (v in values)
				sum += v;

			var mean:Float = sum / values.length;
			var p50:Float = percentile(values, 50);
			var p90:Float = percentile(values, 90);
			var p99:Float = percentile(values, 99);
			var max:Float = values[values.length - 1];

			sb.add(METRIC_NAMES[i]);
			sb.add(',');
			sb.add(values.length);
			sb.add(',');
			sb.add(r3(mean));
			sb.add(',');
			sb.add(r3(p50));
			sb.add(',');
			sb.add(r3(p90));
			sb.add(',');
			sb.add(r3(p99));
			sb.add(',');
			sb.add(r3(max));
			sb.add('\n');
		}

		var summaryPath:String = outPath + '.summary.txt';
		try sys.io.File.saveContent(summaryPath, sb.toString()) catch (e:Dynamic) {}
		try Sys.println('[frameProf] ' + summaryPath + '\n' + sb.toString()) catch (e:Dynamic) {}


		if (exitAtEnd)
			Sys.exit(0);
	}

	static inline function percentile(sorted:Array<Float>, pct:Int):Float
	{
		if (sorted.length == 0)
			return 0;

		var idx:Int = Std.int((sorted.length - 1) * pct / 100.0);
		if (idx < 0)
			idx = 0;
		if (idx >= sorted.length)
			idx = sorted.length - 1;
		return sorted[idx];
	}

	static function readScene():Void
	{
		var st = FlxG.state;
		if (st == null)
		{
			stateName = '';
			stateMembers = 0;
		}
		else
		{
			stateName = Type.getClassName(Type.getClass(st));
			stateMembers = st.members.length;
		}

		cameraCount = FlxG.cameras.list.length;
	}

	static inline function r3(v:Float):String
	{
		return Std.string(Math.round(v * 1000.0) / 1000.0);
	}

	static function escape(s:String):String
	{
		if (s == null)
			return '';

		if (s.indexOf(',') == -1 && s.indexOf('"') == -1 && s.indexOf('\n') == -1)
			return s;

		return '"' + StringTools.replace(StringTools.replace(s, '"', '""'), '\n', ' ') + '"';
	}
}
#end
