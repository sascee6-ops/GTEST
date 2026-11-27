package gl2svg
{
   import flash.accessibility.AccessibilityProperties;
   import flash.display.GradientType;
   import flash.display.Sprite;
   import flash.events.MouseEvent;
   import flash.filters.GlowFilter;
   import flash.geom.Matrix;
   import flash.geom.Point;
   import flash.text.TextField;
   import flash.text.TextFieldAutoSize;
   import flash.text.TextFormat;
   
   public class ExportButton extends Sprite
   {
      
      private var formatLabel:String;
      
      private var caption:TextField;
      
      private var cool:Boolean;
      
      private var over:Boolean = false;
      
      private var down:Boolean = false;
      
      private var detail:String = "";
      
      private var tooltip:TextField;
      
      public function ExportButton(param1:String, param2:Boolean = true)
      {
         super();
         this.formatLabel = param1;
         this.cool = param2;
         name = "export" + param1 + "Button";
         buttonMode = true;
         mouseChildren = false;
         this.redraw();
         var _loc3_:TextField = this.text(param1,24,15,31);
         addChild(_loc3_);
         this.caption = this.text("EXPORT",12,2,20);
         this.caption.defaultTextFormat = new TextFormat("_sans",12,16777215,true,null,null,null,null,"center");
         addChild(this.caption);
         accessibilityProperties = new AccessibilityProperties();
         accessibilityProperties.name = "Export " + param1;
         addEventListener(MouseEvent.ROLL_OVER,this.rollOver);
         addEventListener(MouseEvent.ROLL_OUT,this.rollOut);
         addEventListener(MouseEvent.MOUSE_DOWN,this.press);
         addEventListener(MouseEvent.MOUSE_UP,this.release);
      }
      
      private function text(param1:String, param2:int, param3:Number, param4:Number) : TextField
      {
         var _loc5_:TextField = new TextField();
         _loc5_.defaultTextFormat = new TextFormat("_sans",param2,16777215,true,null,null,null,null,"center");
         _loc5_.text = param1;
         _loc5_.x = 4;
         _loc5_.y = param3;
         _loc5_.width = 104;
         _loc5_.height = param4;
         _loc5_.selectable = false;
         _loc5_.mouseEnabled = false;
         _loc5_.filters = [new GlowFilter(3155782,1,3,3,8,1)];
         return _loc5_;
      }
      
      private function redraw() : void
      {
         graphics.clear();
         graphics.lineStyle(3,3155782,1,true);
         graphics.beginFill(16777215);
         graphics.drawRoundRect(1.5,1.5,109,51,15,15);
         graphics.endFill();
         var _loc1_:Matrix = new Matrix();
         _loc1_.createGradientBox(102,44,Math.PI / 2,5,5);
         var _loc2_:Array = this.cool ? [9232127,4425688] : [14139903,9134541];
         if(this.over)
         {
            _loc2_ = this.cool ? [11660543,5609961] : [15128575,10582752];
         }
         if(this.down)
         {
            _loc2_ = this.cool ? [7391730,3438017] : [12822510,7951289];
         }
         graphics.lineStyle(1.5,16777215,1,true);
         graphics.beginGradientFill(GradientType.LINEAR,_loc2_,[1,1],[0,255],_loc1_);
         graphics.drawRoundRect(5,5,102,44,10,10);
         graphics.endFill();
         graphics.lineStyle(2,16777215,0.65,true);
         graphics.moveTo(13,9);
         graphics.lineTo(98,9);
      }
      
      public function setNote(param1:String, param2:String) : void
      {
         this.caption.text = param1;
         this.detail = param2;
         accessibilityProperties.description = param2;
         this.hideTip();
         if(this.over)
         {
            this.showTip();
         }
      }
      
      private function rollOver(param1:MouseEvent) : void
      {
         this.over = true;
         this.redraw();
         this.showTip();
      }
      
      private function rollOut(param1:MouseEvent) : void
      {
         this.over = false;
         this.down = false;
         this.redraw();
         this.hideTip();
      }
      
      private function press(param1:MouseEvent) : void
      {
         this.down = true;
         this.redraw();
         this.hideTip();
      }
      
      private function release(param1:MouseEvent) : void
      {
         this.down = false;
         this.redraw();
      }
      
      private function showTip() : void
      {
         if(!this.detail.length || !stage)
         {
            return;
         }
         this.hideTip();
         this.tooltip = new TextField();
         this.tooltip.defaultTextFormat = new TextFormat("_sans",12,3155782,true);
         this.tooltip.width = 300;
         this.tooltip.multiline = true;
         this.tooltip.wordWrap = true;
         this.tooltip.autoSize = TextFieldAutoSize.LEFT;
         this.tooltip.selectable = false;
         this.tooltip.mouseEnabled = false;
         this.tooltip.text = this.detail;
         this.tooltip.filters = [new GlowFilter(16777215,1,3,3,10,1)];
         var _loc1_:Point = parent.localToGlobal(new Point(6,80));
         this.tooltip.x = _loc1_.x;
         this.tooltip.y = _loc1_.y;
         stage.addChild(this.tooltip);
      }
      
      public function clearHover() : void
      {
         this.over = false;
         this.down = false;
         this.hideTip();
         this.redraw();
      }
      
      private function hideTip() : void
      {
         if(Boolean(this.tooltip) && Boolean(this.tooltip.parent))
         {
            this.tooltip.parent.removeChild(this.tooltip);
         }
         this.tooltip = null;
      }
   }
}

