package gl2svg
{
   import flash.display.BitmapData;
   import flash.display.DisplayObject;
   import flash.geom.ColorTransform;
   import flash.geom.Matrix;
   import flash.geom.Rectangle;
   import flash.utils.ByteArray;
   
   public class PngExporter
   {
      
      public var lastWidth:int;
      
      public var lastHeight:int;
      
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
         b = target.getBounds(target.parent);
         if(b.isEmpty() || !isFinite(b.width) || !isFinite(b.height))
         {
            throw new Error("Empty character bounds.");
         }
         b.inflate(Math.max(4,b.width * 0.025),Math.max(4,b.height * 0.025));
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
         return null;
      }
   }
}

