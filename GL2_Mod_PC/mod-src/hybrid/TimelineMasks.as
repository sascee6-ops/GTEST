package gl2svg
{
   import flash.display.*;
   import flash.utils.getQualifiedClassName;
   
   public class TimelineMasks
   {
      
      private static const RULES:Object = {
         "GL2_fla.rearhair_364":[[1,1,[[["c6",2,"GL2_fla.rearhairc1_365"],[["c7",3,null]]]]]],
         "GL2_fla.fronthairhair_396":[[1,1,[[["c6",2,"GL2_fla.fronthairc1_397"],[["c7",3,null]]]]],[2,2,[[[null,2,null],[["c7",3,"GL2_fla.highlightshair_368"]]]]]],
         "GL2_fla.starsbg_96":[[1,1,[[[null,0,null],[[null,1,null],[null,2,null],[null,3,null]]],[[null,4,null],[[null,5,null],[null,6,null],["cloudx",7,null]]]]]],
         "GL2_fla.circleava_458":[[1,3,[[[null,1,null],[[null,2,null]]]]]],
         "GL2_fla.linkpopup_461":[[3,3,[[[null,1,null],[[null,2,null],[null,3,null],[null,4,null],[null,5,null],[null,6,null],[null,7,null],[null,8,null],[null,9,null],[null,10,null],[null,11,null],[null,12,null],[null,13,null]]]]]],
         "GL2_fla.bigpresetpreview_488":[[1,2,[[[null,1,null],[["char",2,null]]]]]],
         "GL2_fla.earbtsa_498":[[1,2,[[[null,1,null],[["xx1",2,null]]]]]],
         "GL2_fla.longboxsix_555":[[1,2,[[[null,2,null],[["thumb",3,"GL2_fla.allitemsthyumb_557"]]]]]],
         "GL2_fla.themebtsass_640":[[1,141,[[[null,1,null],[[null,2,null]]]]]],
         "GL2_fla.thumbnailcont_651":[[1,60,[[[null,1,null],[[null,2,null]]]]]],
         "GL2_fla.artcontestshow_649":[[3,3,[[[null,5,null],[["allimg",6,null]]]]]],
         "GL2_fla.faceitemsm_776":[[1,21,[[[null,1,null],[[null,2,null],[null,3,null]]]]]]
      };
      
      public function TimelineMasks()
      {
         super();
      }
      
      public static function resolve(param1:DisplayObjectContainer) : Array
      {
         var _loc8_:Array = null;
         var _loc9_:Array = null;
         var _loc10_:DisplayObject = null;
         var _loc11_:Array = null;
         var _loc12_:Array = null;
         var _loc13_:DisplayObject = null;
         var _loc2_:Array = [];
         var _loc3_:String = getQualifiedClassName(param1).replace("::",".");
         var _loc4_:Array = RULES[_loc3_] as Array;
         var _loc5_:int = param1 is MovieClip ? int(Math.max(1,MovieClip(param1).currentFrame)) : 1;
         if(_loc4_)
         {
            for each(_loc8_ in _loc4_)
            {
               if(!(_loc5_ < int(_loc8_[0]) || _loc5_ > int(_loc8_[1])))
               {
                  loop1:
                  for each(_loc9_ in _loc8_[2])
                  {
                     _loc10_ = child(param1,_loc9_[0]);
                     if(!_loc10_)
                     {
                        throw new Error("Timeline mask not found in " + _loc3_ + " frame " + _loc5_);
                     }
                     _loc11_ = [];
                     var _loc18_:int = 0;
                     var _loc19_:* = _loc9_[1];
                     loop2:
                     while(true)
                     {
                        for each(_loc12_ in _loc19_)
                        {
                           _loc13_ = child(param1,_loc12_);
                           if(!_loc13_)
                           {
                              break loop2;
                           }
                           _loc11_.push(_loc13_);
                        }
                        _loc2_.push({
                           "mask":_loc10_,
                           "targets":_loc11_
                        });
                        continue loop1;
                     }
                     throw new Error("Timeline mask target not found in " + _loc3_);
                  }
               }
            }
         }
         var _loc6_:DisplayObject = param1.getChildByName("maskx");
         var _loc7_:DisplayObject = param1.getChildByName("eyeball");
         if(Boolean(_loc6_) && Boolean(_loc7_) && Boolean(param1.getChildByName("sclera")) && Boolean(param1.getChildByName("eyeshape")) && getQualifiedClassName(_loc6_).replace("::",".") == "GL2_fla.allslera_373")
         {
            _loc2_.push({
               "mask":_loc6_,
               "targets":[_loc7_]
            });
         }
         return _loc2_;
      }
      
      private static function child(param1:DisplayObjectContainer, param2:Array) : DisplayObject
      {
         var _loc3_:DisplayObject = param2[0] ? param1.getChildByName(String(param2[0])) : null;
         if(!_loc3_ && !param2[0] && int(param2[1]) < param1.numChildren)
         {
            _loc3_ = param1.getChildAt(int(param2[1]));
         }
         if(Boolean(_loc3_) && Boolean(param2[2]) && getQualifiedClassName(_loc3_).replace("::",".") != String(param2[2]))
         {
            return null;
         }
         return _loc3_;
      }
   }
}

