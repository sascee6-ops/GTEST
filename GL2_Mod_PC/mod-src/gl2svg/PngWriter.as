package gl2svg
{
   import flash.display.BitmapData;
   import flash.utils.ByteArray;
   import flash.utils.Endian;
   
   public class PngWriter
   {
      
      private static var table:Vector.<uint> = makeTable();
      
      public function PngWriter()
      {
         super();
      }
      
      private static function makeTable() : Vector.<uint>
      {
         var _loc3_:uint = 0;
         var _loc4_:int = 0;
         var _loc1_:Vector.<uint> = new Vector.<uint>(256,true);
         var _loc2_:int = 0;
         while(_loc2_ < 256)
         {
            _loc3_ = uint(_loc2_);
            _loc4_ = 0;
            while(_loc4_ < 8)
            {
               _loc3_ = _loc3_ & 1 ? uint(0xEDB88320 ^ _loc3_ >>> 1) : uint(_loc3_ >>> 1);
               _loc4_++;
            }
            _loc1_[_loc2_] = _loc3_;
            _loc2_++;
         }
         return _loc1_;
      }
      
      private static function chunk(param1:ByteArray, param2:String, param3:ByteArray) : void
      {
         param1.writeUnsignedInt(param3.length);
         var _loc4_:uint = param1.position;
         param1.writeUTFBytes(param2);
         param1.writeBytes(param3);
         var _loc5_:uint = param1.position;
         var _loc6_:uint = 4294967295;
         var _loc7_:uint = _loc4_;
         while(_loc7_ < _loc5_)
         {
            _loc6_ = uint(table[(_loc6_ ^ param1[_loc7_]) & 0xFF] ^ _loc6_ >>> 8);
            _loc7_++;
         }
         param1.writeUnsignedInt(_loc6_ ^ 0xFFFFFFFF);
      }
      
      public static function encode(param1:BitmapData) : ByteArray
      {
         var _loc8_:int = 0;
         var _loc9_:uint = 0;
         var _loc2_:ByteArray = new ByteArray();
         _loc2_.endian = Endian.BIG_ENDIAN;
         _loc2_.writeUnsignedInt(2303741511);
         _loc2_.writeUnsignedInt(218765834);
         var _loc3_:ByteArray = new ByteArray();
         _loc3_.writeUnsignedInt(param1.width);
         _loc3_.writeUnsignedInt(param1.height);
         _loc3_.writeByte(8);
         _loc3_.writeByte(6);
         _loc3_.writeByte(0);
         _loc3_.writeByte(0);
         _loc3_.writeByte(0);
         chunk(_loc2_,"IHDR",_loc3_);
         var _loc4_:ByteArray = new ByteArray();
         // Packed ARGB bytes avoid a full-image AVM2 Vector of pixel objects at 4K.
         var pixels:ByteArray = param1.getPixels(param1.rect);
         pixels.endian = Endian.BIG_ENDIAN;
         pixels.position = 0;
         var _loc7_:int = 0;
         while(_loc7_ < param1.height)
         {
            _loc4_.writeByte(0);
            _loc8_ = 0;
            while(_loc8_ < param1.width)
            {
               _loc9_ = pixels.readUnsignedInt();
               _loc4_.writeUnsignedInt(uint(_loc9_ << 8 | _loc9_ >>> 24));
               _loc8_++;
            }
            _loc7_++;
         }
         pixels.clear();
         _loc4_.compress();
         chunk(_loc2_,"IDAT",_loc4_);
         chunk(_loc2_,"IEND",new ByteArray());
         _loc4_.clear();
         _loc2_.position = 0;
         return _loc2_;
      }
   }
}

