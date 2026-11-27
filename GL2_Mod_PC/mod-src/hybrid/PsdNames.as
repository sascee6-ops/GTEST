package gl2svg
{
   import flash.display.DisplayObject;
   import flash.display.Shape;
   import flash.utils.getQualifiedClassName;
   
   public class PsdNames
   {
      
      private static const NAMES:Object = {
         "char":"Персонаж",
         "pupil":"Зрачок",
         "ahoge":"Прядь волос",
         "belt1":"Пояс 1",
         "belt2":"Пояс 2",
         "faceacc1":"Аксессуар лица 1",
         "faceacc2":"Аксессуар лица 2",
         "footacc":"Аксессуар ноги",
         "hat1":"Головной убор 1",
         "hat2":"Головной убор 2",
         "jacket":"Куртка",
         "scarf":"Шарф",
         "scarf1":"Шарф 1",
         "scarf2":"Шарф 2",
         "shoulderacc":"Аксессуар плеча",
         "sock":"Носок",
         "wrist":"Аксессуар запястья",
         "head":"Голова",
         "body":"Тело",
         "shadow":"Тень",
         "backshoulder":"Дальнее плечо",
         "shoulder":"Ближнее плечо",
         "backhand":"Дальняя кисть",
         "handx":"Кисть",
         "backthigh":"Дальнее бедро",
         "thigh":"Ближнее бедро",
         "backfoot":"Дальняя стопа",
         "foot":"Ближняя стопа",
         "belt":"Пояс",
         "skinx":"Кожа",
         "sleeve":"Рукав",
         "pants":"Брюки",
         "shoe":"Обувь",
         "shirt":"Рубашка",
         "logo":"Рисунок на одежде",
         "headshape":"Форма головы",
         "ear1":"Ухо 1",
         "ear2":"Ухо 2",
         "mouth":"Рот",
         "rearhair":"Задние волосы",
         "fronthair":"Передние волосы",
         "backhair":"Задние волосы",
         "ponytail":"Хвост волос",
         "eye1":"Глаз 1",
         "eye2":"Глаз 2",
         "eyebrow1":"Бровь 1",
         "eyebrow2":"Бровь 2",
         "sclera":"Белок глаза",
         "eyeball":"Радужка и зрачок",
         "eyeshape":"Контур глаза",
         "eyelight":"Блики глаза",
         "nose":"Нос",
         "hat":"Головной убор",
         "glasses":"Очки",
         "cape":"Плащ",
         "wing":"Крыло",
         "tail":"Хвост"
      };
      
      public function PsdNames()
      {
         super();
      }
      
      public static function label(param1:DisplayObject, param2:int) : String
      {
         var _loc3_:String = param1.name || "";
         var _loc4_:String = _loc3_;
         if(!_loc4_ || /^instance\d+$/.test(_loc4_))
         {
            _loc4_ = getQualifiedClassName(param1).replace("::",".").split(".").pop();
            if(_loc4_ == "Sprite" || _loc4_ == "Shape" || _loc4_ == "MovieClip")
            {
               _loc4_ = param1 is Shape ? "Контуры" : "Детали";
            }
            else
            {
               _loc4_ = _loc4_.replace(/_\d+$/,"");
            }
         }
         if(NAMES[_loc3_])
         {
            _loc4_ = NAMES[_loc3_] + " [" + _loc3_ + "]";
         }
         else if(/^c\d+$/.test(_loc3_))
         {
            _loc4_ = "Деталь цвета [" + _loc3_ + "]";
         }
         return ("00" + (param2 + 1)).substr(-3) + " " + _loc4_;
      }
   }
}

