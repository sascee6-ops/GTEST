package gl2svg
{
   import flash.display.*;
   import flash.events.*;
   import flash.geom.Point;
   import flash.net.FileReference;
   import flash.text.*;
   import flash.ui.Keyboard;
   import flash.utils.ByteArray;
   
   public class SvgMod extends Sprite
   {
      
      private static var installed:Boolean = false;
      
      private var game:MovieClip;
      
      private var toolbar:Sprite;
      
      private var uiWanted:Boolean = true;
      
      private var svgButton:ExportButton;
      
      private var psdButton:ExportButton;
      
      private var pngButton:ExportButton;
      
      private var pngMenu:Sprite;
      
      private var png1024Button:ExportButton;
      
      private var png2048Button:ExportButton;
      
      private var png4096Button:ExportButton;
      
      private var activeButton:ExportButton;
      
      private var saving:FileReference;
      
      private var pendingWarnings:Array;
      
      private var lastXML:String;
      
      private var lastPSD:ByteArray;
      
      private var saveFormat:String = "SVG";
      
      private var count:int;
      
      private var groupCount:int = 0;
      
      public function SvgMod(param1:Object = null)
      {
         var gameRoot:Object = param1;
         super();
         if(!gameRoot || installed)
         {
            return;
         }
         this.game = gameRoot as MovieClip;
         if(!this.game)
         {
            return;
         }
         installed = true;
         try
         {
            if(this.game.stage)
            {
               this.attach();
            }
            else
            {
               this.game.addEventListener(Event.ADDED_TO_STAGE,this.added);
            }
         }
         catch(error:Error)
         {
         }
      }
      
      private function added(param1:Event) : void
      {
         var e:Event = param1;
         this.game.removeEventListener(Event.ADDED_TO_STAGE,this.added);
         try
         {
            this.attach();
         }
         catch(error:Error)
         {
         }
      }
      
      private function attach() : void
      {
         this.toolbar = new Sprite();
         this.toolbar.name = "GL2_EXPORT_ONLY_1_1";
         this.toolbar.x = 32;
         this.toolbar.y = 6;
         this.toolbar.mouseEnabled = true;
         this.toolbar.visible = false;
         this.toolbar.graphics.lineStyle(3,3551310);
         this.toolbar.graphics.beginFill(4541301);
         this.toolbar.graphics.drawRoundRect(0,0,370,74,16,16);
         this.toolbar.graphics.endFill();
         this.toolbar.graphics.lineStyle(1.5,15000575);
         this.toolbar.graphics.drawRoundRect(4,4,362,66,12,12);
         this.svgButton = new ExportButton("SVG",true);
         this.svgButton.x = 10;
         this.svgButton.y = 10;
         this.psdButton = new ExportButton("PSD",false);
         this.psdButton.x = 128;
         this.psdButton.y = 10;
         this.toolbar.addChild(this.svgButton);
         this.toolbar.addChild(this.psdButton);
         this.pngButton = new ExportButton("PNG",true);
         this.pngButton.x = 246;
         this.pngButton.y = 10;
         this.toolbar.addChild(this.pngButton);
         this.pngButton.addEventListener(MouseEvent.CLICK,this.pngClick);
         this.pngMenu = new Sprite();
         this.pngMenu.name = "GL2_PNG_SIZE_MENU";
         this.pngMenu.visible = false;
         this.pngMenu.y = 82;
         this.pngMenu.graphics.lineStyle(3,3551310);
         this.pngMenu.graphics.beginFill(4541301);
         this.pngMenu.graphics.drawRoundRect(0,0,370,70,16,16);
         this.pngMenu.graphics.endFill();
         this.pngMenu.graphics.lineStyle(1.5,15000575);
         this.pngMenu.graphics.drawRoundRect(4,4,362,62,12,12);
         this.toolbar.addChild(this.pngMenu);
         this.png1024Button = new ExportButton("1024",false);
         this.png1024Button.x = 10;
         this.png1024Button.y = 8;
         this.pngMenu.addChild(this.png1024Button);
         this.png2048Button = new ExportButton("2048",false);
         this.png2048Button.x = 128;
         this.png2048Button.y = 8;
         this.pngMenu.addChild(this.png2048Button);
         this.png4096Button = new ExportButton("4096",true);
         this.png4096Button.x = 246;
         this.png4096Button.y = 8;
         this.pngMenu.addChild(this.png4096Button);
         this.png1024Button.addEventListener(MouseEvent.CLICK,this.resolutionClick);
         this.png2048Button.addEventListener(MouseEvent.CLICK,this.resolutionClick);
         this.png4096Button.addEventListener(MouseEvent.CLICK,this.resolutionClick);
         this.svgButton.addEventListener(MouseEvent.CLICK,this.exportClick);
         this.psdButton.addEventListener(MouseEvent.CLICK,this.psdClick);
         this.toolbar.addEventListener(MouseEvent.MOUSE_DOWN,this.stopMouse);
         this.toolbar.addEventListener(MouseEvent.MOUSE_UP,this.stopMouse);
         this.toolbar.addEventListener(MouseEvent.CLICK,this.stopMouse);
         this.game.stage.addChild(this.toolbar);
         this.game.stage.addEventListener(Event.ENTER_FRAME,this.syncUI,false,0,true);
         this.game.stage.addEventListener(KeyboardEvent.KEY_DOWN,this.keyDown,false,0,true);
      }
      
      private function syncUI(param1:Event = null) : void
      {
         var onHome:Boolean;
         this.positionToolbar();
         onHome = false;
         try
         {
            onHome = this.game.currentLabel == "home";
         }
         catch(ignored:Error)
         {
         }
         this.toolbar.visible = this.uiWanted && onHome && this.getTarget() != null;
         if(!this.toolbar.visible)
         {
            this.pngMenu.visible = false;
         }
      }
      
      private function positionToolbar() : void
      {
         var _loc2_:Number;
         var _loc3_:Number;
         var _loc4_:Point;
         var _loc1_:Stage = this.game.stage;
         if(!_loc1_)
         {
            return;
         }
         _loc2_ = _loc1_.stageWidth;
         _loc3_ = _loc1_.stageHeight;
         try
         {
            if(_loc1_.fullScreenWidth > 0 && _loc1_.fullScreenHeight > 0)
            {
               _loc2_ = _loc1_.fullScreenWidth;
               _loc3_ = _loc1_.fullScreenHeight;
            }
         }
         catch(ignored:Error)
         {
         }
         _loc4_ = ToolbarLayout.position(_loc2_,_loc3_,this.game.loaderInfo.width,this.game.loaderInfo.height,_loc1_.align,_loc1_.scaleMode);
         this.toolbar.x = _loc4_.x;
         this.toolbar.y = _loc4_.y;
      }
      
      private function stopMouse(param1:MouseEvent) : void
      {
         param1.stopPropagation();
      }
      
      private function keyDown(param1:KeyboardEvent) : void
      {
         if(param1.keyCode == Keyboard.F8)
         {
            this.pngButton.clearHover();
            this.svgButton.clearHover();
            this.psdButton.clearHover();
            this.clearPngMenuHover();
            this.pngMenu.visible = false;
            this.uiWanted = !this.uiWanted;
            this.syncUI();
         }
      }
      
      private function status(param1:String) : void
      {
         if(!this.activeButton)
         {
            return;
         }
         var _loc2_:String = "EXPORT";
         if(param1.indexOf("Saving") == 0)
         {
            _loc2_ = "SAVING";
         }
         else if(param1.indexOf("Saved") == 0)
         {
            _loc2_ = "SAVED";
         }
         else if(param1.indexOf("cancelled") >= 0)
         {
            _loc2_ = "CANCELLED";
         }
         else
         {
            _loc2_ = "ERROR";
         }
         this.activeButton.setNote(_loc2_,param1);
      }
      
      private function effectiveVisible(param1:DisplayObject) : Boolean
      {
         if(!param1 || !param1.stage)
         {
            return false;
         }
         var _loc2_:DisplayObject = param1;
         while(_loc2_)
         {
            if(!_loc2_.visible || _loc2_.alpha <= 0)
            {
               return false;
            }
            _loc2_ = _loc2_.parent;
         }
         return param1.width > 0 && param1.height > 0;
      }
      
      private function getTarget() : DisplayObject
      {
         var _loc1_:DisplayObject = null;
         try
         {
            _loc1_ = this.game["char"] as DisplayObject;
         }
         catch(error:Error)
         {
         }
         return this.effectiveVisible(_loc1_) ? _loc1_ : null;
      }
      
      private function exportClick(param1:MouseEvent) : void
      {
         var target:DisplayObject;
         var exporter:SvgExporter = null;
         var fileName:String = null;
         var e:MouseEvent = param1;
         e.stopPropagation();
         if(this.saving)
         {
            return;
         }
         this.pngMenu.visible = false;
         this.activeButton = this.svgButton;
         target = this.getTarget();
         if(!target)
         {
            this.status("Open the character editor before exporting.");
            return;
         }
         try
         {
            this.saveFormat = "SVG";
            exporter = new SvgExporter();
            this.lastXML = SvgPivots.withPivots(exporter.exportCharacter(target),target);
            this.pendingWarnings = exporter.lastWarnings;
            this.count = exporter.lastPathCount;
            fileName = "GL2-character";
            try
            {
               if(target == this.game["char"] && Boolean(this.game["namex"]))
               {
                  fileName = String(this.game["namex"]);
               }
            }
            catch(ignored:Error)
            {
            }
            fileName = fileName.replace(/[\\\/:*?"<>|\x00-\x1f]/g,"_").substr(0,80);
            if(!fileName.length)
            {
               fileName = "GL2-character";
            }
            this.saving = new FileReference();
            this.saving.addEventListener(Event.COMPLETE,this.saved);
            this.saving.addEventListener(Event.CANCEL,this.cancelled);
            this.saving.addEventListener(IOErrorEvent.IO_ERROR,this.saveError);
            this.status("Saving " + this.count + " vector paths...");
            this.saving.save(this.lastXML,fileName + ".svg");
         }
         catch(error:Error)
         {
            cleanupSave();
            status("SVG error: " + error.message);
         }
      }
      
      private function pngClick(param1:MouseEvent) : void
      {
         var e:MouseEvent = param1;
         e.stopPropagation();
         if(this.saving)
         {
            return;
         }
         this.activeButton = this.pngButton;
         if(!this.getTarget())
         {
            this.status("Open the character editor before exporting.");
            return;
         }
         this.pngMenu.visible = !this.pngMenu.visible;
         if(this.pngMenu.visible)
         {
            this.clearPngMenuHover();
         }
      }
      
      private function resolutionClick(param1:MouseEvent) : void
      {
         var size:int = 4096;
         var e:MouseEvent = param1;
         e.stopPropagation();
         if(this.saving)
         {
            return;
         }
         if(e.currentTarget == this.png1024Button)
         {
            size = 1024;
         }
         else if(e.currentTarget == this.png2048Button)
         {
            size = 2048;
         }
         this.pngMenu.visible = false;
         this.clearPngMenuHover();
         var target:DisplayObject = this.getTarget();
         if(!target)
         {
            this.status("Open the character editor before exporting.");
            return;
         }
         this.exportPng(target,size);
      }
      
      private function clearPngMenuHover() : void
      {
         this.png1024Button.clearHover();
         this.png2048Button.clearHover();
         this.png4096Button.clearHover();
      }
      
      private function exportPng(target:DisplayObject, size:int) : void
      {
         var exporter:PngExporter = null;
         var fileName:String = null;
         this.activeButton = this.pngButton;
         try
         {
            this.saveFormat = "PNG";
            exporter = new PngExporter();
            this.lastPSD = exporter.exportCharacter(target,size);
            this.count = 1;
            this.pendingWarnings = [];
            fileName = "GL2-character";
            try
            {
               if(this.game["namex"])
               {
                  fileName = String(this.game["namex"]);
               }
            }
            catch(ignored:Error)
            {
            }
            fileName = fileName.replace(/[\\\/:*?"<>|\x00-\x1f]/g,"_").substr(0,80);
            if(!fileName.length)
            {
               fileName = "GL2-character";
            }
            this.saving = new FileReference();
            this.saving.addEventListener(Event.COMPLETE,this.saved);
            this.saving.addEventListener(Event.CANCEL,this.cancelled);
            this.saving.addEventListener(IOErrorEvent.IO_ERROR,this.saveError);
            this.status("Saving transparent PNG " + exporter.lastWidth + " x " + exporter.lastHeight + "...");
            this.saving.save(this.lastPSD,fileName + ".png");
         }
         catch(error:Error)
         {
            cleanupSave();
            status("PNG error: " + error.message);
         }
      }
      
      private function psdClick(param1:MouseEvent) : void
      {
         var target:DisplayObject;
         var exporter:PsdExport2 = null;
         var fileName:String = null;
         var e:MouseEvent = param1;
         e.stopPropagation();
         if(this.saving)
         {
            return;
         }
         this.pngMenu.visible = false;
         this.activeButton = this.psdButton;
         target = this.getTarget();
         if(!target)
         {
            this.status("Open the character editor before exporting.");
            return;
         }
         try
         {
            this.saveFormat = "PSD";
            exporter = new PsdExport2();
            this.lastPSD = exporter.exportCharacter(target,true);
            this.count = exporter.lastLayerCount;
            this.groupCount = exporter.lastGroupCount;
            this.pendingWarnings = exporter.lastWarnings;
            fileName = "GL2-character";
            try
            {
               if(target == this.game["char"] && Boolean(this.game["namex"]))
               {
                  fileName = String(this.game["namex"]);
               }
            }
            catch(ignored:Error)
            {
            }
            fileName = fileName.replace(/[\\\/:*?"<>|\x00-\x1f]/g,"_").substr(0,80);
            if(!fileName.length)
            {
               fileName = "GL2-character";
            }
            this.saving = new FileReference();
            this.saving.addEventListener(Event.COMPLETE,this.saved);
            this.saving.addEventListener(Event.CANCEL,this.cancelled);
            this.saving.addEventListener(IOErrorEvent.IO_ERROR,this.saveError);
            this.status("Saving PSD: " + this.count + " layers / " + this.groupCount + " groups, " + exporter.lastWidth + " x " + exporter.lastHeight + "...");
            this.saving.save(this.lastPSD,fileName + ".psd");
         }
         catch(error:Error)
         {
            cleanupSave();
            status("PSD error: " + error.message);
         }
      }
      
      private function saved(param1:Event) : void
      {
         var _loc2_:String = "Saved " + this.count + (this.saveFormat == "PSD" ? " PSD layers / " + this.groupCount + " groups." : " paths.");
         if(Boolean(this.pendingWarnings) && Boolean(this.pendingWarnings.length))
         {
            _loc2_ += this.saveFormat == "PSD" ? " Compare hidden reference group." : " Check SVG <desc> for limitations.";
         }
         if(this.saveFormat == "PNG")
         {
            _loc2_ = "Saved transparent PNG.";
         }
         this.cleanupSave();
         this.status(_loc2_);
      }
      
      private function cancelled(param1:Event) : void
      {
         this.cleanupSave();
         this.status("Save cancelled.");
      }
      
      private function saveError(param1:IOErrorEvent) : void
      {
         this.cleanupSave();
         this.status("Save error: " + param1.text);
      }
      
      private function cleanupSave() : void
      {
         if(this.saving)
         {
            this.saving.removeEventListener(Event.COMPLETE,this.saved);
            this.saving.removeEventListener(Event.CANCEL,this.cancelled);
            this.saving.removeEventListener(IOErrorEvent.IO_ERROR,this.saveError);
         }
         this.saving = null;
         this.lastXML = null;
         if(this.lastPSD)
         {
            this.lastPSD.clear();
         }
         this.lastPSD = null;
      }
   }
}

