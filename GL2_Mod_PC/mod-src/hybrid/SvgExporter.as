package gl2svg
{
   import flash.display.*;
   import flash.geom.*;
   import flash.text.TextField;
   import flash.utils.Dictionary;
   import flash.utils.getQualifiedClassName;
   
   public class SvgExporter
   {
      
      private var defs:Array;
      
      private var warnings:Object;
      
      private var serial:int;
      
      private var nodes:int;
      
      private var paths:int;
      
      private var masks:Dictionary;
      
      private var authoredMasks:Dictionary;
      
      private var maskIds:Dictionary;
      
      private var authoredMaskCount:int;
      
      private var coordinateMode:int = 0;
      
      private var colorMode:int = 2;
      
      private var alphaMode:int = 2;
      
      private var currentColor:ColorTransform = new ColorTransform();
      
      private var currentAlpha:ColorTransform = new ColorTransform();
      
      private var currentPlacement:Matrix = new Matrix();
      
      private var boundLeft:Number = Infinity;
      
      private var boundTop:Number = Infinity;
      
      private var boundRight:Number = -Infinity;
      
      private var boundBottom:Number = -Infinity;
      
      public var lastWarnings:Array = [];
      
      public var lastPathCount:int = 0;
      
      public function SvgExporter()
      {
         super();
      }
      
      public function exportCharacter(param1:DisplayObject) : String
      {
         var _loc4_:String = null;
         var _loc5_:String = null;
         if(!param1 || !param1.stage)
         {
            throw new Error("Character is not on stage.");
         }
         this.defs = [];
         this.warnings = {};
         this.serial = 0;
         this.nodes = 0;
         this.paths = 0;
         this.boundLeft = this.boundTop = Number.POSITIVE_INFINITY;
         this.boundRight = this.boundBottom = Number.NEGATIVE_INFINITY;
         this.warn("AIR readback omits shader fills, triangles and some Flash effects");
         this.masks = new Dictionary(true);
         this.authoredMasks = new Dictionary(true);
         this.maskIds = new Dictionary(true);
         this.authoredMaskCount = 0;
         this.calibrate(param1.stage);
         this.collectMasks(param1);
         var _loc2_:String = this.walk(param1,false,new Dictionary(true));
         if(this.paths == 0)
         {
            throw new Error("AIR returned no vector paths. No SVG was saved.");
         }
         var _loc3_:Rectangle = new Rectangle(this.boundLeft,this.boundTop,this.boundRight - this.boundLeft,this.boundBottom - this.boundTop);
         if(_loc3_.isEmpty() || !this.finiteRect(_loc3_))
         {
            throw new Error("Exported vectors have no finite bounds.");
         }
         _loc3_.inflate(4,4);
         this.lastPathCount = this.paths;
         this.lastWarnings = [];
         for(_loc4_ in this.warnings)
         {
            this.lastWarnings.push(_loc4_);
         }
         this.lastWarnings.sort();
         _loc5_ = "GL2 SVG mod 0.1.3; live SWF vector paths; no PNG tracing; frame=exported-vector-bounds. " + "Source: " + getQualifiedClassName(param1) + "; paths: " + this.paths + "; timeline masks=" + this.authoredMaskCount + "; readback spaces (0=local,1=parent,2=stage): coordinates=" + this.coordinateMode + ", colors=" + this.colorMode + ", alpha=" + this.alphaMode + ".";
         if(this.lastWarnings.length)
         {
            _loc5_ += " Limitations: " + this.lastWarnings.join("; ");
         }
         return "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n" + "<svg xmlns=\"http://www.w3.org/2000/svg\" version=\"1.1\" width=\"" + this.num(_loc3_.width) + "\" height=\"" + this.num(_loc3_.height) + "\" viewBox=\"" + this.num(_loc3_.x) + " " + this.num(_loc3_.y) + " " + this.num(_loc3_.width) + " " + this.num(_loc3_.height) + "\">\n" + "<title>GL2 character</title><desc>" + this.esc(_loc5_) + "</desc>\n" + "<defs>" + this.defs.join("") + "</defs>\n" + _loc2_ + "\n</svg>\n";
      }
      
      private function finiteRect(param1:Rectangle) : Boolean
      {
         return Boolean(isFinite(param1.x)) && Boolean(isFinite(param1.y)) && Boolean(isFinite(param1.width)) && Boolean(isFinite(param1.height));
      }
      
      private function collectMasks(param1:DisplayObject) : void
      {
         var _loc2_:DisplayObjectContainer = null;
         var _loc3_:Object = null;
         var _loc4_:int = 0;
         var _loc5_:DisplayObject = null;
         if(++this.nodes > 20000)
         {
            throw new Error("Character display tree is too large.");
         }
         if(param1.mask)
         {
            this.masks[param1.mask] = true;
         }
         if(param1 is DisplayObjectContainer)
         {
            _loc2_ = DisplayObjectContainer(param1);
            for each(_loc3_ in this.timelineMaskRules(_loc2_))
            {
               this.masks[_loc3_.mask] = true;
               ++this.authoredMaskCount;
               for each(_loc5_ in _loc3_.targets)
               {
                  if(!this.authoredMasks[_loc5_])
                  {
                     this.authoredMasks[_loc5_] = [];
                  }
                  this.authoredMasks[_loc5_].push(_loc3_.mask);
               }
            }
            _loc4_ = 0;
            while(_loc4_ < _loc2_.numChildren)
            {
               this.collectMasks(_loc2_.getChildAt(_loc4_));
               _loc4_++;
            }
         }
      }
      
      protected function timelineMaskRules(param1:DisplayObjectContainer) : Array
      {
         return TimelineMasks.resolve(param1);
      }
      
      private function maskId(param1:DisplayObject, param2:Dictionary) : String
      {
         if(this.maskIds[param1])
         {
            return String(this.maskIds[param1]);
         }
         var _loc3_:String = "clip" + ++this.serial;
         var _loc4_:String = this.walk(param1,true,param2);
         if(!_loc4_)
         {
            throw new Error("A mask could not be read as vector paths: " + param1.name);
         }
         this.defs.push("<clipPath id=\"" + _loc3_ + "\" clipPathUnits=\"userSpaceOnUse\">" + _loc4_ + "</clipPath>");
         this.maskIds[param1] = _loc3_;
         return _loc3_;
      }
      
      private function walk(param1:DisplayObject, param2:Boolean, param3:Dictionary) : String
      {
         var _loc8_:String = null;
         var _loc9_:Array = null;
         var _loc10_:DisplayObject = null;
         var _loc11_:String = null;
         var _loc12_:Rectangle = null;
         var _loc13_:Matrix = null;
         var _loc14_:String = null;
         var _loc15_:Vector.<IGraphicsData> = null;
         var _loc16_:String = null;
         var _loc17_:DisplayObjectContainer = null;
         var _loc18_:int = 0;
         if(param3[param1])
         {
            throw new Error("Cyclic mask hierarchy.");
         }
         if(!param2 && (!param1.visible || param1.alpha <= 0 || Boolean(this.masks[param1])))
         {
            return "";
         }
         param3[param1] = true;
         var _loc4_:Array = [];
         var _loc5_:String = "";
         if(!param2)
         {
            if(param1.mask)
            {
               _loc4_.push(this.maskId(param1.mask,param3));
            }
            _loc9_ = this.authoredMasks[param1] as Array;
            if(_loc9_)
            {
               for each(_loc10_ in _loc9_)
               {
                  _loc11_ = this.maskId(_loc10_,param3);
                  if(_loc4_.indexOf(_loc11_) < 0)
                  {
                     _loc4_.push(_loc11_);
                  }
               }
            }
         }
         if(!param2 && Boolean(param1.scrollRect))
         {
            _loc12_ = param1.scrollRect;
            _loc13_ = param1.transform.concatenatedMatrix;
            _loc14_ = "scroll" + ++this.serial;
            this.defs.push("<clipPath id=\"" + _loc14_ + "\" clipPathUnits=\"userSpaceOnUse\"><rect x=\"" + this.num(_loc12_.x) + "\" y=\"" + this.num(_loc12_.y) + "\" width=\"" + this.num(_loc12_.width) + "\" height=\"" + this.num(_loc12_.height) + "\" transform=\"" + this.matrix(_loc13_) + "\"/></clipPath>");
            _loc5_ = " clip-path=\"url(#" + _loc14_ + ")\"";
            this.warn("scrollRect clipping needs visual verification");
         }
         var _loc6_:String = "";
         var _loc7_:Graphics = param1 is Shape ? Shape(param1).graphics : (param1 is Sprite ? Sprite(param1).graphics : null);
         if(_loc7_)
         {
            _loc15_ = this.readVectorData(param1);
            this.currentColor = this.remainingColor(param1,this.colorMode);
            this.currentAlpha = this.remainingColor(param1,this.alphaMode);
            this.currentPlacement = this.remainingMatrix(param1);
            _loc16_ = this.serializeData(_loc15_,param2);
            if(_loc16_)
            {
               if(param2)
               {
                  _loc6_ += _loc16_.replace(/<path /g,"<path transform=\"" + this.matrix(this.currentPlacement) + "\" ").replace(/fill-rule="([^"]+)"/g,"fill-rule=\"$1\" clip-rule=\"$1\"");
               }
               else
               {
                  _loc6_ += "<g data-vector-space=\"" + this.coordinateMode + "\" transform=\"" + this.matrix(this.currentPlacement) + "\">" + _loc16_ + "</g>";
               }
            }
         }
         if(param1 is Bitmap)
         {
            throw new Error("Bitmap in character: " + param1.name + ". Pure-vector export stopped.");
         }
         if(param1 is TextField && Boolean(TextField(param1).text.length))
         {
            this.warn("dynamic text is omitted");
         }
         if(Boolean(param1.filters) && Boolean(param1.filters.length))
         {
            this.warn("Flash filters are not reproduced");
         }
         if(param1.blendMode != BlendMode.NORMAL && param1.blendMode != BlendMode.LAYER)
         {
            this.warn("blend modes are not reproduced");
         }
         if(param1.scale9Grid)
         {
            this.warn("9-slice scaling is not guaranteed");
         }
         if(param1 is DisplayObjectContainer)
         {
            _loc17_ = DisplayObjectContainer(param1);
            _loc18_ = 0;
            while(_loc18_ < _loc17_.numChildren)
            {
               _loc6_ += this.walk(_loc17_.getChildAt(_loc18_),param2,param3);
               _loc18_++;
            }
         }
         delete param3[param1];
         if(!_loc6_)
         {
            return "";
         }
         if(param2)
         {
            return _loc6_;
         }
         for each(_loc8_ in _loc4_)
         {
            _loc6_ = "<g clip-path=\"url(#" + _loc8_ + ")\">" + _loc6_ + "</g>";
         }
         if(_loc5_)
         {
            _loc6_ = "<g" + _loc5_ + ">" + _loc6_ + "</g>";
         }
         return "<g data-name=\"" + this.esc(param1.name) + "\">" + _loc6_ + "</g>";
      }
      
      protected function readVectorData(param1:DisplayObject) : Vector.<IGraphicsData>
      {
         var _loc2_:Graphics = param1 is Shape ? Shape(param1).graphics : Sprite(param1).graphics;
         return _loc2_.readGraphicsData(false);
      }
      
      protected function remainingMatrix(param1:DisplayObject) : Matrix
      {
         if(this.coordinateMode == 0)
         {
            return param1.transform.concatenatedMatrix;
         }
         if(this.coordinateMode == 1 && Boolean(param1.parent) && !(param1.parent is Stage))
         {
            return param1.parent.transform.concatenatedMatrix;
         }
         return new Matrix();
      }
      
      private function remainingColor(param1:DisplayObject, param2:int) : ColorTransform
      {
         if(param2 == 0)
         {
            return this.accumulatedColor(param1);
         }
         if(param2 == 1 && Boolean(param1.parent))
         {
            return this.accumulatedColor(param1.parent);
         }
         return new ColorTransform();
      }
      
      private function accumulatedColor(param1:DisplayObject) : ColorTransform
      {
         var _loc4_:ColorTransform = null;
         var _loc2_:ColorTransform = new ColorTransform();
         var _loc3_:DisplayObject = param1;
         while(Boolean(_loc3_) && !(_loc3_ is Stage))
         {
            _loc4_ = _loc3_.transform.colorTransform;
            _loc2_.redOffset = _loc2_.redOffset * _loc4_.redMultiplier + _loc4_.redOffset;
            _loc2_.greenOffset = _loc2_.greenOffset * _loc4_.greenMultiplier + _loc4_.greenOffset;
            _loc2_.blueOffset = _loc2_.blueOffset * _loc4_.blueMultiplier + _loc4_.blueOffset;
            _loc2_.alphaOffset = _loc2_.alphaOffset * _loc4_.alphaMultiplier + _loc4_.alphaOffset;
            _loc2_.redMultiplier *= _loc4_.redMultiplier;
            _loc2_.greenMultiplier *= _loc4_.greenMultiplier;
            _loc2_.blueMultiplier *= _loc4_.blueMultiplier;
            _loc2_.alphaMultiplier *= _loc4_.alphaMultiplier;
            _loc3_ = _loc3_.parent;
         }
         return _loc2_;
      }
      
      private function calibrate(param1:Stage) : void
      {
         var probe:Shape;
         var data:Vector.<IGraphicsData> = null;
         var found:Boolean = false;
         var minX:Number = Number(NaN);
         var minY:Number = Number(NaN);
         var maxX:Number = Number(NaN);
         var maxY:Number = Number(NaN);
         var item:IGraphicsData = null;
         var fill:GraphicsSolidFill = null;
         var coords:Vector.<Number> = null;
         var i:int = 0;
         var stage:Stage = param1;
         var host:Sprite = new Sprite();
         host.name = "gl2_svg_probe_host";
         host.transform.matrix = new Matrix(2,0,0,3,37,53);
         host.transform.colorTransform = new ColorTransform(0.5,0.5,0.5,0.5,5,10,15,0);
         probe = new Shape();
         probe.name = "gl2_svg_probe";
         probe.graphics.beginFill(2642040);
         probe.graphics.drawRect(1,2,10,10);
         probe.graphics.endFill();
         probe.transform.matrix = new Matrix(4,0,0,5,7,11);
         probe.transform.colorTransform = new ColorTransform(0.5,0.5,0.5,0.5,10,20,30,0);
         host.addChild(probe);
         stage.addChild(host);
         try
         {
            data = this.readVectorData(probe);
            found = false;
            minX = Number.POSITIVE_INFINITY;
            minY = Number.POSITIVE_INFINITY;
            maxX = Number.NEGATIVE_INFINITY;
            maxY = Number.NEGATIVE_INFINITY;
            for each(item in data)
            {
               if(item is GraphicsSolidFill)
               {
                  fill = GraphicsSolidFill(item);
                  if(this.closeColor(fill.color,2642040))
                  {
                     this.colorMode = 0;
                  }
                  else if(this.closeColor(fill.color,1981530))
                  {
                     this.colorMode = 1;
                  }
                  else
                  {
                     if(!this.closeColor(fill.color,1321020))
                     {
                        throw new Error("Unexpected AIR colour readback: " + this.hex(fill.color));
                     }
                     this.colorMode = 2;
                  }
                  if(Math.abs(fill.alpha - 1) < 0.01)
                  {
                     this.alphaMode = 0;
                  }
                  else if(Math.abs(fill.alpha - 0.5) < 0.01)
                  {
                     this.alphaMode = 1;
                  }
                  else
                  {
                     if(Math.abs(fill.alpha - 0.25) >= 0.01)
                     {
                        throw new Error("Unexpected AIR opacity readback.");
                     }
                     this.alphaMode = 2;
                  }
                  found = true;
               }
               else if(item is GraphicsPath)
               {
                  coords = GraphicsPath(item).data;
                  i = 0;
                  while(i + 1 < coords.length)
                  {
                     minX = Math.min(minX,coords[i]);
                     maxX = Math.max(maxX,coords[i]);
                     minY = Math.min(minY,coords[i + 1]);
                     maxY = Math.max(maxY,coords[i + 1]);
                     i += 2;
                  }
               }
            }
            if(!found)
            {
               throw new Error("This runtime cannot read vector paths. Adobe AIR is required.");
            }
            if(this.closeRect(minX,minY,maxX,maxY,1,2,11,12))
            {
               this.coordinateMode = 0;
            }
            else if(this.closeRect(minX,minY,maxX,maxY,11,21,51,71))
            {
               this.coordinateMode = 1;
            }
            else
            {
               if(!this.closeRect(minX,minY,maxX,maxY,59,116,139,266))
               {
                  throw new Error("Unexpected AIR coordinate space: " + minX + "," + minY + "," + maxX + "," + maxY);
               }
               this.coordinateMode = 2;
            }
         }
         finally
         {
            stage.removeChild(host);
         }
      }
      
      private function closeRect(param1:Number, param2:Number, param3:Number, param4:Number, param5:Number, param6:Number, param7:Number, param8:Number) : Boolean
      {
         return Math.abs(param1 - param5) < 0.2 && Math.abs(param2 - param6) < 0.2 && Math.abs(param3 - param7) < 0.2 && Math.abs(param4 - param8) < 0.2;
      }
      
      private function closeColor(param1:uint, param2:uint) : Boolean
      {
         return Math.abs((param1 >> 16 & 0xFF) - (param2 >> 16 & 0xFF)) <= 1 && Math.abs((param1 >> 8 & 0xFF) - (param2 >> 8 & 0xFF)) <= 1 && Math.abs((param1 & 0xFF) - (param2 & 0xFF)) <= 1;
      }
      
      public function serializeData(param1:Vector.<IGraphicsData>, param2:Boolean = false) : String
      {
         var _loc6_:IGraphicsData = null;
         var _loc7_:GraphicsPath = null;
         var _loc8_:String = null;
         var _loc9_:String = null;
         if(!this.defs)
         {
            this.defs = [];
            this.warnings = {};
            this.serial = 0;
            this.paths = 0;
         }
         var _loc3_:IGraphicsFill = null;
         var _loc4_:GraphicsStroke = null;
         var _loc5_:Array = [];
         for each(_loc6_ in param1)
         {
            if(_loc6_ is GraphicsStroke)
            {
               _loc4_ = GraphicsStroke(_loc6_);
            }
            else if(_loc6_ is GraphicsEndFill)
            {
               _loc3_ = null;
            }
            else if(_loc6_ is IGraphicsFill)
            {
               _loc3_ = IGraphicsFill(_loc6_);
            }
            else if(_loc6_ is GraphicsPath)
            {
               _loc7_ = GraphicsPath(_loc6_);
               _loc8_ = this.pathString(_loc7_);
               if(_loc8_)
               {
                  if(param2)
                  {
                     if(!_loc3_)
                     {
                        continue;
                     }
                     _loc9_ = " fill=\"#ffffff\" stroke=\"none\"";
                  }
                  else
                  {
                     _loc9_ = this.paint(_loc3_,"fill");
                     if(Boolean(_loc4_) && !isNaN(_loc4_.thickness) && Boolean(_loc4_.fill))
                     {
                        _loc9_ += this.paint(_loc4_.fill,"stroke") + " stroke-width=\"" + this.num(_loc4_.thickness == 0 ? 1 : _loc4_.thickness) + "\"";
                        _loc9_ += " stroke-linecap=\"" + (_loc4_.caps == CapsStyle.NONE ? "butt" : _loc4_.caps || "round") + "\"";
                        _loc9_ += " stroke-linejoin=\"" + (_loc4_.joints || "round") + "\" stroke-miterlimit=\"" + this.num(_loc4_.miterLimit) + "\"";
                        if(_loc4_.scaleMode == LineScaleMode.NONE)
                        {
                           _loc9_ += " vector-effect=\"non-scaling-stroke\"";
                        }
                        this.warn("AIR normalizes some stroke cap/join/scale properties");
                     }
                     else
                     {
                        _loc9_ += " stroke=\"none\"";
                     }
                  }
                  _loc5_.push("<path d=\"" + _loc8_ + "\" fill-rule=\"" + (_loc7_.winding == GraphicsPathWinding.NON_ZERO ? "nonzero" : "evenodd") + "\"" + _loc9_ + "/>");
                  if(!param2)
                  {
                     this.includePathBounds(_loc7_,this.currentPlacement,_loc4_);
                  }
                  ++this.paths;
               }
            }
            else if(_loc6_ is GraphicsTrianglePath)
            {
               throw new Error("Triangle graphics are unsupported.");
            }
         }
         return _loc5_.join("");
      }
      
      public function definitionsXML() : String
      {
         return this.defs ? this.defs.join("") : "";
      }
      
      private function includePathBounds(param1:GraphicsPath, param2:Matrix, param3:GraphicsStroke) : void
      {
         var _loc9_:int = 0;
         var _loc11_:int = 0;
         var _loc12_:int = 0;
         var _loc13_:Number = Number(NaN);
         var _loc14_:Number = Number(NaN);
         var _loc15_:Number = Number(NaN);
         var _loc16_:Number = Number(NaN);
         var _loc17_:Number = Number(NaN);
         var _loc18_:Number = Number(NaN);
         var _loc4_:Number = Number.POSITIVE_INFINITY;
         var _loc5_:Number = Number.POSITIVE_INFINITY;
         var _loc6_:Number = Number.NEGATIVE_INFINITY;
         var _loc7_:Number = Number.NEGATIVE_INFINITY;
         var _loc8_:* = 0;
         for each(_loc9_ in param1.commands)
         {
            _loc11_ = 0;
            switch(_loc9_)
            {
               case GraphicsPathCommand.MOVE_TO:
               case GraphicsPathCommand.LINE_TO:
                  _loc11_ = 1;
                  break;
               case GraphicsPathCommand.WIDE_MOVE_TO:
               case GraphicsPathCommand.WIDE_LINE_TO:
                  _loc8_ += 2;
                  _loc11_ = 1;
                  break;
               case GraphicsPathCommand.CURVE_TO:
                  _loc11_ = 2;
                  break;
               case GraphicsPathCommand.CUBIC_CURVE_TO:
                  _loc11_ = 3;
            }
            _loc12_ = 0;
            while(_loc12_ < _loc11_)
            {
               _loc13_ = param1.data[_loc8_++];
               _loc14_ = param1.data[_loc8_++];
               _loc15_ = param2.a * _loc13_ + param2.c * _loc14_ + param2.tx;
               _loc16_ = param2.b * _loc13_ + param2.d * _loc14_ + param2.ty;
               _loc4_ = Math.min(_loc4_,_loc15_);
               _loc6_ = Math.max(_loc6_,_loc15_);
               _loc5_ = Math.min(_loc5_,_loc16_);
               _loc7_ = Math.max(_loc7_,_loc16_);
               _loc12_++;
            }
         }
         if(!isFinite(_loc4_))
         {
            return;
         }
         var _loc10_:Number = 0;
         if(Boolean(param3) && Boolean(param3.fill) && !isNaN(param3.thickness))
         {
            _loc17_ = param3.scaleMode == LineScaleMode.NONE ? 1 : Math.sqrt(param2.a * param2.a + param2.b * param2.b + param2.c * param2.c + param2.d * param2.d);
            _loc18_ = param3.joints == JointStyle.MITER ? Math.max(1,param3.miterLimit) : 1;
            _loc10_ = (param3.thickness == 0 ? 1 : Math.abs(param3.thickness)) * 0.5 * _loc17_ * _loc18_;
         }
         this.boundLeft = Math.min(this.boundLeft,_loc4_ - _loc10_);
         this.boundRight = Math.max(this.boundRight,_loc6_ + _loc10_);
         this.boundTop = Math.min(this.boundTop,_loc5_ - _loc10_);
         this.boundBottom = Math.max(this.boundBottom,_loc7_ + _loc10_);
      }
      
      private function pathString(param1:GraphicsPath) : String
      {
         var _loc5_:int = 0;
         var _loc2_:Array = [];
         var _loc3_:* = 0;
         var _loc4_:Vector.<Number> = param1.data;
         for each(_loc5_ in param1.commands)
         {
            switch(_loc5_)
            {
               case GraphicsPathCommand.NO_OP:
                  break;
               case GraphicsPathCommand.WIDE_MOVE_TO:
               case GraphicsPathCommand.WIDE_LINE_TO:
                  _loc3_ += 2;
                  this.need(_loc4_,_loc3_,2);
                  _loc2_.push((_loc5_ == GraphicsPathCommand.WIDE_MOVE_TO ? "M" : "L") + this.num(_loc4_[_loc3_++]) + "," + this.num(_loc4_[_loc3_++]));
                  break;
               case GraphicsPathCommand.MOVE_TO:
               case GraphicsPathCommand.LINE_TO:
                  this.need(_loc4_,_loc3_,2);
                  _loc2_.push((_loc5_ == GraphicsPathCommand.MOVE_TO ? "M" : "L") + this.num(_loc4_[_loc3_++]) + "," + this.num(_loc4_[_loc3_++]));
                  break;
               case GraphicsPathCommand.CURVE_TO:
                  this.need(_loc4_,_loc3_,4);
                  _loc2_.push("Q" + this.num(_loc4_[_loc3_++]) + "," + this.num(_loc4_[_loc3_++]) + " " + this.num(_loc4_[_loc3_++]) + "," + this.num(_loc4_[_loc3_++]));
                  break;
               case GraphicsPathCommand.CUBIC_CURVE_TO:
                  this.need(_loc4_,_loc3_,6);
                  _loc2_.push("C" + this.num(_loc4_[_loc3_++]) + "," + this.num(_loc4_[_loc3_++]) + " " + this.num(_loc4_[_loc3_++]) + "," + this.num(_loc4_[_loc3_++]) + " " + this.num(_loc4_[_loc3_++]) + "," + this.num(_loc4_[_loc3_++]));
                  break;
               default:
                  throw new Error("Unsupported path command " + _loc5_);
            }
         }
         return _loc2_.join(" ");
      }
      
      private function need(param1:Vector.<Number>, param2:int, param3:int) : void
      {
         if(param2 + param3 > param1.length)
         {
            throw new Error("Truncated vector path.");
         }
      }
      
      private function paint(param1:IGraphicsFill, param2:String) : String
      {
         var _loc3_:GraphicsSolidFill = null;
         var _loc4_:GraphicsGradientFill = null;
         var _loc5_:String = null;
         var _loc6_:Boolean = false;
         var _loc7_:String = null;
         var _loc8_:String = null;
         var _loc9_:Array = null;
         var _loc10_:int = 0;
         if(!param1)
         {
            return " " + param2 + "=\"none\"";
         }
         if(param1 is GraphicsSolidFill)
         {
            _loc3_ = GraphicsSolidFill(param1);
            return " " + param2 + "=\"#" + this.hex(this.colorValue(_loc3_.color)) + "\" " + param2 + "-opacity=\"" + this.num(this.alphaValue(_loc3_.alpha)) + "\"";
         }
         if(param1 is GraphicsGradientFill)
         {
            _loc4_ = GraphicsGradientFill(param1);
            _loc5_ = "gradient" + ++this.serial;
            _loc6_ = _loc4_.type == GradientType.RADIAL;
            _loc7_ = _loc6_ ? "radialGradient" : "linearGradient";
            _loc8_ = _loc6_ ? " cx=\"0\" cy=\"0\" r=\"819.2\" fx=\"" + this.num(_loc4_.focalPointRatio * 819.2) + "\" fy=\"0\"" : " x1=\"-819.2\" y1=\"0\" x2=\"819.2\" y2=\"0\"";
            _loc8_ += " gradientUnits=\"userSpaceOnUse\" gradientTransform=\"" + this.matrix(_loc4_.matrix || new Matrix()) + "\"";
            _loc8_ += " spreadMethod=\"" + this.esc(_loc4_.spreadMethod) + "\" color-interpolation=\"" + (_loc4_.interpolationMethod == InterpolationMethod.LINEAR_RGB ? "linearRGB" : "sRGB") + "\"";
            _loc9_ = [];
            _loc10_ = 0;
            while(_loc10_ < _loc4_.colors.length)
            {
               _loc9_.push("<stop offset=\"" + this.num(Number(_loc4_.ratios[_loc10_]) / 255) + "\" stop-color=\"#" + this.hex(this.colorValue(uint(_loc4_.colors[_loc10_]))) + "\" stop-opacity=\"" + this.num(this.alphaValue(Number(_loc4_.alphas[_loc10_]))) + "\"/>");
               _loc10_++;
            }
            this.defs.push("<" + _loc7_ + " id=\"" + _loc5_ + "\"" + _loc8_ + ">" + _loc9_.join("") + "</" + _loc7_ + ">");
            return " " + param2 + "=\"url(#" + _loc5_ + ")\"";
         }
         if(param1 is GraphicsBitmapFill)
         {
            throw new Error("Bitmap fill found. Pure-vector export stopped.");
         }
         throw new Error("Unsupported vector fill: " + getQualifiedClassName(param1));
      }
      
      private function warn(param1:String) : void
      {
         this.warnings[param1] = true;
      }
      
      private function colorValue(param1:uint) : uint
      {
         var _loc2_:int = this.channel((param1 >> 16 & 0xFF) * this.currentColor.redMultiplier + this.currentColor.redOffset);
         var _loc3_:int = this.channel((param1 >> 8 & 0xFF) * this.currentColor.greenMultiplier + this.currentColor.greenOffset);
         var _loc4_:int = this.channel((param1 & 0xFF) * this.currentColor.blueMultiplier + this.currentColor.blueOffset);
         return _loc2_ << 16 | _loc3_ << 8 | _loc4_;
      }
      
      private function channel(param1:Number) : int
      {
         return Math.max(0,Math.min(255,Math.round(param1)));
      }
      
      private function alphaValue(param1:Number) : Number
      {
         return Math.max(0,Math.min(1,param1 * this.currentAlpha.alphaMultiplier + this.currentAlpha.alphaOffset / 255));
      }
      
      private function matrix(param1:Matrix) : String
      {
         return "matrix(" + this.num(param1.a) + " " + this.num(param1.b) + " " + this.num(param1.c) + " " + this.num(param1.d) + " " + this.num(param1.tx) + " " + this.num(param1.ty) + ")";
      }
      
      private function hex(param1:uint) : String
      {
         return ("000000" + (param1 & 0xFFFFFF).toString(16)).substr(-6);
      }
      
      private function num(param1:Number) : String
      {
         if(!isFinite(param1))
         {
            throw new Error("Non-finite SVG coordinate.");
         }
         var _loc2_:Number = Math.round(param1 * 100000) / 100000;
         return _loc2_ == 0 ? "0" : String(_loc2_);
      }
      
      private function esc(param1:String) : String
      {
         return param1.split("&").join("&amp;").split("<").join("&lt;").split(">").join("&gt;").split("\"").join("&quot;");
      }
   }
}

