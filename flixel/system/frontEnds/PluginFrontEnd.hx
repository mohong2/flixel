package flixel.system.frontEnds;

import flixel.tweens.FlxTween;
import flixel.util.FlxStringUtil;
import flixel.util.FlxTimer;
#if (haxe_ver >= 4.2)
import Std.isOfType;
#else
import Std.is as isOfType;
#end

/**
 * Accessed via `FlxG.plugins`.
 */
class PluginFrontEnd
{
	/**
	 * An array container for plugins.
	 */
	public var list(default, null):Array<FlxBasic> = [];

	/**
	 * Adds a new plugin to the global plugin array.
	 *
	 * @param	Plugin	Any object that extends FlxPlugin. Useful for managers and other things. See flixel.plugin for some examples!
	 * @return	The same FlxPlugin-based plugin you passed in.
	 */
	@:generic
	public function add<T:FlxBasic>(Plugin:T):T
	{
		// Don't add repeats
		for (plugin in list)
		{
			if (FlxStringUtil.sameClassName(Plugin, plugin))
			{
				return Plugin;
			}
		}

		// No repeats! safe to add a new instance of this plugin
		list.push(Plugin);
		return Plugin;
	}

	/**
	 * Adds a new plugin to the global plugin array, does not check for existing instances of this type.
	 * **Note:** This is a temporary function. Eventually `add` will allow duplicates
	 *
	 * @param   plugin  Any object that extends FlxBasic. Useful for managers and other things.
	 * @return  The same plugin you passed in.
	 */
	public function addPlugin<T:FlxBasic>(Plugin:T):T
	{
		// No repeats found
		list.push(Plugin);
		return Plugin;
	}
	
	/**
	 * Adds a new plugin to the global plugin array.
	 * **Note:** If there is already a plugin of this type, it will not be added
	 *
	 * @param   plugin  Any object that extends FlxBasic. Useful for managers and other things.
	 * @return  The same plugin you passed in.
	 */
	public function addIfUniqueType<T:FlxBasic>(Plugin:T):T
	{
		return add(Plugin);
	}

	/**
	 * Retrieves a plugin based on its class name from the global plugin array.
	 *
	 * @param	ClassType	The class name of the plugin you want to retrieve. See the FlxPath or FlxTimer constructors for example usage.
	 * @return	The plugin object, or null if no matching plugin was found.
	 */
	public function get<T:FlxBasic>(ClassType:Class<T>):T
	{
		for (plugin in list)
		{
			if (isOfType(plugin, ClassType))
			{
				return cast plugin;
			}
		}

		return null;
	}

	/**
	 * Retrieves the first plugin found that matches the specified type.
	 *
	 * @param   ClassType  The class name of the plugin you want to retrieve. See the FlxPath or FlxTimer constructors for example usage.
	 * @return  The plugin object, or null if no matching plugin was found.
	 */
	public function getPlugin<T:FlxBasic>(ClassType:Class<T>):T
	{
		return get(ClassType);
	}

	/**
	 * Removes an instance of a plugin from the global plugin array.
	 *
	 * @param	Plugin	The plugin instance you want to remove.
	 * @return	The same FlxPlugin-based plugin you passed in.
	 */
	public function remove<T:FlxBasic>(Plugin:T):T
	{
		// Don't add repeats
		var i:Int = list.length - 1;

		while (i >= 0)
		{
			if (list[i] == Plugin)
			{
				list.splice(i, 1);
				return Plugin;
			}
			i--;
		}

		return Plugin;
	}

	/**
	 * Removes an instance of a plugin from the global plugin array.
	 *
	 * @param   Plugin  The plugin instance you want to remove.
	 * @return  The same plugin you passed in.
	 */
	public function removePlugin<T:FlxBasic>(Plugin:T):T
	{
		return remove(Plugin);
	}

	/**
	 * Removes all instances of a plugin from the global plugin array.
	 *
	 * @param	ClassType	The class name of the plugin type you want removed from the array.
	 * @return	Whether or not at least one instance of this plugin type was removed.
	 */
	public function removeType(ClassType:Class<FlxBasic>):Bool
	{
		// Don't add repeats
		var results:Bool = false;
		var i:Int = list.length - 1;

		while (i >= 0)
		{
			if (isOfType(list[i], ClassType))
			{
				list.splice(i, 1);
				results = true;
			}
			i--;
		}

		return results;
	}

	/**
	 * Removes all instances of a plugin from the global plugin array.
	 *
	 * @param   ClassType  The class name of the plugin type you want removed from the array.
	 * @return  Whether or not at least one instance of this plugin type was removed.
	 */
	public function removeAllByType(ClassType:Class<FlxBasic>):Bool
	{
		return removeType(ClassType);
	}

	@:allow(flixel.FlxG)
	function new()
	{
		add(FlxTimer.globalManager = new FlxTimerManager());
		add(FlxTween.globalManager = new FlxTweenManager());
	}

	/**
	 * Used by the game object to call update() on all the plugins.
	 */
	@:allow(flixel.FlxGame)
	inline function update(elapsed:Float):Void
	{
		for (plugin in list)
		{
			if (plugin.exists && plugin.active)
			{
				plugin.update(elapsed);
			}
		}
	}

	/**
	 * Used by the game object to call draw() on all the plugins.
	 */
	@:allow(flixel.FlxGame)
	inline function draw():Void
	{
		for (plugin in list)
		{
			if (plugin.exists && plugin.visible)
			{
				plugin.draw();
			}
		}
	}
}
