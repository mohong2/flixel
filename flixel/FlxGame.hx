package flixel;

import flash.Lib;
import flash.display.Sprite;
import flash.display.StageAlign;
import flash.display.StageScaleMode;
import flash.events.Event;
import flixel.graphics.tile.FlxDrawBaseItem;
import flixel.system.FlxSplash;
import flixel.util.FlxArrayUtil;
import openfl.Assets;
import openfl.filters.BitmapFilter;
#if desktop
import flash.events.FocusEvent;
#end
#if FLX_POST_PROCESS
import flixel.effects.postprocess.PostProcess;
import openfl.display.OpenGLView;
#end
#if FLX_DEBUG
import flixel.system.debug.FlxDebugger;
#end
#if FLX_SOUND_TRAY
import flixel.system.ui.FlxSoundTray;
#end
#if FLX_FOCUS_LOST_SCREEN
import flixel.system.ui.FlxFocusLostScreen;
#end
#if (cpp && sys && SEIUN_PROF)
import flixel.system.FlxFrameProf;
#end
#if FLX_RECORD
import flixel.math.FlxRandom;
import flixel.system.replay.FlxReplay;
#end

/**
 * `FlxGame` is the heart of all Flixel games, and contains a bunch of basic game loops and things.
 * It is a long and sloppy file that you shouldn't have to worry about too much!
 * It is basically only used to create your game object in the first place,
 * after that `FlxG` and `FlxState` have all the useful stuff you actually need.
 */
@:allow(flixel.FlxG)
class FlxGame extends Sprite
{
	/**
	 * Framerate to use on focus lost. Default is `10`.
	 */
	public var focusLostFramerate:Int = 10;

	#if FLX_RECORD
	/**
	 * Flag for whether a replay is currently playing.
	 */
	@:allow(flixel.system.frontEnds.VCRFrontEnd)
	public var replaying(default, null):Bool = false;

	/**
	 * Flag for whether a new recording is being made.
	 */
	@:allow(flixel.system.frontEnds.VCRFrontEnd)
	public var recording(default, null):Bool = false;
	#end

	#if FLX_SOUND_TRAY
	/**
	 * The sound tray display container.
	 */
	public var soundTray(default, null):FlxSoundTray;
	#end

	#if FLX_DEBUG
	/**
	 * The debugger overlay object.
	 */
	public var debugger(default, null):FlxDebugger;
	#end

	/**
	 * Time in milliseconds that has passed (amount of "ticks" passed) since the game has started.
	 */
	public var ticks(default, null):Int = 0;

	/**
	 * Per-update-step counter. Incremented once per game logic update (`step()`).
	 * With `separateUpdateDraw` enabled a single draw frame may run multiple
	 * updates, so per-frame caches must key on this (not on `ticks`, which is
	 * a millisecond timestamp refreshed once per draw frame).
	 */
	public var stepCount(default, null):Int = 0;

	/**
	 * Enables or disables the filters set via `setFilters()`.
	 */
	public var filtersEnabled:Bool = true;

	/**
	 * Optional external callback to wrap each `draw()` call.
	 * If set, the callback receives the draw function as an argument.
	 * The callback must call the passed function for drawing to occur.
	 *
	 * This allows project code to offload drawing to another thread,
	 * e.g. via `RenderThread.submitRender()`.
	 *
	 * Usage:
	 * ```haxe
	 * FlxG.game.drawWrapper = function(drawFn:Dynamic) {
	 *     RenderThread.submitRender(drawFn);
	 * };
	 * ```
	 */
	public var drawWrapper:Dynamic = null;

	/**
	 * A flag for triggering the `preGameStart` and `postGameStart` "events".
	 */
	@:allow(flixel.system.FlxSplash)
	var _gameJustStarted:Bool = false;

	/**
	 * Class type of the initial/first game state for the game, usually `MenuState` or something like that.
	 */
	var _initialState:Class<FlxState>;

	/**
	 * Current game state.
	 */
	var _state:FlxState;

	/**
	 * Total number of milliseconds elapsed since game start.
	 */
	var _total:Int = 0;

	/**
	 * Time stamp of game startup. Needed on JS where `Lib.getTimer()`
	 * returns time stamp of current date, not the time passed since app start.
	 */
	var _startTime:Int = 0;

	/**
	 * Total number of milliseconds elapsed since last update loop.
	 * Counts down as we step through the game loop.
	 */
	var _accumulator:Float;

	/**
	 * Milliseconds of time since last step.
	 */
	var _elapsedMS:Float;

	/**
	 * Milliseconds of time per step of the game loop. e.g. 60 fps = 16ms.
	 */
	var _stepMS:Float;

	/**
	 * Optimization so we don't have to divide step by 1000 to get its value in seconds every frame.
	 */
	var _stepSeconds:Float;

	/**
	 * Maximum elapsed time the fixed-timestep accumulator may carry (in milliseconds).
	 * This is a real-time bound, not a multiple of `FlxG.drawFramerate`: VSync or a
	 * slow present can make an ENTER_FRAME interval longer than the configured draw
	 * target. Capping by that target discards the extra elapsed time and slows the
	 * whole simulation down. 100ms is the same order as `FlxG.maxElapsed` and still
	 * limits catch-up after a long stall.
	 */
	var _maxAccumulation:Float;

	/** Hard cap for the fixed-timestep catch-up budget, in milliseconds. */
	static inline var MAX_FIXED_TIMESTEP_ACCUMULATION:Float = 100;

	/**
	 * Whether the game lost focus.
	 */
	var _lostFocus:Bool = false;

	/**
	 * The filters array to be applied to the game.
	 */
	var _filters:Array<BitmapFilter>;

	#if (desktop && lime_legacy)
	/**
	 * Ugly workaround to ensure consistent behaviour between flash and cpp
	 * (the focus event should not fire when the game starts up!)
	 */
	var _onFocusFiredOnce:Bool = false;
	#end

	#if FLX_FOCUS_LOST_SCREEN
	/**
	 * The "focus lost" screen.
	 */
	var _focusLostScreen:FlxFocusLostScreen;
	#end

	/**
	 * Mouse cursor.
	 */
	@:allow(flixel.FlxG)
	@:allow(flixel.system.frontEnds.CameraFrontEnd)
	var _inputContainer:Sprite;

	#if FLX_SOUND_TRAY
	/**
	 * Change this after calling `super()` in the `FlxGame` constructor
	 * to use a customized sound tray based on `FlxSoundTray`.
	 */
	var _customSoundTray:Class<FlxSoundTray> = FlxSoundTray;
	#end

	#if FLX_FOCUS_LOST_SCREEN
	/**
	 * Change this after calling `super()` in the `FlxGame` constructor
	 * to use a customized screen which will be show when the application lost focus.
	 */
	var _customFocusLostScreen:Class<FlxFocusLostScreen> = FlxFocusLostScreen;
	#end

	/**
	 * Whether the splash screen should be skipped.
	 */
	var _skipSplash:Bool = false;

	/**
	 * When `true`, game logic advances at `FlxG.updateFramerate` through the
	 * fixed-timestep accumulator, independently of how often frames are presented.
	 * Rendering still happens on every `ENTER_FRAME`, so `FlxG.drawFramerate` may
	 * be higher than `FlxG.updateFramerate` (high refresh displays) without making
	 * the game run faster.
	 *
	 * On `ENTER_FRAME` ticks that ran no logic step, the draw list is not rebuilt:
	 * the camera canvases still hold the graphics commands for the unchanged world
	 * and OpenFL re-renders them as part of the display list anyway. See
	 * `FlxG.separateDrawSkipIdleFrames`.
	 *
	 * When `false` (default), both update and draw happen on `ENTER_FRAME` using
	 * the standard accumulator loop (original flixel behavior).
	 *
	 * A logic rate that is independent of the display refresh rate requires
	 * `fixedTimestep = true`.
	 */
	public var separateUpdateDraw(get, set):Bool;

	/**
	 * Backing field for `separateUpdateDraw`.
	 */
	var _separateUpdateDraw:Bool = false;

	/**
	 * Fraction (`0...1`) of the next logic step that has already elapsed, i.e. the
	 * accumulator remainder divided by `_stepMS`. This is the classic render
	 * interpolation alpha (`lerp(previousPosition, position, _drawAccumulator)`).
	 * Flixel's own renderer does not interpolate; the value is exposed for project code.
	 */
	var _drawAccumulator:Float = 0;

	/**
	 * `true` while the camera canvases hold draw commands that describe the
	 * current world state, so an idle `ENTER_FRAME` tick can present them
	 * unchanged instead of rebuilding them.
	 */
	var _drawValid:Bool = false;

	/**
	 * Camera count the draw cache was built with. Adding or removing a camera
	 * invalidates the cache without needing a signal listener.
	 */
	var _drawCameraCount:Int = -1;

	/**
	 * Filters that were last pushed to this display object's `filters` property.
	 * `DisplayObject.set_filters()` *clones every filter* on every non-empty
	 * assignment and marks the object render-dirty, so the value must only be
	 * written when it actually changes (the old code did it once per logic step).
	 */
	var _appliedFilters:Array<BitmapFilter>;

	function get_separateUpdateDraw():Bool
	{
		return _separateUpdateDraw;
	}

	function set_separateUpdateDraw(value:Bool):Bool
	{
		if (_separateUpdateDraw == value)
			return value;

		_separateUpdateDraw = value;
		FlxG.separateUpdateDraw = value;
		_drawAccumulator = 0;
		_drawValid = false; // the other mode presents differently, rebuild once
		updateMaxAccumulation();

		return value;
	}

	/**
	 * Recomputes `_maxAccumulation`, the catch-up cap for the accumulator.
	 * Called whenever the update framerate (and therefore `_stepMS`) changes.
	 *
	 * The budget is absolute (100ms), not "two configured draw frames". A draw
	 * target is only a request: with VSync on a 100Hz display, drawFramerate=360
	 * still produces ~10ms ENTER_FRAME intervals. The old 2000/drawFramerate-1
	 * cap was only 4.56ms at 360/360, so it truncated every 10ms interval before
	 * the while loop could run the 3-4 fixed steps that the elapsed time paid for.
	 */
	@:allow(flixel.FlxG)
	function updateMaxAccumulation():Void
	{
		// Keep an upper bound for long stalls, but never clamp below one normal
		// presentation interval: VSync may make that interval much longer than
		// 1 / drawFramerate suggests. 100ms is the same order as FlxG.maxElapsed.
		_maxAccumulation = Math.max(_stepMS, MAX_FIXED_TIMESTEP_ACCUMULATION);
	}

	/**
	 * Forces the next `ENTER_FRAME` tick to rebuild the draw list even in
	 * separate-update mode. Call this after anything that changes the camera
	 * canvases outside the normal draw path (drawing into `camera.canvas.graphics`
	 * by hand, replacing a dumped tilesheet bitmap, ...).
	 */
	public function invalidateDrawCache():Void
	{
		_drawValid = false;
	}

	#if desktop
	/**
	 * Should we start fullscreen or not? This is useful if you want to load fullscreen settings from a
	 * `FlxSave` and set it when the game starts, instead of having it hard-set in your `Project.xml`.
	 */
	var _startFullscreen:Bool = false;
	#end

	/**
	 * If a state change was requested, the new state object is stored here until we switch to it.
	 */
	var _requestedState:FlxState;

	/**
	 * A flag for keeping track of whether a game reset was requested or not.
	 */
	var _resetGame:Bool = false;

	#if FLX_RECORD
	/**
	 * Container for a game replay object.
	 */
	@:allow(flixel.system.frontEnds.VCRFrontEnd)
	var _replay:FlxReplay;

	/**
	 * Flag for whether a playback of a recording was requested.
	 */
	@:allow(flixel.system.frontEnds.VCRFrontEnd)
	var _replayRequested:Bool = false;

	/**
	 * Flag for whether a new recording was requested.
	 */
	@:allow(flixel.system.frontEnds.VCRFrontEnd)
	var _recordingRequested:Bool = false;
	#end

	#if FLX_POST_PROCESS
	/**
	 * `Sprite` for postprocessing effects
	 */
	var postProcessLayer:Sprite = new Sprite();

	/**
	 * Post process effects active on the `postProcessLayer`.
	 */
	var postProcesses:Array<PostProcess> = [];
	#end

	/**
	 * Instantiate a new game object.
	 *
	 * @param GameWidth       The width of your game in game pixels, not necessarily final display pixels (see `Zoom`).
	 *                        If equal to `0`, the window width specified in the `Project.xml` is used.
	 * @param GameHeight      The height of your game in game pixels, not necessarily final display pixels (see `Zoom`).
	 *                        If equal to `0`, the window height specified in the `Project.xml` is used.
	 * @param InitialState    The class name of the state you want to create and switch to first (e.g. `MenuState`).
	 * @param Zoom            The default level of zoom for the game's cameras (e.g. `2` = all pixels are now drawn at 2x).
	 * @param UpdateFramerate How frequently the game should update (default is `60` times per second).
	 * @param DrawFramerate   Sets the actual display / draw framerate for the game (default is `60` times per second).
	 * @param SkipSplash      Whether you want to skip the flixel splash screen with `FLX_NO_DEBUG`.
	 * @param StartFullscreen Whether to start the game in fullscreen mode (desktop targets only).
	 */
	public function new(GameWidth:Int = 0, GameHeight:Int = 0, ?InitialState:Class<FlxState>, Zoom:Float = 1, UpdateFramerate:Int = 60,
			DrawFramerate:Int = 60, SkipSplash:Bool = false, StartFullscreen:Bool = false)
	{
		super();

		#if desktop
		_startFullscreen = StartFullscreen;
		#end

		// Super high priority init stuff
		_inputContainer = new Sprite();

		if (GameWidth == 0)
			GameWidth = FlxG.stage.stageWidth;
		if (GameHeight == 0)
			GameHeight = FlxG.stage.stageHeight;

		// Basic display and update setup stuff
		FlxG.init(this, GameWidth, GameHeight, Zoom);

		FlxG.updateFramerate = UpdateFramerate;
		FlxG.drawFramerate = DrawFramerate;
		_accumulator = _stepMS;
		_skipSplash = SkipSplash;

		#if FLX_RECORD
		_replay = new FlxReplay();
		#end

		// Then get ready to create the game object for real
		_initialState = (InitialState == null) ? FlxState : InitialState;

		addEventListener(Event.ADDED_TO_STAGE, create);
	}

	/**
	 * Sets the filter array to be applied to the game.
	 */
	public function setFilters(filters:Array<BitmapFilter>):Void
	{
		_filters = filters;
	}

	/**
	 * Used to instantiate the guts of the flixel game object once we have a valid reference to the root.
	 */
	function create(_):Void
	{
		if (stage == null)
			return;

		removeEventListener(Event.ADDED_TO_STAGE, create);

		_startTime = getTimer();
		_total = getTicks();

		// Dev-only frame profiler; reads SEIUN_FRAME_PROF and does nothing unless it is "1".
		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.install();
		#end

		#if desktop
		FlxG.fullscreen = _startFullscreen;
		#end

		// Set up the view window and double buffering
		stage.scaleMode = StageScaleMode.NO_SCALE;
		stage.align = StageAlign.TOP_LEFT;
		stage.frameRate = FlxG.drawFramerate;

		addChild(_inputContainer);

		#if FLX_POST_PROCESS
		if (OpenGLView.isSupported)
			addChild(postProcessLayer);
		#end

		// Creating the debugger overlay
		#if FLX_DEBUG
		debugger = new FlxDebugger(FlxG.stage.stageWidth, FlxG.stage.stageHeight);
		addChild(debugger);
		#end

		// No need for overlays on mobile.
		#if !mobile
		// Volume display tab
		#if FLX_SOUND_TRAY
		soundTray = Type.createInstance(_customSoundTray, []);
		addChild(soundTray);
		#end

		#if FLX_FOCUS_LOST_SCREEN
		_focusLostScreen = Type.createInstance(_customFocusLostScreen, []);
		addChild(_focusLostScreen);
		#end
		#end

		// Focus gained/lost monitoring
		#if (desktop && openfl <= "4.0.0")
		stage.addEventListener(FocusEvent.FOCUS_OUT, onFocusLost);
		stage.addEventListener(FocusEvent.FOCUS_IN, onFocus);
		#else
		stage.addEventListener(Event.DEACTIVATE, onFocusLost);
		stage.addEventListener(Event.ACTIVATE, onFocus);
		#end

		// Instantiate the initial state
		resetGame();
		switchState();

		if (FlxG.updateFramerate < FlxG.drawFramerate && !separateUpdateDraw)
			FlxG.log.warn("FlxG.updateFramerate: The update framerate shouldn't be smaller" + " than the draw framerate, since it can slow down your game.");

		// Finally, set up an event for the actual game loop stuff.
		stage.addEventListener(Event.ENTER_FRAME, onEnterFrame);

		// We need to listen for resize event which means new context
		// it means that we need to recreate BitmapDatas of dumped tilesheets
		stage.addEventListener(Event.RESIZE, onResize);

		// make sure the cursor etc are properly scaled from the start
		resizeGame(FlxG.stage.stageWidth, FlxG.stage.stageHeight);

		Assets.addEventListener(Event.CHANGE, FlxG.bitmap.onAssetsReload);
	}

	function onFocus(_):Void
	{
		#if flash
		if (!_lostFocus)
			return; // Don't run this function twice (bug in standalone flash player)
		#end

		#if (desktop && lime_legacy)
		// make sure the on focus event doesn't fire on startup
		if (!_onFocusFiredOnce)
		{
			_onFocusFiredOnce = true;
			return;
		}
		#end

		#if mobile
		// just check if device orientation has been changed
		onResize(_);
		#end

		_lostFocus = false;
		FlxG.signals.focusGained.dispatch();
		_state.onFocus();

		if (!FlxG.autoPause)
			return;

		#if FLX_FOCUS_LOST_SCREEN
		if (_focusLostScreen != null)
			_focusLostScreen.visible = false;
		#end

		#if FLX_DEBUG
		debugger.stats.onFocus();
		#end

		stage.frameRate = FlxG.drawFramerate;
		#if FLX_SOUND_SYSTEM
		FlxG.sound.onFocus();
		#end
		FlxG.inputs.onFocus();
	}

	function onFocusLost(event:Event):Void
	{
		#if next
		if (event != null && event.target != FlxG.stage)
			return;
		#end

		#if flash
		if (_lostFocus)
			return; // Don't run this function twice (bug in standalone flash player)
		#end

		_lostFocus = true;
		FlxG.signals.focusLost.dispatch();
		_state.onFocusLost();

		if (!FlxG.autoPause)
			return;

		#if FLX_FOCUS_LOST_SCREEN
		if (_focusLostScreen != null)
			_focusLostScreen.visible = true;
		#end

		#if FLX_DEBUG
		debugger.stats.onFocusLost();
		#end

		stage.frameRate = focusLostFramerate;
		#if FLX_SOUND_SYSTEM
		FlxG.sound.onFocusLost();
		#end
		FlxG.inputs.onFocusLost();
	}

	@:allow(flixel.FlxG)
	function onResize(_):Void
	{
		_drawValid = false; // new GL context / resized canvases

		var width:Int = FlxG.stage.stageWidth;
		var height:Int = FlxG.stage.stageHeight;

		#if !flash
		if (FlxG.renderTile)
			FlxG.bitmap.onContext();
		#end

		resizeGame(width, height);
	}

	function resizeGame(width:Int, height:Int):Void
	{
		FlxG.resizeGame(width, height);

		_state.onResize(width, height);

		FlxG.cameras.resize();
		FlxG.signals.gameResized.dispatch(width, height);

		#if FLX_DEBUG
		debugger.onResize(width, height);
		#end

		#if FLX_FOCUS_LOST_SCREEN
		if (_focusLostScreen != null)
			_focusLostScreen.draw();
		#end

		#if FLX_SOUND_TRAY
		if (soundTray != null)
			soundTray.screenCenter();
		#end

		#if FLX_POST_PROCESS
		for (postProcess in postProcesses)
			postProcess.rebuild();
		#end
	}

	// ═══════════════════════════════════════════════════════════════
	//  Separate Update/Draw mode management
	// ═══════════════════════════════════════════════════════════════

	/**
	 * Kept for API compatibility. Separate mode no longer uses a timer:
	 * updates are driven by the fixed-timestep accumulator in `onEnterFrame`,
	 * so no restart is needed when framerates change.
	 */
	public function startSeparateUpdateTimer():Void
	{
		// no-op (timer removed)
	}

	/**
	 * Kept for API compatibility. See `startSeparateUpdateTimer`.
	 */
	public function stopSeparateUpdateTimer():Void
	{
		// no-op (timer removed)
	}

	/**
	 * Kept for API compatibility. Exceptions now propagate through the normal
	 * `ENTER_FRAME` event like combined mode, so no timer crash recovery is needed.
	 */
	public var onTimerCrashCallback:String->String->Void;

	// ═══════════════════════════════════════════════════════════════
	//  Main Game Loop
	// ═══════════════════════════════════════════════════════════════

	/**
	 * Called every frame by `ENTER_FRAME`. Decides how many logic steps and how
	 * many draws to run.
	 *
	 * Both modes share the same fixed-timestep accumulator, so game logic
	 * (including Psych's audio-time-based events) always advances in exact
	 * `updateFramerate` steps.
	 *
	 * ##  Combined mode (`separateUpdateDraw = false`)
	 * Original flixel behaviour: the accumulator is drained and `draw()` runs on
	 * every `ENTER_FRAME`.
	 *
	 * ##  Separate mode (`separateUpdateDraw = true`)
	 * Logic is pinned to `FlxG.updateFramerate`; the draw framerate only decides
	 * how often a frame is *presented*, so it can be higher than the update
	 * framerate without speeding the game up. On ticks that ran no logic step the
	 * world is unchanged and the camera canvases already hold the exact graphics
	 * commands OpenFL is about to re-render from the display list, so the draw list
	 * is not rebuilt (see `canSkipDraw`).
	 */
	function onEnterFrame(_):Void
	{
		ticks = getTicks();
		_elapsedMS = ticks - _total;
		_total = ticks;

		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.beginFrame();
		#end

		#if FLX_SOUND_TRAY
		if (soundTray != null && soundTray.active)
			soundTray.update(_elapsedMS);
		#end

		if (!_lostFocus || !FlxG.autoPause)
		{
			if (FlxG.vcr.paused)
			{
				if (FlxG.vcr.stepRequested)
				{
					FlxG.vcr.stepRequested = false;
				}
				else if (_state == _requestedState) // don't pause a state switch request
				{
					#if FLX_DEBUG
					debugger.update();
					if (debugger.interaction.isActive())
						draw();
					#end
					return;
				}
			}

			// Logic steps run by this tick. `0` can only happen in separate mode with
			// a fixed timestep and a draw rate above the update rate.
			var steps:Int = 0;
			var drawSkipped:Bool = false;

			if (FlxG.fixedTimestep)
			{
				_accumulator += _elapsedMS;
				if (_accumulator > _maxAccumulation)
					_accumulator = _maxAccumulation; // bounded catch-up, see updateMaxAccumulation()

				while (_accumulator >= _stepMS)
				{
					step();
					_accumulator -= _stepMS;
					steps++;
				}

				// Render interpolation alpha (unused by flixel's renderer, see _drawAccumulator).
				_drawAccumulator = (_stepMS > 0) ? _accumulator / _stepMS : 0;
			}
			else
			{
				step();
				steps = 1;
				_drawAccumulator = 0;
			}

			#if FLX_DEBUG
			FlxBasic.visibleCount = 0;
			#end

			if (canSkipDraw(steps))
			{
				drawSkipped = true;
				// Present-only tick: the canvases already hold the commands for the
				// unchanged world, so rebuilding them here would record the same commands
				// again (camera lock/unlock, plugins.draw, _state.draw) - exactly the
				// per-display-frame cost separate update/draw mode exists to avoid.
				//
				// The public draw signals are still dispatched on every presented frame,
				// because mods subscribe to them and silently dropping them would be an
				// invisible behaviour change. Note the consequence: a `preDraw` handler
				// that appends graphics to a camera canvas itself (rather than building
				// normal flixel objects) must call `FlxGame.invalidateDrawCache()`, since
				// its commands are only cleared by the next full draw's `cameras.lock()`.
				FlxG.signals.preDraw.dispatch();
				FlxG.signals.postDraw.dispatch();
			}
			else
			{
				draw();
			}

			#if FLX_DEBUG
			debugger.stats.visibleObjects(FlxBasic.visibleCount);
			debugger.update();
			#end

			#if (cpp && sys && SEIUN_PROF)
			FlxFrameProf.endFrame(steps, drawSkipped, _elapsedMS);
			#end
		}
	}

	/**
	 * Internal method to create a new instance of `_initialState` and reset the game.
	 * This gets called when the game is created, as well as when a new state is requested.
	 */
	inline function resetGame():Void
	{
		FlxG.signals.preGameReset.dispatch();

		#if FLX_DEBUG
		_skipSplash = true;
		#end

		if (_skipSplash || FlxSplash.nextState != null) // already played
		{
			_requestedState = cast Type.createInstance(_initialState, []);
			if (FlxSplash.nextState == null)
				_gameJustStarted = true;
		}
		else
		{
			FlxSplash.nextState = _initialState;
			_requestedState = new FlxSplash();
			_skipSplash = true; // only play it once
		}

		#if FLX_DEBUG
		if ((_requestedState is FlxSubState))
			throw "You can't set FlxSubState class instance as the state for you game";
		#end

		FlxG.reset();

		FlxG.signals.postGameReset.dispatch();
	}

	/**
	 * If there is a state change requested during the update loop,
	 * this function handles actual destroying the old state and related processes,
	 * and calls creates on the new state and plugs it into the game object.
	 */
	function switchState():Void
	{
		// A state switch resets the camera list, so any retained draw commands
		// describe a world that no longer exists.
		_drawValid = false;

		// Basic reset stuff
		FlxG.cameras.reset();
		FlxG.inputs.onStateSwitch();
		#if FLX_SOUND_SYSTEM
		FlxG.sound.destroy();
		#end

		FlxG.signals.preStateSwitch.dispatch();

		#if FLX_RECORD
		FlxRandom.updateStateSeed();
		#end

		// Destroy the old state (if there is an old state)
		// Never destroy the state we are about to create: FlxGroup.destroy() nulls
		// members, so re-creating the same instance throws in add().
		if (_state != null && _state != _requestedState)
			_state.destroy();

		// we need to clear bitmap cache only after previous state is destroyed, which will reset useCount for FlxGraphic objects
		FlxG.bitmap.clearCache();

		// Finally assign and create the new state
		_state = _requestedState;

		if (_gameJustStarted)
			FlxG.signals.preGameStart.dispatch();

		FlxG.signals.preStateCreate.dispatch(_state);

		_state.create();

		if (_gameJustStarted)
			gameStart();

		#if FLX_DEBUG
		debugger.console.registerObject("state", _state);
		#end

		FlxG.signals.postStateSwitch.dispatch();
	}

	function gameStart():Void
	{
		FlxG.signals.postGameStart.dispatch();
		_gameJustStarted = false;
	}

	/**
	 * This is the main game update logic section.
	 * The `onEnterFrame()` handler is in charge of calling this
	 * the appropriate number of times each frame.
	 * This block handles state changes, replays, all that good stuff.
	 */
	function step():Void
	{
		stepCount++;

		// Handle game reset request
		if (_resetGame)
		{
			resetGame();
			_resetGame = false;
			_drawValid = false; // resetGame replaces the requested state
		}

		handleReplayRequests();

		#if FLX_DEBUG
		// Finally actually step through the game physics
		FlxBasic.activeCount = 0;
		#end

		update();

		#if FLX_DEBUG
		debugger.stats.activeObjects(FlxBasic.activeCount);
		#end
	}

	function handleReplayRequests():Void
	{
		#if FLX_RECORD
		// Handle replay-related requests
		if (_recordingRequested)
		{
			_recordingRequested = false;
			_replay.create(FlxRandom.getRecordingSeed());
			recording = true;

			#if FLX_DEBUG
			debugger.vcr.recording();
			FlxG.log.notice("Starting new flixel gameplay record.");
			#end
		}
		else if (_replayRequested)
		{
			_replayRequested = false;
			_replay.rewind();
			FlxG.random.initialSeed = _replay.seed;

			#if FLX_DEBUG
			debugger.vcr.playingReplay();
			#end

			replaying = true;
		}
		#end
	}

	/**
	 * This function is called by `step()` and updates the actual game state.
	 * May be called multiple times per "frame" or draw call.
	 */
	function update():Void
	{
		if (!_state.active || !_state.exists)
			return;

		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.beginPhase(FlxFrameProf.PH_UPDATE);
		#end

		if (_state != _requestedState)
			switchState();

		#if FLX_DEBUG
		if (FlxG.debugger.visible)
			ticks = getTicks();
		#end

		updateElapsed();

		FlxG.signals.preUpdate.dispatch();

		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.beginPhase(FlxFrameProf.PH_INPUT);
		#end
		updateInput();
		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.endPhase(FlxFrameProf.PH_INPUT);
		#end

		#if FLX_POST_PROCESS
		if (postProcesses[0] != null)
			postProcesses[0].update(FlxG.elapsed);
		#end

		#if FLX_SOUND_SYSTEM
		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.beginPhase(FlxFrameProf.PH_SOUND);
		#end
		FlxG.sound.update(FlxG.elapsed);
		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.endPhase(FlxFrameProf.PH_SOUND);
		#end
		#end

		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.beginPhase(FlxFrameProf.PH_PLUG_UPDATE);
		#end
		FlxG.plugins.update(FlxG.elapsed);
		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.endPhase(FlxFrameProf.PH_PLUG_UPDATE);
		#end

		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.beginPhase(FlxFrameProf.PH_STATE_UPDATE);
		#end
		_state.tryUpdate(FlxG.elapsed);
		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.endPhase(FlxFrameProf.PH_STATE_UPDATE);
		#end

		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.beginPhase(FlxFrameProf.PH_CAM_UPDATE);
		#end
		FlxG.cameras.update(FlxG.elapsed);
		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.endPhase(FlxFrameProf.PH_CAM_UPDATE);
		#end

		FlxG.signals.postUpdate.dispatch();

		#if FLX_DEBUG
		debugger.stats.flixelUpdate(getTicks() - ticks);
		#end

		#if FLX_POINTER_INPUT
		FlxArrayUtil.clearArray(FlxG.swipes);
		#end

		// DisplayObject.set_filters() clones every filter and marks the object
		// render-dirty on each non-empty assignment, so only write it on a change.
		var desiredFilters:Array<BitmapFilter> = filtersEnabled ? _filters : null;
		if (_appliedFilters != desiredFilters)
		{
			_appliedFilters = desiredFilters;
			filters = desiredFilters;
		}

		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.endPhase(FlxFrameProf.PH_UPDATE);
		#end
	}

	function updateElapsed():Void
	{
		if (FlxG.fixedTimestep)
		{
			FlxG.elapsed = FlxG.timeScale * _stepSeconds; // fixed timestep
		}
		else
		{
			FlxG.elapsed = FlxG.timeScale * (_elapsedMS / 1000); // variable timestep

			var max = FlxG.maxElapsed * FlxG.timeScale;
			if (FlxG.elapsed > max)
				FlxG.elapsed = max;
		}
	}

	function updateInput():Void
	{
		#if FLX_RECORD
		if (replaying)
		{
			_replay.playNextFrame();

			if (FlxG.vcr.timeout > 0)
			{
				FlxG.vcr.timeout -= _stepMS;

				if (FlxG.vcr.timeout <= 0)
				{
					if (FlxG.vcr.replayCallback != null)
					{
						FlxG.vcr.replayCallback();
						FlxG.vcr.replayCallback = null;
					}
					else
					{
						FlxG.vcr.stopReplay();
					}
				}
			}

			if (replaying && _replay.finished)
			{
				FlxG.vcr.stopReplay();

				if (FlxG.vcr.replayCallback != null)
				{
					FlxG.vcr.replayCallback();
					FlxG.vcr.replayCallback = null;
				}
			}

			#if FLX_DEBUG
			debugger.vcr.updateRuntime(_stepMS);
			#end
		}
		else
		{
			FlxG.inputs.update();
		}
		#else
		FlxG.inputs.update();
		#end

		#if FLX_RECORD
		if (recording)
		{
			_replay.recordFrame();

			#if FLX_DEBUG
			debugger.vcr.updateRuntime(_stepMS);
			#end
		}
		#end
	}

	/**
	 * Goes through the game state and draws all the game objects and special effects.
	 * If `drawWrapper` is set, the actual draw work is wrapped through it
	 * (e.g. to offload to a render thread).
	 */
	function draw():Void
	{
		if (!_state.visible || !_state.exists)
		{
			_drawValid = false;
			return;
		}

		if (drawWrapper != null)
		{
			// Use the wrapper (e.g. RenderThread.submitRender). A wrapper may defer
			// or offload the work, so the canvases cannot be trusted afterwards.
			_drawValid = false;
			drawWrapper(doDraw);
		}
		else
		{
			doDraw();
			_drawValid = true;
			_drawCameraCount = FlxG.cameras.list.length;
		}
	}

	/**
	 * Whether this `ENTER_FRAME` tick can present the previous image without
	 * rebuilding the draw list.
	 *
	 * Only separate-update mode with a fixed timestep can produce ticks that ran no
	 * logic step, and such a tick cannot have changed the world: the graphics
	 * commands recorded on the camera canvases still describe it exactly, and OpenFL
	 * re-renders them as part of the display list anyway. Ticks that did run a step,
	 * and anything that invalidated the canvases (resize, state switch, camera
	 * added or removed, `invalidateDrawCache()`) fall back to a full draw.
	 */
	inline function canSkipDraw(steps:Int):Bool
	{
		if (!_separateUpdateDraw || steps > 0 || !_drawValid)
			return false;

		return _drawCameraCount == FlxG.cameras.list.length
			&& drawWrapper == null
			&& FlxG.separateDrawSkipIdleFrames
			&& FlxG.renderTile
			&& _state != null
			&& _state.visible
			&& _state.exists
			#if FLX_DEBUG
			&& !FlxG.debugger.visible
			#end;
	}

	/**
	 * Internal method that performs the actual draw work.
	 * Extracted from `draw()` so it can be wrapped by `drawWrapper`.
	 */
	function doDraw():Void
	{
		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.beginPhase(FlxFrameProf.PH_DRAW);
		FlxFrameProf.beginPhase(FlxFrameProf.PH_PRE_DRAW);
		#end

		#if FLX_DEBUG
		if (FlxG.debugger.visible)
			ticks = getTicks();
		#end

		FlxG.signals.preDraw.dispatch();

		if (FlxG.renderTile)
			FlxDrawBaseItem.drawCalls = 0;

		#if FLX_POST_PROCESS
		if (postProcesses[0] != null)
			postProcesses[0].capture();
		#end

		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.endPhase(FlxFrameProf.PH_PRE_DRAW);
		FlxFrameProf.beginPhase(FlxFrameProf.PH_LOCK);
		#end

		FlxG.cameras.lock();

		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.endPhase(FlxFrameProf.PH_LOCK);
		FlxFrameProf.beginPhase(FlxFrameProf.PH_PLUG_DRAW);
		#end

		FlxG.plugins.draw();

		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.endPhase(FlxFrameProf.PH_PLUG_DRAW);
		FlxFrameProf.beginPhase(FlxFrameProf.PH_STATE_DRAW);
		#end

		_state.draw();

		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.endPhase(FlxFrameProf.PH_STATE_DRAW);
		FlxFrameProf.beginPhase(FlxFrameProf.PH_CAM_RENDER);
		#end

		if (FlxG.renderTile)
		{
			FlxG.cameras.render();

			#if FLX_DEBUG
			debugger.stats.drawCalls(FlxDrawBaseItem.drawCalls);
			#end
		}

		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.endPhase(FlxFrameProf.PH_CAM_RENDER);
		FlxFrameProf.beginPhase(FlxFrameProf.PH_UNLOCK);
		#end

		FlxG.cameras.unlock();

		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.endPhase(FlxFrameProf.PH_UNLOCK);
		FlxFrameProf.beginPhase(FlxFrameProf.PH_POST_DRAW);
		#end

		FlxG.signals.postDraw.dispatch();

		#if (cpp && sys && SEIUN_PROF)
		FlxFrameProf.endPhase(FlxFrameProf.PH_POST_DRAW);
		FlxFrameProf.endPhase(FlxFrameProf.PH_DRAW);
		#end

		#if FLX_DEBUG
		debugger.stats.flixelDraw(getTicks() - ticks);
		#end
	}

	inline function getTicks()
	{
		return getTimer() - _startTime;
	}

	function getTimer():Int
	{
		return Lib.getTimer();
	}
}
