package gl2svg
{
   import flash.display.BitmapData;
   import flash.display.DisplayObject;
   import flash.display.PNGEncoderOptions;
   import flash.geom.ColorTransform;
   import flash.geom.Matrix;
   import flash.geom.Point;
   import flash.geom.Rectangle;
   import flash.utils.ByteArray;

   public class PngExporter
   {
      // One common pixel scale for EVERY pose, character and application session.
      // Never derive it from a pose's height, visible pixels, or the first export.
      private static const PIXELS_PER_UNIT:Number = 12.8;
      private static const CANVAS:int = 4096;
      private static const PROBE_SIZE:int = 2048;
      private static const MIN_CHARACTER_LONG_EDGE:int = 2048;
      private static const MARGIN:Number = 128;
      private static const ORIGIN_X:Number = 2048;
      private static const ORIGIN_Y:Number = 3584;
      public var lastWidth:int;
      public var lastHeight:int;

      public function PngExporter() { super(); }

      public function exportCharacter(target:DisplayObject, maxSize:int = 4096) : ByteArray
      {
         if(!target || !target.parent || !target.stage)
         {
            throw new Error("Character is not on stage.");
         }
         this.lastWidth = CANVAS;
         this.lastHeight = CANVAS;
         var oldMask:DisplayObject = target.mask;
         var probe:BitmapData = null;
         var bitmap:BitmapData = null;
         var ct:ColorTransform = new ColorTransform();
         var d:DisplayObject = target;
         while(d)
         {
            ct.concat(d.transform.colorTransform);
            d = d.parent;
         }
         try
         {
            target.mask = null;
            // Strip only the editor's outer pan/zoom. Preserve rotation, mirroring,
            // nonuniform proportions and all transforms INSIDE the character rig.
            var orientation:Matrix = target.transform.matrix.clone();
            var zoom:Number = Math.max(Math.sqrt(orientation.a * orientation.a + orientation.b * orientation.b),
               Math.sqrt(orientation.c * orientation.c + orientation.d * orientation.d));
            if(!isFinite(zoom) || zoom <= 0)
            {
               throw new Error("Invalid character transform.");
            }
            orientation.a /= zoom;
            orientation.b /= zoom;
            orientation.c /= zoom;
            orientation.d /= zoom;
            orientation.tx = 0;
            orientation.ty = 0;
            var bounds:Rectangle = target.getBounds(target);
            if(bounds.isEmpty() || !isFinite(bounds.x) || !isFinite(bounds.y) ||
               !isFinite(bounds.width) || !isFinite(bounds.height))
            {
               throw new Error("Invalid character bounds.");
            }
            bounds = this.transformBounds(bounds,orientation);
            var side:Number = Math.max(bounds.width,bounds.height);
            bounds.inflate(Math.max(2,side * 0.05),Math.max(2,side * 0.05));
            side = Math.max(bounds.width,bounds.height);
            // This probe ONLY detects overflow. It NEVER sets the export scale.
            var probeScale:Number = 1920 / side;
            var probeMatrix:Matrix = new Matrix(orientation.a * probeScale,orientation.b * probeScale,
               orientation.c * probeScale,orientation.d * probeScale,
               1024 - (bounds.x + bounds.width * 0.5) * probeScale,
               1024 - (bounds.y + bounds.height * 0.5) * probeScale);
            probe = new BitmapData(PROBE_SIZE,PROBE_SIZE,true,0);
            probe.draw(target,probeMatrix,ct,null,null,true);
            var ink:Rectangle = probe.getColorBoundsRect(0xFF000000,0,false);
            if(ink.isEmpty()) { throw new Error("Character rendered empty."); }
            var visible:Rectangle = new Rectangle(
               (ink.x - probeMatrix.tx - 2) / probeScale,
               (ink.y - probeMatrix.ty - 2) / probeScale,
               (ink.width + 4) / probeScale,
               (ink.height + 4) / probeScale);
            probe.dispose();
            probe = null;
            var scale:Number = PIXELS_PER_UNIT;
            if(visible.width * scale > CANVAS - MARGIN * 2 ||
               visible.height * scale > CANVAS - MARGIN * 2)
            {
               // Fixed scale + fixed canvas cannot contain arbitrarily large poses.
               // Refuse rather than silently shrinking the head or clipping limbs.
               throw new Error("Pose exceeds fixed-scale 4K canvas. Reduce extreme pose/accessory offsets; export scale was NOT changed.");
            }
            var tx:Number = ORIGIN_X;
            var ty:Number = ORIGIN_Y;
            // Ordinary poses retain the exact same rig origin, including sitting.
            // Only translate a protruding pose if needed to keep its extremities safe.
            // Never enlarge, shrink, stretch or bbox-center compact poses.
            if(visible.left * scale + tx < MARGIN) { tx = MARGIN - visible.left * scale; }
            if(visible.right * scale + tx > CANVAS - MARGIN) { tx = CANVAS - MARGIN - visible.right * scale; }
            if(visible.top * scale + ty < MARGIN) { ty = MARGIN - visible.top * scale; }
            if(visible.bottom * scale + ty > CANVAS - MARGIN) { ty = CANVAS - MARGIN - visible.bottom * scale; }
            var matrix:Matrix = new Matrix(orientation.a * scale,orientation.b * scale,
               orientation.c * scale,orientation.d * scale,tx,ty);
            bitmap = new BitmapData(CANVAS,CANVAS,true,0);
            // Render original vectors at the high pixel scale, never upscale the probe.
            bitmap.draw(target,matrix,ct,null,null,true);
            var rendered:Rectangle = bitmap.getColorBoundsRect(0xFF000000,0,false);
            if(rendered.isEmpty())
            {
               throw new Error("Character rendered empty.");
            }
            if(Math.max(rendered.width,rendered.height) < MIN_CHARACTER_LONG_EDGE)
            {
               // Never silently save a sub-2K character or auto-enlarge just one pose.
               throw new Error("Character is below 2048 pixels at the common fixed scale. This extreme compact pose needs a larger scale for the WHOLE series, not auto-fit.");
            }
            // AIR's native encoder avoids large ActionScript pixel vectors at 4K.
            var output:ByteArray = null;
            try { output = bitmap.encode(bitmap.rect,new PNGEncoderOptions(true)); }
            catch(encoderError:Error) { output = null; }
            // Older/alternative runtimes may not implement the native encoder.
            if(!output || output.length < 8) { output = PngWriter.encode(bitmap); }
            output.position = 0;
            return output;
         }
         finally
         {
            if(probe) { probe.dispose(); }
            if(bitmap) { bitmap.dispose(); }
            target.mask = oldMask;
         }
         return null;
      }

      private function transformBounds(bounds:Rectangle, matrix:Matrix) : Rectangle
      {
         var p1:Point = matrix.transformPoint(new Point(bounds.left,bounds.top));
         var p2:Point = matrix.transformPoint(new Point(bounds.right,bounds.top));
         var p3:Point = matrix.transformPoint(new Point(bounds.left,bounds.bottom));
         var p4:Point = matrix.transformPoint(new Point(bounds.right,bounds.bottom));
         var left:Number = Math.min(p1.x,p2.x,p3.x,p4.x);
         var top:Number = Math.min(p1.y,p2.y,p3.y,p4.y);
         return new Rectangle(left,top,Math.max(p1.x,p2.x,p3.x,p4.x) - left,
            Math.max(p1.y,p2.y,p3.y,p4.y) - top);
      }
   }
}
