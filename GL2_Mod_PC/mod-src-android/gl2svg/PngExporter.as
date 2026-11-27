package gl2svg
{
   import flash.display.BitmapData;
   import flash.display.DisplayObject;
   import flash.display.Stage;
   import flash.geom.ColorTransform;
   import flash.geom.Matrix;
   import flash.geom.Rectangle;
   import flash.utils.ByteArray;
   
   public class PngExporter
   {
      
      public var lastWidth:int;
      
      public var lastHeight:int;
      
      private static var fixedRect:Rectangle;
      
      private static var fixedTarget:DisplayObject;
      
      public function PngExporter()
      {
         super();
      }
      
      public function exportCharacter(param1:DisplayObject, param2:int = 2048) : ByteArray
      {
         var b:Rectangle;
         var s:Number;
         var matrix:Matrix;
         var ct:ColorTransform;
         var d:DisplayObject;
         var bitmap:BitmapData;
         var target:DisplayObject = param1;
         var maxSize:int = param2;
         if(!target || !target.parent || !target.stage)
         {
            throw new Error("Character is not on stage.");
         }
         if(maxSize < 16 || maxSize > 4096)
         {
            throw new Error("PNG size must be 16..4096.");
         }
         b = this.fixedBounds(target);
         if(b.isEmpty() || !isFinite(b.width) || !isFinite(b.height))
         {
            throw new Error("Invalid fixed canvas bounds.");
         }
         s = maxSize / Math.max(b.width,b.height);
         this.lastWidth = Math.max(1,Math.ceil(b.width * s));
         this.lastHeight = Math.max(1,Math.ceil(b.height * s));
         matrix = target.transform.matrix.clone();
         matrix.translate(-b.x,-b.y);
         matrix.scale(s,s);
         ct = new ColorTransform();
         d = target;
         while(d)
         {
            ct.concat(d.transform.colorTransform);
            d = d.parent;
         }
         bitmap = new BitmapData(this.lastWidth,this.lastHeight,true,0);
         try
         {
            bitmap.draw(target,matrix,ct,null,null,true);
            if(bitmap.getColorBoundsRect(4278190080,0,false).isEmpty())
            {
               throw new Error("Character rendered empty.");
            }
            return PngWriter.encode(bitmap);
         }
         finally
         {
            bitmap.dispose();
         }
      }
      
      private function fixedBounds(param1:DisplayObject) : Rectangle
      {
         if(fixedRect && fixedTarget === param1)
         {
            return fixedRect;
         }
         var b:Rectangle = param1.getBounds(param1.parent);
         var side:Number;
         if(b.isEmpty() || !isFinite(b.width) || !isFinite(b.height))
         {
            var stage:Stage = param1.stage;
            var w:Number = stage ? stage.stageWidth : 0;
            var h:Number = stage ? stage.stageHeight : 0;
            if(!(w > 0) || !(h > 0))
            {
               w = 500;
               h = 960;
            }
            side = Math.max(w,h);
            b = new Rectangle((w - side) * 0.5,(h - side) * 0.5,side,side);
         }
         else
         {
            side = Math.max(b.width,b.height) * 1.8;
            b = new Rectangle(b.x + (b.width - side) * 0.5,b.y + (b.height - side) * 0.5,side,side);
         }
         fixedRect = b;
         fixedTarget = param1;
         return fixedRect;
      }
   }
}
