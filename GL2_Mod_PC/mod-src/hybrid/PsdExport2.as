package gl2svg
{
   import flash.display.*;
   import flash.geom.*;
   import flash.utils.ByteArray;
   import flash.utils.Dictionary;
class PsdExport2
{
   
   private static const FACE:Object = {
      "eye1":true,
      "eye2":true,
      "eyebrow1":true,
      "eyebrow2":true,
      "mouth":true,
      "nose":true
   };
   
   private static const NAMES:Object = {
      "pupil":"Pupil",
      "ahoge":"Ahoge",
      "belt":"Belt",
      "belt1":"Belt 1",
      "belt2":"Belt 2",
      "faceacc1":"Face Accessory 1",
      "faceacc2":"Face Accessory 2",
      "faceacc3":"Face Accessory 3",
      "faceacc4":"Blush",
      "footacc":"Foot Accessory",
      "hat":"Hat",
      "hat1":"Hat 1",
      "hat2":"Hat 2",
      "jacket":"Jacket",
      "scarf":"Scarf",
      "scarf1":"Scarf 1",
      "scarf2":"Scarf 2",
      "shoulderacc":"Shoulder Accessory",
      "sock":"Sock",
      "wrist":"Wrist Accessory",
      "head":"Head",
      "body":"Body",
      "shadow":"Shadow",
      "backshoulder":"Back Shoulder",
      "shoulder":"Front Shoulder",
      "backhand":"Back Hand",
      "handx":"Hand",
      "backthigh":"Back Thigh",
      "thigh":"Front Thigh",
      "backfoot":"Back Foot",
      "foot":"Front Foot",
      "skinx":"Skin",
      "sleeve":"Sleeve",
      "pants":"Pants",
      "shoe":"Shoe",
      "shirt":"Shirt",
      "logo":"Print",
      "headshape":"Head Shape",
      "ear1":"Ear 1",
      "ear2":"Ear 2",
      "mouth":"Mouth",
      "rearhair":"Rear Hair",
      "fronthair":"Front Hair",
      "backhair":"Back Hair",
      "ponytail":"Ponytail",
      "ponytail1":"Ponytail 1",
      "ponytail2":"Ponytail 2",
      "eye1":"Eye 1",
      "eye2":"Eye 2",
      "eyebrow1":"Eyebrow 1",
      "eyebrow2":"Eyebrow 2",
      "sclera":"Sclera",
      "eyeball":"Iris",
      "eyeshape":"Lashes",
      "eyelight":"Eye Highlights",
      "nose":"Nose",
      "glasses":"Glasses",
      "cape":"Cape",
      "wing":"Wing",
      "wings":"Wings",
      "tail":"Tail",
      "weapon":"Weapon",
      "fx1":"Effect 1",
      "fx2":"Effect 2",
      "other1":"Extra 1",
      "other2":"Extra 2",
      "other3":"Extra 3",
      "other4":"Extra 4"
   };
   
   public var lastLayerCount:int = 0;
   
   public var lastGroupCount:int = 0;
   
   public var lastWidth:int = 0;
   
   public var lastHeight:int = 0;
   
   public var lastWarnings:Array = [];
   
   private var root:DisplayObject;
   
   private var placement:Matrix;
   
   private var color:ColorTransform;
   
   private var masks:Dictionary;
   
   private var leaves:Array;
   
   public function PsdExport2()
   {
      super();
   }
   
   public function exportCharacter(target:DisplayObject, detailed:Boolean) : ByteArray
   {
      this.root = target;
      var b:Rectangle = target.getBounds(target);
      if(b.width <= 0 || b.height <= 0)
      {
         throw new Error("Empty character.");
      }
      var s:Number = Math.min(3072 / Math.max(b.width,b.height),Math.sqrt(16000000 / ((b.width + 4) * (b.height + 4))));
      this.lastWidth = Math.ceil(b.width * s) + 4;
      this.lastHeight = Math.ceil(b.height * s) + 4;
      this.placement = new Matrix(s,0,0,s,-b.x * s + 2,-b.y * s + 2);
      this.color = new ColorTransform();
      var p:DisplayObject = target;
      while(p)
      {
         this.color.concat(p.transform.colorTransform);
         p = p.parent;
      }
      this.masks = new Dictionary(true);
      this.collectMasks(target);
      this.leaves = [];
      this.collect(target,[],null);
      var runs:Array = this.partRuns();
      var tree:Array = detailed ? this.buildDetailed(runs) : this.buildSimple(runs);
      if(!tree.length)
      {
         throw new Error("No visible layers.");
      }
      var comp:BitmapData = this.draw(null);
      var out:ByteArray = PsdWriter.encode(comp,tree);
      comp.dispose();
      this.dispose(tree);
      return out;
   }
   
   private function collectMasks(d:DisplayObject) : void
   {
      var i:int = 0;
      var rule:Object = null;
      if(d.mask)
      {
         this.masks[d.mask] = true;
      }
      var c:DisplayObjectContainer = d as DisplayObjectContainer;
      if(c)
      {
         for each(rule in TimelineMasks.resolve(c))
         {
            this.masks[rule.mask] = true;
         }
         i = 0;
         while(i < c.numChildren)
         {
            this.collectMasks(c.getChildAt(i));
            i++;
         }
      }
   }
   
   private function isSemantic(d:DisplayObject) : Boolean
   {
      var nm:String = d.name || "";
      return d != this.root && nm != "" && nm != "char" && !/^(c\d+|instance\d+)$/.test(nm);
   }
   
   private function collect(d:DisplayObject, chain:Array, chan:DisplayObject) : void
   {
      var i:int = 0;
      var ch:Array = null;
      var cc:DisplayObject = null;
      var c:DisplayObjectContainer = null;
      if(d.visible && d.alpha > 0 && !this.masks[d])
      {
         ch = this.isSemantic(d) ? chain.concat([d]) : chain;
         cc = /^c\d+$/.test(d.name || "") ? d : chan;
         c = d as DisplayObjectContainer;
         if(c && c.numChildren)
         {
            i = 0;
            while(i < c.numChildren)
            {
               this.collect(c.getChildAt(i),ch,cc);
               i++;
            }
         }
         else if(d is Shape || d is Sprite || d is Bitmap)
         {
            this.leaves.push({
               "d":d,
               "chain":ch,
               "chan":(cc ? cc : d)
            });
         }
      }
   }
   
   private function partRuns() : Array
   {
      var lf:Object = null;
      var part:DisplayObject = null;
      var runs:Array = [];
      var cur:Object = null;
      for each(lf in this.leaves)
      {
         part = lf.chain.length ? lf.chain[lf.chain.length - 1] : null;
         if(!cur || cur.part != part)
         {
            cur = {
               "part":part,
               "chain":lf.chain,
               "leaves":[]
            };
            runs.push(cur);
         }
         cur.leaves.push(lf);
      }
      return runs;
   }
   
   private function nice(d:DisplayObject) : String
   {
      var n:String = d ? d.name || "" : "";
      return !d ? "Character" : (NAMES[n] ? NAMES[n] : n);
   }
   
   private function partName(run:Object) : String
   {
      var parent:String = null;
      var n:String = this.nice(run.part);
      if(run.chain.length >= 2)
      {
         parent = this.nice(run.chain[run.chain.length - 2]);
         if(parent != n)
         {
            n += " (" + parent + ")";
         }
      }
      return n;
   }
   
   private function faceRoot(run:Object) : DisplayObject
   {
      var d:DisplayObject = null;
      var r:DisplayObject = null;
      for each(d in run.chain)
      {
         if(!r && FACE[d.name])
         {
            r = d;
         }
      }
      return r;
   }
   
   private function buildDetailed(runs:Array) : Array
   {
      var run:Object = null;
      var layers:Array = null;
      var tree:Array = [];
      for each(run in runs)
      {
         layers = this.roleLayers(run.leaves);
         if(layers.length == 1)
         {
            layers[0].name = this.partName(run);
            tree.push(layers[0]);
         }
         else if(layers.length > 1)
         {
            tree.push(this.folder(this.partName(run),layers));
         }
      }
      return tree;
   }
   
   private function buildSimple(runs:Array) : Array
   {
      var l:Object = null;
      var run:Object = null;
      var fr:DisplayObject = null;
      var tree:Array = [];
      var face:DisplayObject = null;
      var faceLayers:Array = [];
      for each(run in runs)
      {
         fr = this.faceRoot(run);
         if(fr != face && faceLayers.length)
         {
            tree.push(this.folder(this.nice(face),faceLayers));
            faceLayers = [];
         }
         face = fr;
         if(fr)
         {
            if(run.part == fr)
            {
               faceLayers = faceLayers.concat(this.roleLayers(run.leaves));
            }
            else
            {
               l = this.layer(this.nice(run.part),this.objects(run.leaves));
               if(l)
               {
                  faceLayers.push(l);
               }
            }
         }
         else
         {
            l = this.layer(this.partName(run),this.objects(run.leaves));
            if(l)
            {
               tree.push(l);
            }
         }
      }
      if(faceLayers.length)
      {
         tree.push(this.folder(this.nice(face),faceLayers));
      }
      return tree;
   }
   
   private function roleLayers(leaves:Array) : Array
   {
      var chan:DisplayObject = null;
      var objs:Array = null;
      var fill:Boolean = false;
      var stroke:Boolean = false;
      var grad:Boolean = false;
      var d:DisplayObject = null;
      var info:Array = null;
      var role:String = null;
      var l:Object = null;
      var out:Array = [];
      var used:Object = {};
      var hadFill:Boolean = false;
      var i:int = 0;
      while(i < leaves.length)
      {
         chan = leaves[i].chan;
         objs = [];
         fill = false;
         stroke = false;
         grad = false;
         while(i < leaves.length && leaves[i].chan == chan)
         {
            d = leaves[i].d;
            objs.push(d);
            info = this.paint(d);
            fill ||= info[0];
            stroke ||= info[1];
            grad ||= info[2];
            i++;
         }
         if(!fill && stroke)
         {
            role = "Lines";
         }
         else if(!hadFill)
         {
            role = "Fill";
         }
         else
         {
            role = grad ? "Gradient" : "Shade";
         }
         if(fill)
         {
            hadFill = true;
         }
         used[role] = (used[role] || 0) + 1;
         l = this.layer(used[role] > 1 ? role + " " + used[role] : role,objs);
         if(l)
         {
            out.push(l);
         }
      }
      return out;
   }
   
   private function paint(d:DisplayObject) : Array
   {
      var item:Object = null;
      var r:Array = [d is Bitmap,false,false];
      var g:Object = d is Shape ? Shape(d).graphics : (d is Sprite ? Sprite(d).graphics : null);
      if(g)
      {
         for each(item in g.readGraphicsData(false))
         {
            if(item is GraphicsGradientFill)
            {
               r[0] = true;
               r[2] = true;
            }
            else if(item is GraphicsSolidFill)
            {
               r[0] = true;
            }
            else if(item is GraphicsStroke && GraphicsStroke(item).fill)
            {
               r[1] = true;
            }
         }
      }
      return r;
   }
   
   private function objects(leaves:Array) : Array
   {
      var lf:Object = null;
      var out:Array = [];
      for each(lf in leaves)
      {
         out.push(lf.d);
      }
      return out;
   }
   
   private function folder(name:String, children:Array) : Object
   {
      ++this.lastGroupCount;
      return {
         "name":name,
         "children":children
      };
   }
   
   private function layer(name:String, objs:Array) : Object
   {
      var d:DisplayObject = null;
      var cut:BitmapData = null;
      var show:Dictionary = new Dictionary(true);
      for each(d in objs)
      {
         show[d] = true;
      }
      var bmp:BitmapData = this.draw(show);
      var r:Rectangle = bmp.getColorBoundsRect(-16777216,0,false);
      var res:Object = null;
      if(!r.isEmpty())
      {
         cut = new BitmapData(r.width,r.height,true,0);
         cut.copyPixels(bmp,r,new Point());
         res = {
            "name":name,
            "bitmap":cut,
            "x":r.x,
            "y":r.y
         };
         ++this.lastLayerCount;
      }
      bmp.dispose();
      return res;
   }
   
   private function draw(show:Dictionary) : BitmapData
   {
      var bmp:BitmapData;
      var err:Error;
      var lf:Object = null;
      if(show)
      {
         for each(lf in this.leaves)
         {
            lf.d.visible = show[lf.d] === true;
         }
      }
      bmp = new BitmapData(this.lastWidth,this.lastHeight,true,0);
      err = null;
      try
      {
         bmp.draw(this.root,this.placement,this.color,null,null,true);
      }
      catch(e:Error)
      {
         err = e;
      }
      for each(lf in this.leaves)
      {
         lf.d.visible = true;
      }
      if(err)
      {
         bmp.dispose();
         throw err;
      }
      return bmp;
   }
   
   private function dispose(tree:Array) : void
   {
      var rec:Object = null;
      for each(rec in tree)
      {
         if(rec.children is Array)
         {
            this.dispose(rec.children);
         }
         else if(rec.bitmap)
         {
            BitmapData(rec.bitmap).dispose();
         }
      }
   }
}
}
