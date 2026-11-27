package gl2svg
{
   import flash.display.*;
   import flash.geom.*;
   import flash.utils.ByteArray;
   import flash.utils.Dictionary;
   
   public class PsdExporter
   {
      
      public var lastLayerCount:int = 0;
      
      public var lastGroupCount:int = 0;
      
      public var lastWidth:int = 0;
      
      public var lastHeight:int = 0;
      
      public var lastWarnings:Array = [];
      
      private var root:DisplayObject;
      
      private var placement:Matrix;
      
      private var color:ColorTransform;
      
      private var maskNodes:Dictionary;
      
      private var allocated:Array;
      
      private var pixels:Number;
      
      private var nativeReadback:Boolean;
      
      private var visited:int;
      
      public function PsdExporter()
      {
         super();
      }
      
      public function exportCharacter(param1:DisplayObject, param2:int = 2048) : ByteArray
      {
         var bounds:Rectangle;
         var scale:Number;
         var probe:Shape;
         var merged:BitmapData;
         var composed:BitmapData;
         var node:Object = null;
         var tree:Array = null;
         var bitmap:BitmapData = null;
         var target:DisplayObject = param1;
         var maxSize:int = param2;
         this.lastLayerCount = this.lastGroupCount = 0;
         this.lastWarnings = [];
         this.allocated = [];
         this.pixels = 0;
         this.visited = 0;
         if(!target || !target.parent || !target.stage)
         {
            throw new Error("Character is not on stage.");
         }
         if(maxSize < 16 || maxSize > 4096)
         {
            throw new Error("PSD size must be 16..4096 pixels.");
         }
         bounds = target.getBounds(target.parent);
         if(!isFinite(bounds.x) || !isFinite(bounds.y) || !isFinite(bounds.width) || !isFinite(bounds.height) || bounds.isEmpty())
         {
            throw new Error("Character has no finite bounds.");
         }
         bounds.inflate(Math.max(4,bounds.width * 0.025),Math.max(4,bounds.height * 0.025));
         scale = maxSize / Math.max(bounds.width,bounds.height);
         this.lastWidth = Math.max(1,Math.ceil(bounds.width * scale));
         this.lastHeight = Math.max(1,Math.ceil(bounds.height * scale));
         this.root = target;
         this.placement = target.transform.matrix.clone();
         this.placement.translate(-bounds.x,-bounds.y);
         this.placement.scale(scale,scale);
         this.color = this.combinedColor(target);
         this.maskNodes = new Dictionary(true);
         this.collectMasks(this.root);
         probe = new Shape();
         probe.graphics.beginFill(0);
         probe.graphics.drawRect(0,0,1,1);
         this.nativeReadback = probe.graphics.readGraphicsData(false).length > 0;
         merged = null;
         composed = null;
         try
         {
            merged = this.capture();
            if(merged.getColorBoundsRect(4278190080,0,false).isEmpty())
            {
               throw new Error("Character rendered empty; no PSD saved.");
            }
            node = this.walk(this.root,0,0);
            tree = node ? [node] : [];
            if(this.lastLayerCount < 2)
            {
               throw new Error("Less than 2 separable details found. No flattened PSD was saved.");
            }
            composed = new BitmapData(this.lastWidth,this.lastHeight,true,0);
            this.compose(tree,composed);
            if(!this.equivalent(merged,composed))
            {
               this.lastWarnings.push("Some shared effects differ between editable layers and the original. Compare the hidden reference group.");
            }
            tree.push({
               "name":"ЭТАЛОН — исходный рендер (скрыт)",
               "visible":false,
               "children":[{
                  "name":"Исходный персонаж — только для сравнения",
                  "x":0,
                  "y":0,
                  "bitmap":merged
               }]
            });
            ++this.lastGroupCount;
            return PsdWriter.encode(composed,tree);
         }
         finally
         {
            if(merged)
            {
               merged.dispose();
            }
            if(composed)
            {
               composed.dispose();
            }
            for each(bitmap in this.allocated)
            {
               bitmap.dispose();
            }
            this.allocated = [];
            this.root = null;
            this.maskNodes = null;
         }
      }
      
      private function collectMasks(param1:DisplayObject) : void
      {
         var _loc2_:DisplayObjectContainer = null;
         var _loc3_:Object = null;
         var _loc4_:int = 0;
         if(++this.visited > 20000)
         {
            throw new Error("Character display tree too large.");
         }
         if(param1.mask)
         {
            this.maskNodes[param1.mask] = true;
         }
         if(param1 is DisplayObjectContainer)
         {
            _loc2_ = DisplayObjectContainer(param1);
            for each(_loc3_ in TimelineMasks.resolve(_loc2_))
            {
               this.maskNodes[_loc3_.mask] = true;
            }
            _loc4_ = 0;
            while(_loc4_ < _loc2_.numChildren)
            {
               this.collectMasks(_loc2_.getChildAt(_loc4_));
               _loc4_++;
            }
         }
      }
      
      private function walk(param1:DisplayObject, param2:int, param3:int) : Object
      {
         var label:String;
         var c:DisplayObjectContainer;
         var children:Array;
         var states:Array;
         var parts:Array;
         var hasPaint:Boolean;
         var i:int = 0;
         var child:DisplayObject = null;
         var own:BitmapData = null;
         var part:Object = null;
         var d:DisplayObject = param1;
         var index:int = param2;
         var depth:int = param3;
         if(depth > 60)
         {
            throw new Error("PSD tree nesting too deep.");
         }
         if(!d.visible || d.alpha <= 0 || this.maskNodes[d] || d.width == 0 || d.height == 0)
         {
            return null;
         }
         label = PsdNames.label(d,index);
         c = d as DisplayObjectContainer;
         if(!c || !c.numChildren)
         {
            return this.raster(label);
         }
         children = [];
         states = [];
         parts = [];
         i = 0;
         while(i < c.numChildren)
         {
            child = c.getChildAt(i);
            if(!this.maskNodes[child])
            {
               children.push(child);
               states.push(child.visible);
            }
            i++;
         }
         if(!children.length)
         {
            return this.raster(label);
         }
         hasPaint = false;
         try
         {
            for each(child in children)
            {
               child.visible = false;
            }
            if(this.nativeReadback)
            {
               hasPaint = this.ownsGraphics(d);
            }
            else
            {
               own = this.capture();
               hasPaint = !own.getColorBoundsRect(4278190080,0,false).isEmpty();
               own.dispose();
            }
            if(!hasPaint)
            {
               i = 0;
               while(i < children.length)
               {
                  if(states[i])
                  {
                     child = children[i];
                     child.visible = true;
                     part = this.walk(child,i,depth + 1);
                     child.visible = false;
                     if(part)
                     {
                        parts.push(part);
                     }
                  }
                  i++;
               }
            }
         }
         finally
         {
            i = 0;
            while(i < children.length)
            {
               children[i].visible = states[i];
               i++;
            }
         }
         if(hasPaint)
         {
            this.lastWarnings.push("Mixed own graphics and children retained together: " + label);
            return this.raster(label + " — составная деталь");
         }
         if(!parts.length)
         {
            return null;
         }
         if(parts.length == 1 && (d == this.root || /^instance\d+$/.test(d.name) || d.name == "char" || !d.name || parts[0].name && String(parts[0].name).indexOf("[" + d.name + "]") >= 0))
         {
            return parts[0];
         }
         ++this.lastGroupCount;
         return {
            "name":label,
            "children":parts
         };
      }
      
      private function ownsGraphics(param1:DisplayObject) : Boolean
      {
         var _loc2_:IGraphicsData = null;
         if(!(param1 is Sprite))
         {
            return false;
         }
         for each(_loc2_ in Sprite(param1).graphics.readGraphicsData(false))
         {
            if(_loc2_ is GraphicsPath && Boolean(GraphicsPath(_loc2_).commands) && Boolean(GraphicsPath(_loc2_).commands.length))
            {
               return true;
            }
            if(_loc2_ is GraphicsTrianglePath && Boolean(GraphicsTrianglePath(_loc2_).vertices) && Boolean(GraphicsTrianglePath(_loc2_).vertices.length))
            {
               return true;
            }
         }
         return false;
      }
      
      private function raster(param1:String) : Object
      {
         var rect:Rectangle = null;
         var crop:BitmapData = null;
         var name:String = param1;
         var bitmap:BitmapData = this.capture();
         try
         {
            rect = bitmap.getColorBoundsRect(4278190080,0,false);
            if(rect.isEmpty())
            {
               return null;
            }
            this.pixels += rect.width * rect.height * 4;
            if(this.pixels > 96 * 1024 * 1024)
            {
               throw new Error("PSD detail pixels exceed 96 MiB.");
            }
            if(++this.lastLayerCount > 1600)
            {
               throw new Error("PSD exceeds 1600 detail layers.");
            }
            crop = new BitmapData(rect.width,rect.height,true,0);
            this.allocated.push(crop);
            crop.copyPixels(bitmap,rect,new Point());
            return {
               "name":name,
               "x":int(rect.x),
               "y":int(rect.y),
               "bitmap":crop
            };
         }
         finally
         {
            bitmap.dispose();
         }
      }
      
      private function capture() : BitmapData
      {
         return this.snapshot(this.root,this.lastWidth,this.lastHeight,this.placement,this.color);
      }
      
      protected function snapshot(param1:DisplayObject, param2:int, param3:int, param4:Matrix, param5:ColorTransform) : BitmapData
      {
         var bitmap:BitmapData = null;
         var target:DisplayObject = param1;
         var w:int = param2;
         var h:int = param3;
         var matrix:Matrix = param4;
         var ct:ColorTransform = param5;
         bitmap = new BitmapData(w,h,true,0);
         try
         {
            bitmap.draw(target,matrix,ct,null,null,true);
            return bitmap;
         }
         catch(error:Error)
         {
            bitmap.dispose();
            throw error;
         }
      }
      
      private function compose(param1:Array, param2:BitmapData) : void
      {
         var _loc3_:Object = null;
         for each(_loc3_ in param1)
         {
            if(_loc3_.visible !== false)
            {
               if(_loc3_.children is Array)
               {
                  this.compose(_loc3_.children,param2);
               }
               else
               {
                  param2.draw(_loc3_.bitmap,new Matrix(1,0,0,1,_loc3_.x,_loc3_.y));
               }
            }
         }
      }
      
      private function equivalent(param1:BitmapData, param2:BitmapData) : Boolean
      {
         var _loc6_:uint = 0;
         var _loc7_:uint = 0;
         var _loc8_:Number = Number(NaN);
         var _loc9_:Number = Number(NaN);
         var _loc10_:int = 0;
         var _loc3_:Vector.<uint> = param1.getVector(param1.rect);
         var _loc4_:Vector.<uint> = param2.getVector(param2.rect);
         var _loc5_:int = 0;
         for(; _loc5_ < _loc3_.length; _loc5_++)
         {
            _loc6_ = _loc3_[_loc5_];
            _loc7_ = _loc4_[_loc5_];
            if(_loc6_ != _loc7_)
            {
               _loc8_ = _loc6_ >>> 24;
               _loc9_ = _loc7_ >>> 24;
               if(Math.abs(_loc8_ - _loc9_) > 2)
               {
                  return false;
               }
               _loc10_ = 0;
               while(_loc10_ <= 16)
               {
                  if(Math.abs((_loc6_ >>> _loc10_ & 0xFF) * _loc8_ / 255 - (_loc7_ >>> _loc10_ & 0xFF) * _loc9_ / 255) > 2)
                  {
                     return false;
                  }
                  _loc10_ += 8;
               }
            }
         }
         return true;
      }
      
      private function combinedColor(param1:DisplayObject) : ColorTransform
      {
         var _loc2_:ColorTransform = new ColorTransform();
         var _loc3_:DisplayObject = param1;
         while(_loc3_)
         {
            _loc2_.concat(_loc3_.transform.colorTransform);
            _loc3_ = _loc3_.parent;
         }
         return _loc2_;
      }
   }
}

