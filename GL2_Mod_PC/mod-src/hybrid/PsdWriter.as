package gl2svg
{
   import flash.display.BitmapData;
   import flash.utils.ByteArray;
   import flash.utils.Endian;
   
   public class PsdWriter
   {
      
      public function PsdWriter()
      {
         super();
      }
      
      public static function encode(param1:BitmapData, param2:Array) : ByteArray
      {
         var rec:Object = null;
         var bmp:BitmapData = null;
         var lx:int = 0;
         var ly:int = 0;
         var lw:int = 0;
         var lh:int = 0;
         var extra:ByteArray = null;
         var uname:String = null;
         var aname:String = null;
         var uni:ByteArray = null;
         var k:int = 0;
         var ch:int = 0;
         var chans:Array = null;
         var c:ByteArray = null;
         if(!param1 || !param2 || !param2.length)
         {
            throw new Error("Invalid PSD layers.");
         }
         var list:Array = [];
         flatten(param2,list);
         if(list.length > 4096)
         {
            throw new Error("PSD tree exceeds 4096 records.");
         }
         var W:int = param1.width;
         var H:int = param1.height;
         if(W > 30000 || H > 30000)
         {
            throw new Error("PSD canvas too large.");
         }
         var n:int = int(list.length);
         var encoded:Array = [];
         var i:int = 0;
         while(i < n)
         {
            rec = list[i];
            bmp = rec.bitmap as BitmapData;
            lx = int(rec.x);
            ly = int(rec.y);
            lw = bmp ? bmp.width : 0;
            lh = bmp ? bmp.height : 0;
            if(lx < 0 || ly < 0 || lx + lw > W || ly + lh > H)
            {
               throw new Error("PSD layer outside canvas.");
            }
            if(bmp)
            {
               encoded.push(rleLayer(bmp));
            }
            else
            {
               encoded.push(null);
            }
            i++;
         }
         var li:ByteArray = bytes();
         li.writeShort(-n);
         i = 0;
         while(i < n)
         {
            rec = list[i];
            bmp = rec.bitmap as BitmapData;
            lx = int(rec.x);
            ly = int(rec.y);
            lw = bmp ? bmp.width : 0;
            lh = bmp ? bmp.height : 0;
            li.writeInt(bmp ? ly : 0);
            li.writeInt(bmp ? lx : 0);
            li.writeInt(bmp ? ly + lh : 0);
            li.writeInt(bmp ? lx + lw : 0);
            li.writeShort(4);
            chans = encoded[i] as Array;
            k = 0;
            while(k < 4)
            {
               li.writeShort(k - 1);
               li.writeUnsignedInt(chans ? 2 + ByteArray(chans[k]).length : 2);
               k++;
            }
            li.writeUTFBytes(rec.section == 1 || rec.section == 2 ? "8BIMpass" : "8BIMnorm");
            li.writeByte(255);
            li.writeByte(0);
            li.writeByte(rec.visible === false ? 2 : 0);
            li.writeByte(0);
            extra = bytes();
            extra.writeUnsignedInt(0);
            extra.writeUnsignedInt(40);
            k = 0;
            while(k < 5)
            {
               extra.writeUnsignedInt(65535);
               extra.writeUnsignedInt(65535);
               k++;
            }
            uname = (String(rec.name || "Layer " + (i + 1))).substr(0,255);
            aname = uname.replace(/[^\x20-\x7e]/g,"_").substr(0,255);
            extra.writeByte(aname.length);
            extra.writeUTFBytes(aname);
            while(extra.length % 4)
            {
               extra.writeByte(0);
            }
            uni = bytes();
            uni.writeUnsignedInt(uname.length);
            k = 0;
            while(k < uname.length)
            {
               uni.writeShort(uname.charCodeAt(k));
               k++;
            }
            if(uni.length % 2)
            {
               uni.writeByte(0);
            }
            extra.writeUTFBytes("8BIMluni");
            extra.writeUnsignedInt(uni.length);
            extra.writeBytes(uni);
            extra.writeUTFBytes("8BIMlyid");
            extra.writeUnsignedInt(4);
            extra.writeUnsignedInt(i + 2);
            if(rec.section)
            {
               extra.writeUTFBytes("8BIMlsct");
               extra.writeUnsignedInt(4);
               extra.writeUnsignedInt(uint(rec.section));
            }
            li.writeUnsignedInt(extra.length);
            li.writeBytes(extra);
            i++;
         }
         i = 0;
         while(i < n)
         {
            chans = encoded[i] as Array;
            k = 0;
            while(k < 4)
            {
               if(chans)
               {
                  li.writeShort(1);
                  c = ByteArray(chans[k]);
                  li.writeBytes(c);
                  c.clear();
               }
               else
               {
                  li.writeShort(0);
               }
               k++;
            }
            encoded[i] = null;
            i++;
         }
         if(li.length % 2)
         {
            li.writeByte(0);
         }
         var res:ByteArray = bytes();
         var r:ByteArray = bytes();
         r.writeUnsignedInt(72 << 16);
         r.writeShort(1);
         r.writeShort(1);
         r.writeUnsignedInt(72 << 16);
         r.writeShort(1);
         r.writeShort(1);
         resource(res,1005,r);
         r = bytes();
         r.writeShort(0);
         resource(res,1024,r);
         r = bytes();
         k = 0;
         while(k < n)
         {
            r.writeShort(0);
            k++;
         }
         resource(res,1026,r);
         r = bytes();
         r.writeUnsignedInt(1);
         r.writeByte(1);
         ustr(r,"Adobe Photoshop");
         ustr(r,"Adobe Photoshop CC");
         r.writeUnsignedInt(1);
         resource(res,1057,r);
         r = bytes();
         k = 0;
         while(k < n)
         {
            r.writeByte(1);
            k++;
         }
         resource(res,1072,r);
         var out:ByteArray = bytes();
         out.writeUTFBytes("8BPS");
         out.writeShort(1);
         k = 0;
         while(k < 6)
         {
            out.writeByte(0);
            k++;
         }
         out.writeShort(4);
         out.writeUnsignedInt(H);
         out.writeUnsignedInt(W);
         out.writeShort(8);
         out.writeShort(3);
         out.writeUnsignedInt(0);
         out.writeUnsignedInt(res.length);
         out.writeBytes(res);
         out.writeUnsignedInt(4 + li.length + 4);
         out.writeUnsignedInt(li.length);
         out.writeBytes(li);
         li.clear();
         out.writeUnsignedInt(0);
         writeComposite(out,param1);
         out.position = 0;
         return out;
      }
      
      private static function resource(param1:ByteArray, param2:int, param3:ByteArray) : void
      {
         param1.writeUTFBytes("8BIM");
         param1.writeShort(param2);
         param1.writeShort(0);
         param1.writeUnsignedInt(param3.length);
         param1.writeBytes(param3);
         if(param3.length % 2)
         {
            param1.writeByte(0);
         }
      }
      
      private static function ustr(param1:ByteArray, param2:String) : void
      {
         param1.writeUnsignedInt(param2.length);
         var _loc3_:int = 0;
         while(_loc3_ < param2.length)
         {
            param1.writeShort(param2.charCodeAt(_loc3_));
            _loc3_++;
         }
      }
      
      private static function rleLayer(param1:BitmapData) : Array
      {
         var px:ByteArray = param1.getPixels(param1.rect);
         var w:int = param1.width;
         var h:int = param1.height;
         var result:Array = [];
         var off:int = 0;
         var counts:ByteArray = null;
         var data:ByteArray = null;
         var y:int = 0;
         var before:uint = 0;
         var chan:ByteArray = null;
         while(off < 4)
         {
            counts = bytes();
            data = bytes();
            y = 0;
            while(y < h)
            {
               before = data.length;
               packRow(px,y * w * 4 + off,w,data,false);
               counts.writeShort(data.length - before);
               y++;
            }
            chan = bytes();
            chan.writeBytes(counts);
            chan.writeBytes(data);
            counts.clear();
            data.clear();
            result.push(chan);
            off++;
         }
         px.clear();
         return result;
      }
      
      private static function writeComposite(param1:ByteArray, param2:BitmapData) : void
      {
         var px:ByteArray = param2.getPixels(param2.rect);
         var w:int = param2.width;
         var h:int = param2.height;
         var order:Array = [1,2,3,0];
         var counts:ByteArray = bytes();
         var data:ByteArray = bytes();
         var o:int = 0;
         var y:int = 0;
         var before:uint = 0;
         param1.writeShort(1);
         o = 0;
         while(o < 4)
         {
            y = 0;
            while(y < h)
            {
               before = data.length;
               packRow(px,y * w * 4 + int(order[o]),w,data,int(order[o]) != 0);
               counts.writeShort(data.length - before);
               y++;
            }
            o++;
         }
         px.clear();
         param1.writeBytes(counts);
         param1.writeBytes(data);
         counts.clear();
         data.clear();
      }
      
      private static function pixel(param1:ByteArray, param2:int, param3:Boolean) : int
      {
         var _loc4_:int = int(param1[param2]);
         var _loc5_:int = 0;
         if(param3)
         {
            _loc5_ = int(param1[param2 - (param2 & 3)]);
            _loc4_ = Math.round((_loc4_ * _loc5_ + 255 * (255 - _loc5_)) / 255);
         }
         return _loc4_;
      }
      
      private static function packRow(param1:ByteArray, param2:int, param3:int, param4:ByteArray, param5:Boolean) : void
      {
         var row:Vector.<int> = new Vector.<int>(param3,true);
         var x:int = 0;
         while(x < param3)
         {
            row[x] = pixel(param1,param2 + x * 4,param5);
            x++;
         }
         var i:int = 0;
         var j:int = 0;
         var start:int = 0;
         var run:int = 0;
         while(i < param3)
         {
            j = i;
            while(j + 1 < param3 && j - i < 127 && row[j] == row[j + 1])
            {
               j++;
            }
            run = j - i + 1;
            if(run >= 3)
            {
               param4.writeByte(257 - run);
               param4.writeByte(row[i]);
               i += run;
            }
            else
            {
               start = i;
               while(i < param3 && i - start < 128)
               {
                  if(i + 2 < param3 && row[i] == row[i + 1] && row[i] == row[i + 2])
                  {
                     break;
                  }
                  i++;
               }
               param4.writeByte(i - start - 1);
               while(start < i)
               {
                  param4.writeByte(row[start]);
                  start++;
               }
            }
         }
      }
      
      private static function flatten(param1:Array, param2:Array) : void
      {
         var _loc3_:Object = null;
         for each(_loc3_ in param1)
         {
            if(_loc3_.children is Array)
            {
               param2.push({
                  "name":"</Layer group>",
                  "section":3
               });
               flatten(_loc3_.children,param2);
               param2.push({
                  "name":_loc3_.name,
                  "section":1,
                  "visible":_loc3_.visible
               });
            }
            else
            {
               param2.push(_loc3_);
            }
         }
      }
      
      private static function bytes() : ByteArray
      {
         var _loc1_:ByteArray = new ByteArray();
         _loc1_.endian = Endian.BIG_ENDIAN;
         return _loc1_;
      }
   }
}

