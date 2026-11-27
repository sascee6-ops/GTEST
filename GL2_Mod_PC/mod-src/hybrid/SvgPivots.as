package gl2svg
{
   import flash.display.DisplayObject;
   import flash.display.DisplayObjectContainer;
   import flash.geom.Matrix;

   public class SvgPivots
   {
      public static const PIVOTS:Array = [["root",["char"]],["body",["char","body","body"]],["head",["char","head","head"]],["shoulder",["char","shoulder","shoulder"]],["backshoulder",["char","backshoulder","shoulder"]],["arm",["char","handx","handx"]],["backarm",["char","backhand","handx"]],["hand",["char","handx","handx","handx","handx"]],["backhand",["char","backhand","handx","handx","handx"]],["thigh",["char","thigh","thigh"]],["backthigh",["char","backthigh","thigh"]],["foot",["char","foot","foot"]],["backfoot",["char","backfoot","foot"]]];

      public function SvgPivots()
      {
         super();
      }

      public static function pivotsSvg(target:DisplayObject) : String
      {
         var p:Array = null;
         var o:DisplayObject = null;
         var n:String = null;
         var c:DisplayObjectContainer = null;
         var m:Matrix = null;
         var s:String = "<metadata id=\"gl2-pivots\">";
         for each(p in PIVOTS)
         {
            o = target;
            for each(n in p[1])
            {
               c = o as DisplayObjectContainer;
               o = c ? c.getChildByName(n) : null;
               if(!o)
               {
                  break;
               }
            }
            if(o)
            {
               m = o.transform.concatenatedMatrix;
               s += "<pivot name=\"" + p[0] + "\" m=\"" + [m.a,m.b,m.c,m.d,m.tx,m.ty].join(" ") + "\"/>";
            }
         }
         return s + "</metadata>";
      }

      public static function withPivots(svg:String, target:DisplayObject) : String
      {
         var i:int = svg.indexOf("</defs>");
         return i < 0 ? svg : svg.substr(0,i + 7) + "\n" + pivotsSvg(target) + svg.substr(i + 7);
      }
   }
}
