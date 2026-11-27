package gl2svg
{
   import flash.geom.Point;
   
   public class ToolbarLayout
   {
      
      public function ToolbarLayout()
      {
         super();
      }
      
      public static function position(param1:Number, param2:Number, param3:Number = 500, param4:Number = 960, param5:String = "", param6:String = "showAll") : Point
      {
         var _loc7_:Number = 1;
         var _loc8_:Number = 1;
         if(param6 == "showAll")
         {
            _loc7_ = _loc8_ = Math.min(param1 / param3,param2 / param4);
         }
         else if(param6 == "noBorder")
         {
            _loc7_ = _loc8_ = Math.max(param1 / param3,param2 / param4);
         }
         else if(param6 == "exactFit")
         {
            _loc7_ = param1 / param3;
            _loc8_ = param2 / param4;
         }
         if(!isFinite(_loc7_) || !isFinite(_loc8_) || _loc7_ <= 0 || _loc8_ <= 0)
         {
            return new Point(32,6);
         }
         var _loc9_:Number = (param1 - param3 * _loc7_) * 0.5;
         var _loc10_:Number = (param2 - param4 * _loc8_) * 0.5;
         if(param5.indexOf("L") >= 0)
         {
            _loc9_ = 0;
         }
         else if(param5.indexOf("R") >= 0)
         {
            _loc9_ = param1 - param3 * _loc7_;
         }
         if(param5.indexOf("T") >= 0)
         {
            _loc10_ = 0;
         }
         else if(param5.indexOf("B") >= 0)
         {
            _loc10_ = param2 - param4 * _loc8_;
         }
         return new Point(-_loc9_ / _loc7_ + 32,-_loc10_ / _loc8_ + 6);
      }
   }
}

