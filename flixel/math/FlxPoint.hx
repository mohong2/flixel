package flixel.math;

import flash.geom.Point;
import flixel.util.FlxPool;
import flixel.util.FlxPool.IFlxPooled;
import flixel.util.FlxStringUtil;
import openfl.geom.Matrix;

/**
 * Stores a 2D floating point coordinate.
 */
@:allow(flixel.math.FlxVector)
class FlxPoint implements IFlxPooled
{
	public static var pool(get, never):IFlxPool<FlxPoint>;

	static var _pool:FlxPool<FlxPoint> = new FlxPool<FlxPoint>(FlxPoint);

	/**
	 * Smallest value used for float comparisons
	 */
	public static inline var EPSILON:Float = 0.0000001;
	public static inline var EPSILON_SQUARED:Float = EPSILON * EPSILON;

	static var _point1:FlxPoint = new FlxPoint();
	static var _point2:FlxPoint = new FlxPoint();
	static var _point3:FlxPoint = new FlxPoint();

	/**
	 * Recycle or create a new FlxPoint.
	 * Be sure to put() them back into the pool after you're done with them!
	 *
	 * @param	X		The X-coordinate of the point in space.
	 * @param	Y		The Y-coordinate of the point in space.
	 * @return	This point.
	 */
	public static inline function get(X:Float = 0, Y:Float = 0):FlxPoint
	{
		var point = _pool.get().set(X, Y);
		point._inPool = false;
		return point;
	}

	/**
	 * Recycle or create a new FlxPoint which will automatically be released
	 * to the pool when passed into a flixel function.
	 *
	 * @param	X		The X-coordinate of the point in space.
	 * @param	Y		The Y-coordinate of the point in space.
	 * @return	This point.
	 */
	public static inline function weak(X:Float = 0, Y:Float = 0):FlxPoint
	{
		var point = get(X, Y);
		point._weak = true;
		return point;
	}

	public var x(default, set):Float = 0;
	public var y(default, set):Float = 0;

	/**
	 * The horizontal component of the unit point
	 */
	public var dx(get, never):Float;

	/**
	 * The vertical component of the unit point
	 */
	public var dy(get, never):Float;

	/**
	 * Length of the point
	 */
	public var length(get, set):Float;

	/**
	 * Length of the point squared
	 */
	public var lengthSquared(get, never):Float;

	/**
	 * The angle formed by the point with the horizontal axis (in degrees)
	 */
	public var degrees(get, set):Float;

	/**
	 * The angle formed by the point with the horizontal axis (in radians)
	 */
	public var radians(get, set):Float;

	/**
	 * The horizontal component of the right normal of the point
	 */
	public var rx(get, never):Float;

	/**
	 * The vertical component of the right normal of the point
	 */
	public var ry(get, never):Float;

	/**
	 * The horizontal component of the left normal of the point
	 */
	public var lx(get, never):Float;

	/**
	 * The vertical component of the left normal of the point
	 */
	public var ly(get, never):Float;

	var _weak:Bool = false;
	var _inPool:Bool = false;

	@:keep
	public function new(X:Float = 0, Y:Float = 0)
	{
		set(X, Y);
	}

	/**
	 * Add this FlxPoint to the recycling pool.
	 */
	public function put():Void
	{
		if (!_inPool)
		{
			_inPool = true;
			_weak = false;
			_pool.putUnsafe(this);
		}
	}

	/**
	 * Add this FlxPoint to the recycling pool if it's a weak reference (allocated via weak()).
	 */
	public inline function putWeak():Void
	{
		if (_weak)
		{
			put();
		}
	}

	/**
	 * Set the coordinates of this point.
	 *
	 * @param	X	The X-coordinate of the point in space.
	 * @param	Y	The Y-coordinate of the point in space.
	 * @return	This point.
	 */
	public function set(X:Float = 0, Y:Float = 0):FlxPoint
	{
		x = X;
		y = Y;
		return this;
	}

	/**
	 * Adds to the coordinates of this point.
	 *
	 * @param	X	Amount to add to x
	 * @param	Y	Amount to add to y
	 * @return	This point.
	 */
	public inline function add(X:Float = 0, Y:Float = 0):FlxPoint
	{
		x += X;
		y += Y;
		return this;
	}

	/**
	 * Adds the coordinates of another point to the coordinates of this point.
	 *
	 * @param	point	The point to add to this point
	 * @return	This point.
	 */
	public function addPoint(point:FlxPoint):FlxPoint
	{
		addPointWeak(point);
		point.putWeak();
		return this;
	}

	/**
	 * Adds the coordinates of another point to the coordinates of this point.
	 * Meant for internal use, does not call putWeak.
	 *
	 * @param	point	The point to add to this point
	 * @return	This point.
	 */
	inline function addPointWeak(point:FlxPoint):FlxPoint
	{
		x += point.x;
		y += point.y;
		return this;
	}

	/**
	 * Subtracts from the coordinates of this point.
	 *
	 * @param	X	Amount to subtract from x
	 * @param	Y	Amount to subtract from y
	 * @return	This point.
	 */
	public inline function subtract(X:Float = 0, Y:Float = 0):FlxPoint
	{
		x -= X;
		y -= Y;
		return this;
	}

	/**
	 * Subtracts the coordinates of another point from the coordinates of this point.
	 *
	 * @param	point	The point to subtract from this point
	 * @return	This point.
	 */
	public function subtractPoint(point:FlxPoint):FlxPoint
	{
		subtractPointWeak(point);
		point.putWeak();
		return this;
	}

	/**
	 * Subtracts the coordinates of another point from the coordinates of this point.
	 * Meant for internal use, does not call putWeak.
	 *
	 * @param	point	The point to subtract from this point
	 * @return	This point.
	 */
	inline function subtractPointWeak(point:FlxPoint):FlxPoint
	{
		x -= point.x;
		y -= point.y;
		return this;
	}

	/**
	 * Scale this point.
	 *
	 * @param	x - scale x coefficient
	 * @param	y - scale y coefficient, if omitted, x is used
	 * @return	scaled point
	 * @since   4.1.0
	 */
	public function scale(x:Float, ?y:Float):FlxPoint
	{
		if (y == null)
			y = x;

		this.x *= x;
		this.y *= y;
		return this;
	}

	/**
	 * Scale this point by another point.
	 *
	 * @param	point	The x and y scale coefficient
	 * @return	scaled point
	 */
	public function scalePoint(point:FlxPoint):FlxPoint
	{
		scale(point.x, point.y);
		point.putWeak();
		return this;
	}

	/**
	 * Returns scaled copy of this point.
	 *
	 * @param	k	scale coefficient
	 * @return	scaled point
	 */
	public function scaleNew(k:Float):FlxPoint
	{
		return clone().scale(k);
	}

	/**
	 * Return new point which equals to sum of this point and passed p point.
	 *
	 * @param	p	point to add
	 * @return	addition result
	 */
	public function addNew(p:FlxPoint):FlxPoint
	{
		return clone().addPoint(p);
	}

	/**
	 * Returns new point which is result of subtraction of p point from this point.
	 *
	 * @param	p	point to subtract
	 * @return	subtraction result
	 */
	public function subtractNew(p:FlxPoint):FlxPoint
	{
		return clone().subtractPoint(p);
	}

	/**
	 * Helper function, just copies the values from the specified point.
	 *
	 * @param	point	Any FlxPoint.
	 * @return	A reference to itself.
	 */
	public inline function copyFrom(point:FlxPoint):FlxPoint
	{
		x = point.x;
		y = point.y;
		point.putWeak();
		return this;
	}

	/**
	 * Helper function, just copies the values from this point to the specified point.
	 *
	 * @param	Point	Any FlxPoint.
	 * @return	A reference to the altered point parameter.
	 */
	public function copyTo(?point:FlxPoint):FlxPoint
	{
		if (point == null)
		{
			point = FlxPoint.get();
		}
		point.x = x;
		point.y = y;
		return point;
	}

	/**
	 * Copies this point.
	 *
	 * @param	p	optional point to copy this point to
	 * @return	copy of this point
	 */
	public function clone(?p:FlxPoint):FlxPoint
	{
		return copyTo(p);
	}

	/**
	 * Helper function, just copies the values from the specified Flash point.
	 *
	 * @param	Point	Any Point.
	 * @return	A reference to itself.
	 */
	public inline function copyFromFlash(FlashPoint:Point):FlxPoint
	{
		x = FlashPoint.x;
		y = FlashPoint.y;
		return this;
	}

	/**
	 * Helper function, just copies the values from this point to the specified Flash point.
	 *
	 * @param	Point	Any Point.
	 * @return	A reference to the altered point parameter.
	 */
	public inline function copyToFlash(FlashPoint:Point):Point
	{
		if (FlashPoint == null)
		{
			FlashPoint = new Point();
		}

		FlashPoint.x = x;
		FlashPoint.y = y;
		return FlashPoint;
	}

	/**
	 * Helper function, just increases the values of the specified Flash point by the values of this point.
	 *
	 * @param	Point	Any Point.
	 * @return	A reference to the altered point parameter.
	 */
	public inline function addToFlash(FlashPoint:Point):Point
	{
		FlashPoint.x += x;
		FlashPoint.y += y;

		return FlashPoint;
	}

	/**
	 * Helper function, just decreases the values of the specified Flash point by the values of this point.
	 *
	 * @param	Point	Any Point.
	 * @return	A reference to the altered point parameter.
	 */
	public inline function subtractFromFlash(FlashPoint:Point):Point
	{
		FlashPoint.x -= x;
		FlashPoint.y -= y;

		return FlashPoint;
	}

	/**
	 * Returns true if this point is within the given rectangular block
	 *
	 * @param	RectX		The X value of the region to test within
	 * @param	RectY		The Y value of the region to test within
	 * @param	RectWidth	The width of the region to test within
	 * @param	RectHeight	The height of the region to test within
	 * @return	True if the point is within the region, otherwise false
	 */
	public inline function inCoords(RectX:Float, RectY:Float, RectWidth:Float, RectHeight:Float):Bool
	{
		return FlxMath.pointInCoordinates(x, y, RectX, RectY, RectWidth, RectHeight);
	}

	/**
	 * Returns true if this point is within the given rectangular block
	 *
	 * @param	Rect	The FlxRect to test within
	 * @return	True if pointX/pointY is within the FlxRect, otherwise false
	 */
	public inline function inRect(Rect:FlxRect):Bool
	{
		return FlxMath.pointInFlxRect(x, y, Rect);
	}

	/**
	 * Calculate the distance to another point.
	 *
	 * @param 	AnotherPoint	A FlxPoint object to calculate the distance to.
	 * @return	The distance between the two points as a Float.
	 */
	public function distanceTo(point:FlxPoint):Float
	{
		var dx:Float = x - point.x;
		var dy:Float = y - point.y;
		point.putWeak();
		return FlxMath.vectorLength(dx, dy);
	}

	/**
	 * Calculates the angle from this to another point.
	 * If the point is straight right of this, 0 is returned.
	 * @since 5.0.0
	 *
	 * @param	point	The other point.
	 * @return	The angle, in radians, between -PI and PI
	 */
	public function radiansTo(point:FlxPoint):Float
	{
		return FlxAngle.radiansFromOrigin(point.x - x, point.y - y);
	}

	/**
	 * Calculates the angle from another point to this.
	 * If this is straight right of the point, 0 is returned.
	 * @since 5.0.0
	 *
	 * @param	point	The other point.
	 * @return	The angle, in radians, between -PI and PI
	 */
	public function radiansFrom(point:FlxPoint):Float
	{
		return point.radiansTo(this);
	}

	/**
	 * Calculates the angle from this to another point.
	 * If the point is straight right of this, 0 is returned.
	 * @since 5.0.0
	 *
	 * @param	point	The other point.
	 * @return	The angle, in degrees, between -180 and 180
	 */
	public function degreesTo(point:FlxPoint):Float
	{
		return FlxAngle.degreesFromOrigin(point.x - x, point.y - y);
	}

	/**
	 * Calculates the angle from another point to this.
	 * If this is straight right of the point, 0 is returned.
	 * @since 5.0.0
	 *
	 * @param	point	The other point.
	 * @return	The angle, in degrees, between -180 and 180
	 */
	public function degreesFrom(point:FlxPoint):Float
	{
		return point.degreesTo(this);
	}

	/**
	 * Rounds x and y using Math.floor()
	 */
	public inline function floor():FlxPoint
	{
		x = Math.floor(x);
		y = Math.floor(y);
		return this;
	}

	/**
	 * Rounds x and y using Math.ceil()
	 */
	public inline function ceil():FlxPoint
	{
		x = Math.ceil(x);
		y = Math.ceil(y);
		return this;
	}

	/**
	 * Rounds x and y using Math.round()
	 */
	public inline function round():FlxPoint
	{
		x = Math.round(x);
		y = Math.round(y);
		return this;
	}

	/**
	 * Rotates this point clockwise in 2D space around another point by the given angle.
	 *
	 * @param   Pivot   The pivot you want to rotate this point around
	 * @param   Angle   Rotate the point by this many degrees clockwise.
	 * @return  A FlxPoint containing the coordinates of the rotated point.
	 */
	public function rotate(Pivot:FlxPoint, Angle:Float):FlxPoint
	{
		var radians:Float = Angle * FlxAngle.TO_RAD;
		var sin:Float = FlxMath.fastSin(radians);
		var cos:Float = FlxMath.fastCos(radians);

		var dx:Float = x - Pivot.x;
		var dy:Float = y - Pivot.y;
		x = cos * dx - sin * dy + Pivot.x;
		y = sin * dx + cos * dy + Pivot.y;

		Pivot.putWeak();
		return this;
	}

	/**
	 * Rotates this point clockwise in 2D space around another point by the given radians.
	 * Note: To rotate a point around 0,0 you can use `p.radians += angle`
	 * @since 5.0.0
	 *
	 * @param	pivot	The pivot you want to rotate this point around
	 * @param	radians	Rotate the point by this many radians clockwise.
	 * @return	A FlxPoint containing the coordinates of the rotated point.
	 */
	public function pivotRadians(pivot:FlxPoint, radians:Float):FlxPoint
	{
		_point1.copyFrom(this).subtractPoint(pivot);
		_point1.radians += radians;
		set(_point1.x + pivot.x, _point1.y + pivot.y);
		pivot.putWeak();
		return this;
	}

	/**
	 * Rotates this point clockwise in 2D space around another point by the given degrees.
	 * Note: To rotate a point around 0,0 you can use `p.degrees += angle`
	 * @since 5.0.0
	 *
	 * @param	pivot	The pivot you want to rotate this point around
	 * @param	degrees	Rotate the point by this many degrees clockwise.
	 * @return	A FlxPoint containing the coordinates of the rotated point.
	 */
	public function pivotDegrees(pivot:FlxPoint, degrees:Float):FlxPoint
	{
		return pivotRadians(pivot, degrees * FlxAngle.TO_RAD);
	}

	/**
	 * Calculates the angle between this and another point. 0 degrees points straight up.
	 *
	 * @param   point   The other point.
	 * @return  The angle in degrees, between -180 and 180.
	 */
	public function angleBetween(point:FlxPoint):Float
	{
		var x:Float = point.x - x;
		var y:Float = point.y - y;
		var angle:Float = 0;

		if ((x != 0) || (y != 0))
		{
			var c1:Float = Math.PI * 0.25;
			var c2:Float = 3 * c1;
			var ay:Float = (y < 0) ? -y : y;

			if (x >= 0)
			{
				angle = c1 - c1 * ((x - ay) / (x + ay));
			}
			else
			{
				angle = c2 - c1 * ((x + ay) / (ay - x));
			}
			angle = ((y < 0) ? -angle : angle) * FlxAngle.TO_DEG;

			if (angle > 90)
			{
				angle = angle - 270;
			}
			else
			{
				angle += 90;
			}
		}

		point.putWeak();
		return angle;
	}

	/**
	 * Short for dot product.
	 *
	 * @param	p	point to multiply
	 * @return	dot product of two points
	 */
	public function dot(p:FlxPoint):Float
	{
		return dotProduct(p);
	}

	/**
	 * Dot product between two points.
	 *
	 * @param	p	point to multiply
	 * @return	dot product of two points
	 */
	public function dotProduct(p:FlxPoint):Float
	{
		var dp = dotProductWeak(p);
		p.putWeak();
		return dp;
	}

	/**
	 * Dot product between two points.
	 * Meant for internal use, does not call putWeak.
	 *
	 * @param	p	point to multiply
	 * @return	dot product of two points
	 */
	public function dotProductWeak(p:FlxPoint):Float
	{
		return x * p.x + y * p.y;
	}

	/**
	 * Dot product of points with normalization of the second point.
	 *
	 * @param	p	point to multiply
	 * @return	dot product of two points
	 */
	public function dotProdWithNormalizing(p:FlxPoint):Float
	{
		var normalized:FlxPoint = p.clone(_point1).normalize();
		p.putWeak();
		return dotProductWeak(normalized);
	}

	/**
	 * Check the perpendicularity of two points.
	 *
	 * @param	p	point to check
	 * @return	true - if they are perpendicular
	 */
	public function isPerpendicular(p:FlxPoint):Bool
	{
		return Math.abs(dotProduct(p)) < EPSILON_SQUARED;
	}

	/**
	 * Find the length of cross product between two points.
	 *
	 * @param	p	point to multiply
	 * @return	the length of cross product of two points
	 */
	public function crossProductLength(p:FlxPoint):Float
	{
		var cp = crossProductLengthWeak(p);
		p.putWeak();
		return cp;
	}

	/**
	 * Find the length of cross product between two points.
	 * Meant for internal use, does not call putWeak.
	 *
	 * @param	p	point to multiply
	 * @return	the length of cross product of two points
	 */
	public function crossProductLengthWeak(p:FlxPoint):Float
	{
		return x * p.y - y * p.x;
	}

	/**
	 * Check for parallelism of two points.
	 *
	 * @param	p	point to check
	 * @return	true - if they are parallel
	 */
	public function isParallel(p:FlxPoint):Bool
	{
		var pp = isParallelWeak(p);
		p.putWeak();
		return pp;
	}

	/**
	 * Check for parallelism of two points.
	 * Meant for internal use, does not call putWeak.
	 *
	 * @param	p	point to check
	 * @return	true - if they are parallel
	 */
	public function isParallelWeak(p:FlxPoint):Bool
	{
		return Math.abs(crossProductLengthWeak(p)) < EPSILON_SQUARED;
	}

	/**
	 * Check if this point has zero length.
	 *
	 * @return	true - if the point is zero
	 */
	public function isZero():Bool
	{
		return Math.abs(x) < EPSILON && Math.abs(y) < EPSILON;
	}

	/**
	 * point reset
	 */
	public function zero():FlxPoint
	{
		x = y = 0;
		return this;
	}

	/**
	 * Normalization of the point (reduction to unit length)
	 */
	public function normalize():FlxPoint
	{
		if (isZero())
		{
			return this;
		}
		return scale(1 / length);
	}

	/**
	 * Check the point for unit length
	 */
	public function isNormalized():Bool
	{
		return Math.abs(lengthSquared - 1) < EPSILON_SQUARED;
	}

	/**
	 * Rotate the point for a given angle.
	 *
	 * @param	rads	angle to rotate
	 * @return	rotated point
	 */
	public function rotateByRadians(rads:Float):FlxPoint
	{
		var s:Float = Math.sin(rads);
		var c:Float = Math.cos(rads);
		var tempX:Float = x;

		x = tempX * c - y * s;
		y = tempX * s + y * c;

		return this;
	}

	/**
	 * Rotate the point for a given angle.
	 *
	 * @param	degs	angle to rotate
	 * @return	rotated point
	 */
	public function rotateByDegrees(degs:Float):FlxPoint
	{
		return rotateByRadians(degs * FlxAngle.TO_RAD);
	}

	/**
	 * Rotate the point with the values of sine and cosine of the angle of rotation.
	 *
	 * @param	sin	the value of sine of the angle of rotation
	 * @param	cos	the value of cosine of the angle of rotation
	 * @return	rotated point
	 */
	public function rotateWithTrig(sin:Float, cos:Float):FlxPoint
	{
		var tempX:Float = x;
		x = tempX * cos - y * sin;
		y = tempX * sin + y * cos;
		return this;
	}

	/**
	 * Sets the polar coordinates of the point
	 *
	 * @param	length	The length to set the point
	 * @param	radians	The angle to set the point, in radians
	 * @return	The rotated point
	 * @since	4.10.0
	 */
	public function setPolarRadians(length:Float, radians:Float):FlxPoint
	{
		x = length * Math.cos(radians);
		y = length * Math.sin(radians);
		return this;
	}

	/**
	 * Sets the polar coordinates of the point
	 *
	 * @param	length	The length to set the point
	 * @param	degrees	The angle to set the point, in degrees
	 * @return	The rotated point
	 * @since	4.10.0
	 */
	public function setPolarDegrees(length:Float, degrees:Float):FlxPoint
	{
		return setPolarRadians(length, degrees * FlxAngle.TO_RAD);
	}

	/**
	 * Right normal of the point
	 */
	public function rightNormal(?p:FlxPoint):FlxPoint
	{
		if (p == null)
		{
			p = get();
		}
		p.set(-y, x);
		return p;
	}

	/**
	 * Left normal of the point
	 */
	public function leftNormal(?p:FlxPoint):FlxPoint
	{
		if (p == null)
		{
			p = get();
		}
		p.set(y, -x);
		return p;
	}

	/**
	 * Change direction of the point to opposite
	 */
	public function negate():FlxPoint
	{
		x *= -1;
		y *= -1;
		return this;
	}

	public function negateNew():FlxPoint
	{
		return clone().negate();
	}

	/**
	 * The projection of this point to point that is passed as an argument
	 * (without modifying the original point!).
	 *
	 * @param	p     point to project
	 * @param	proj  optional argument - result point
	 * @return	projection of the point
	 */
	public function projectTo(p:FlxPoint, ?proj:FlxPoint):FlxPoint
	{
		var dp:Float = dotProductWeak(p);
		var lenSq:Float = p.lengthSquared;

		if (proj == null)
		{
			proj = get();
		}

		proj.set(dp * p.x / lenSq, dp * p.y / lenSq);
		p.putWeak();
		return proj;
	}

	/**
	 * Projecting this point on the normalized point p.
	 *
	 * @param	p     this point has to be normalized, ie have unit length
	 * @param	proj  optional argument - result point
	 * @return	projection of the point
	 */
	public function projectToNormalized(p:FlxPoint, ?proj:FlxPoint):FlxPoint
	{
		proj = projectToNormalizedWeak(p, proj);
		p.putWeak();
		return proj;
	}

	/**
	 * Projecting this point on the normalized point p.
	 * Meant for internal use, does not call putWeak.
	 *
	 * @param	p     this point has to be normalized, ie have unit length
	 * @param	proj  optional argument - result point
	 * @return	projection of the point
	 */
	public function projectToNormalizedWeak(p:FlxPoint, ?proj:FlxPoint):FlxPoint
	{
		var dp:Float = dotProductWeak(p);

		if (proj == null)
		{
			proj = get();
		}

		return proj.set(dp * p.x, dp * p.y);
	}

	/**
	 * Dot product of left the normal point and point p.
	 */
	public function perpProduct(p:FlxPoint):Float
	{
		var pp:Float = perpProductWeak(p);
		p.putWeak();
		return pp;
	}

	/**
	 * Dot product of left the normal point and point p.
	 * Meant for internal use, does not call putWeak.
	 */
	public function perpProductWeak(p:FlxPoint):Float
	{
		return lx * p.x + ly * p.y;
	}

	/**
	 * Find the ratio between the perpProducts of this point and p point. This helps to find the intersection point.
	 *
	 * @param	a  start point of the point
	 * @param	b  start point of the p point
	 * @param	p  the second point
	 * @return	the ratio between the perpProducts of this point and p point
	 */
	public function ratio(a:FlxPoint, b:FlxPoint, p:FlxPoint):Float
	{
		var r = ratioWeak(a, b, p);
		a.putWeak();
		b.putWeak();
		p.putWeak();
		return r;
	}

	/**
	 * Find the ratio between the perpProducts of this point and p point. This helps to find the intersection point.
	 * Meant for internal use, does not call putWeak.
	 *
	 * @param	a  start point of the point
	 * @param	b  start point of the p point
	 * @param	p  the second point
	 * @return	the ratio between the perpProducts of this point and p point
	 */
	public function ratioWeak(a:FlxPoint, b:FlxPoint, p:FlxPoint):Float
	{
		if (isParallelWeak(p))
			return Math.NaN;
		if (lengthSquared < EPSILON_SQUARED || p.lengthSquared < EPSILON_SQUARED)
			return Math.NaN;

		_point1 = b.clone(_point1);
		_point1.subtract(a.x, a.y);

		return _point1.perpProductWeak(p) / perpProductWeak(p);
	}

	/**
	 * Finding the point of intersection of points.
	 *
	 * @param	a  start point of the point
	 * @param	b  start point of the p point
	 * @param	p  the second point
	 * @return	the point of intersection of points
	 */
	public function findIntersection(a:FlxPoint, b:FlxPoint, p:FlxPoint, ?intersection:FlxPoint):FlxPoint
	{
		var t:Float = ratioWeak(a, b, p);

		if (intersection == null)
		{
			intersection = get();
		}

		if (Math.isNaN(t))
		{
			intersection.set(Math.NaN, Math.NaN);
		}
		else
		{
			intersection.set(a.x + t * x, a.y + t * y);
		}

		a.putWeak();
		b.putWeak();
		p.putWeak();
		return intersection;
	}

	/**
	 * Finding the point of intersection of points if it is in the "bounds" of the points.
	 *
	 * @param	a  start point of the point
	 * @param	b  start point of the p point
	 * @param	p  the second point
	 * @return	the point of intersection of points if it is in the "bounds" of the points
	 */
	public function findIntersectionInBounds(a:FlxPoint, b:FlxPoint, p:FlxPoint, ?intersection:FlxPoint):FlxPoint
	{
		if (intersection == null)
		{
			intersection = get();
		}

		var t1:Float = ratioWeak(a, b, p);
		var t2:Float = p.ratioWeak(b, a, this);
		if (!Math.isNaN(t1) && !Math.isNaN(t2) && t1 > 0 && t1 <= 1 && t2 > 0 && t2 <= 1)
		{
			intersection.set(a.x + t1 * x, a.y + t1 * y);
		}
		else
		{
			intersection.set(Math.NaN, Math.NaN);
		}

		a.putWeak();
		b.putWeak();
		p.putWeak();
		return intersection;
	}

	/**
	 * Limit the length of this point.
	 *
	 * @param	max  maximum length of this point
	 */
	public function truncate(max:Float):FlxPoint
	{
		length = Math.min(max, length);
		return this;
	}

	/**
	 * Get the angle between points (in radians).
	 *
	 * @param	p   second point, which we find the angle
	 * @return	the angle in radians
	 */
	public function radiansBetween(p:FlxPoint):Float
	{
		var rads = Math.acos(dotProductWeak(p) / (length * p.length));
		p.putWeak();
		return rads;
	}

	/**
	 * The angle between points (in degrees).
	 *
	 * @param	p   second point, which we find the angle
	 * @return	the angle in degrees
	 */
	public function degreesBetween(p:FlxPoint):Float
	{
		return radiansBetween(p) * FlxAngle.TO_DEG;
	}

	/**
	 * The sign of half-plane of point with respect to the point through the a and b points.
	 *
	 * @param	a  start point of the wall-point
	 * @param	b  end point of the wall-point
	 */
	public function sign(a:FlxPoint, b:FlxPoint):Int
	{
		var signFl:Float = (a.x - x) * (b.y - y) - (a.y - y) * (b.x - x);
		a.putWeak();
		b.putWeak();
		if (signFl == 0)
		{
			return 0;
		}
		return Math.round(signFl / Math.abs(signFl));
	}

	/**
	 * The distance between points
	 */
	public function dist(p:FlxPoint):Float
	{
		return Math.sqrt(distSquared(p));
	}

	/**
	 * The squared distance between points
	 */
	public function distSquared(p:FlxPoint):Float
	{
		var dx:Float = p.x - x;
		var dy:Float = p.y - y;
		p.putWeak();
		return dx * dx + dy * dy;
	}

	/**
	 * Reflect the point with respect to the normal of the "wall".
	 *
	 * @param	normal      left normal of the "wall". It must be normalized (no checks)
	 * @param	bounceCoeff bounce coefficient (0 <= bounceCoeff <= 1)
	 * @return	reflected point (angle of incidence equals to angle of reflection)
	 */
	public function bounce(normal:FlxPoint, bounceCoeff:Float = 1):FlxPoint
	{
		var d:Float = (1 + bounceCoeff) * dotProductWeak(normal);
		x -= d * normal.x;
		y -= d * normal.y;
		normal.putWeak();
		return this;
	}

	/**
	 * Reflect the point with respect to the normal. This operation takes "friction" into account.
	 *
	 * @param	normal      left normal of the "wall". It must be normalized (no checks)
	 * @param	bounceCoeff bounce coefficient (0 <= bounceCoeff <= 1)
	 * @param	friction    friction coefficient
	 * @return	reflected point
	 */
	public function bounceWithFriction(normal:FlxPoint, bounceCoeff:Float = 1, friction:Float = 0):FlxPoint
	{
		var p1:FlxPoint = projectToNormalizedWeak(normal.rightNormal(_point3), _point1);
		var p2:FlxPoint = projectToNormalizedWeak(normal, _point2);
		var bounceX:Float = -p2.x;
		var bounceY:Float = -p2.y;
		var frictionX:Float = p1.x;
		var frictionY:Float = p1.y;
		x = bounceX * bounceCoeff + frictionX * friction;
		y = bounceY * bounceCoeff + frictionY * friction;
		normal.putWeak();
		return this;
	}

	/**
	 * Checking if this is a valid point.
	 *
	 * @return	true - if the point is valid
	 */
	public function isValid():Bool
	{
		return !Math.isNaN(x) && !Math.isNaN(y) && Math.isFinite(x) && Math.isFinite(y);
	}

	/**
	 * Function to get a `FlxVector` from this `FlxPoint`
	 * @since 4.3.0
	 */
	@:deprecated("The `toVector` method is deprecated, FlxPoints can be casted to FlxVectors implicitly")
	public inline function toVector():FlxVector
	{
		return FlxVector.get(x, y);
	}

	/**
	 * Function to compare this FlxPoint to another.
	 *
	 * @param	point  The other FlxPoint to compare to this one.
	 * @return	True if the FlxPoints have the same x and y value, false otherwise.
	 */
	public inline function equals(point:FlxPoint):Bool
	{
		var result = FlxMath.equal(x, point.x) && FlxMath.equal(y, point.y);
		point.putWeak();
		return result;
	}

	/**
	 * Necessary for IFlxDestroyable.
	 */
	public function destroy() {}

	/**
	 * Applies transformation matrix to this point
	 * @param	matrix	transformation matrix
	 * @return	transformed point
	 */
	public inline function transform(matrix:Matrix):FlxPoint
	{
		var x1:Float = x * matrix.a + y * matrix.c + matrix.tx;
		var y1:Float = x * matrix.b + y * matrix.d + matrix.ty;

		return set(x1, y1);
	}

	/**
	 * Convert object to readable string name. Useful for debugging, save games, etc.
	 */
	public inline function toString():String
	{
		return FlxStringUtil.getDebugString([LabelValuePair.weak("x", x), LabelValuePair.weak("y", y)]);
	}

	/**
	 * Necessary for FlxCallbackPoint.
	 */
	function set_x(Value:Float):Float
	{
		return x = Value;
	}

	/**
	 * Necessary for FlxCallbackPoint.
	 */
	function set_y(Value:Float):Float
	{
		return y = Value;
	}

	function get_dx():Float
	{
		if (isZero())
			return 0;

		return x / length;
	}

	function get_dy():Float
	{
		if (isZero())
			return 0;

		return y / length;
	}

	function get_length():Float
	{
		return Math.sqrt(lengthSquared);
	}

	function set_length(l:Float):Float
	{
		if (!isZero())
		{
			var a:Float = radians;
			x = l * Math.cos(a);
			y = l * Math.sin(a);
		}
		return l;
	}

	function get_lengthSquared():Float
	{
		return x * x + y * y;
	}

	function get_degrees():Float
	{
		return radians * FlxAngle.TO_DEG;
	}

	function set_degrees(degs:Float):Float
	{
		radians = degs * FlxAngle.TO_RAD;
		return degs;
	}

	function get_radians():Float
	{
		return FlxAngle.radiansFromOrigin(x, y);
	}

	function set_radians(rads:Float):Float
	{
		var len:Float = length;

		x = len * Math.cos(rads);
		y = len * Math.sin(rads);
		return rads;
	}

	function get_rx():Float
	{
		return -y;
	}

	function get_ry():Float
	{
		return x;
	}

	function get_lx():Float
	{
		return y;
	}

	function get_ly():Float
	{
		return -x;
	}

	static function get_pool():IFlxPool<FlxPoint>
	{
		return _pool;
	}
}

/**
 * A FlxPoint that calls a function when set_x(), set_y() or set() is called. Used in FlxSpriteGroup.
 * IMPORTANT: Calling set(x, y); is MUCH FASTER than setting x and y separately. Needs to be destroyed unlike simple FlxPoints!
 */
class FlxCallbackPoint extends FlxPoint
{
	var _setXCallback:FlxPoint->Void;
	var _setYCallback:FlxPoint->Void;
	var _setXYCallback:FlxPoint->Void;

	/**
	 * If you only specify one callback function, then the remaining two will use the same.
	 *
	 * @param	setXCallback	Callback for set_x()
	 * @param	setYCallback	Callback for set_y()
	 * @param	setXYCallback	Callback for set()
	 */
	public function new(setXCallback:FlxPoint->Void, ?setYCallback:FlxPoint->Void, ?setXYCallback:FlxPoint->Void)
	{
		super();

		_setXCallback = setXCallback;
		_setYCallback = setXYCallback;
		_setXYCallback = setXYCallback;

		if (_setXCallback != null)
		{
			if (_setYCallback == null)
				_setYCallback = setXCallback;
			if (_setXYCallback == null)
				_setXYCallback = setXCallback;
		}
	}

	override public function set(X:Float = 0, Y:Float = 0):FlxCallbackPoint
	{
		super.set(X, Y);
		if (_setXYCallback != null)
			_setXYCallback(this);
		return this;
	}

	override function set_x(Value:Float):Float
	{
		super.set_x(Value);
		if (_setXCallback != null)
			_setXCallback(this);
		return Value;
	}

	override function set_y(Value:Float):Float
	{
		super.set_y(Value);
		if (_setYCallback != null)
			_setYCallback(this);
		return Value;
	}

	override public function destroy():Void
	{
		super.destroy();
		_setXCallback = null;
		_setYCallback = null;
		_setXYCallback = null;
	}

	override public function put():Void {} // don't pool FlxCallbackPoints
}
