namespace ZyunSoft.VoliaRP.FiveM.Service.Common;

/// <summary>
/// Централізовані коди власників і предметів ядра інвентаря.
/// </summary>
internal static class InventoryCodeValues
{
	/// <summary>
	/// Глобальні коди типів власників інвентарів.
	/// </summary>
	internal static class OwnerTypes
	{
		/// <summary>Інвентар належить персонажу.</summary>
		internal const int Character = 1;

		/// <summary>Інвентар належить предмету-контейнеру.</summary>
		internal const int Item = 2;
	}

	/// <summary>
	/// Глобальні коди типів предметів, що зберігаються в інвентарях.
	/// </summary>
	internal static class Items
	{
		/// <summary>Предмети та комплекти одягу.</summary>
		internal static class Clothing
		{
			/// <summary>Маска.</summary>
			internal const int Mask = 1;

			/// <summary>Верхній одяг.</summary>
			internal const int UpperBody = 2;

			/// <summary>Штани.</summary>
			internal const int Legs = 3;

			/// <summary>Рюкзак.</summary>
			internal const int Backpack = 4;

			/// <summary>Взуття.</summary>
			internal const int Footwear = 5;

			/// <summary>Аксесуари.</summary>
			internal const int Accessories = 6;

			/// <summary>Нижній шар одягу.</summary>
			internal const int Undershirt = 7;

			/// <summary>Бронежилет.</summary>
			internal const int BodyArmor = 8;

			/// <summary>Накладні елементи одягу.</summary>
			internal const int Decals = 9;

			/// <summary>Головний убір.</summary>
			internal const int Headwear = 10;

			/// <summary>Окуляри.</summary>
			internal const int Glasses = 11;

			/// <summary>Сережки.</summary>
			internal const int Ears = 12;

			/// <summary>Годинник.</summary>
			internal const int Watch = 13;

			/// <summary>Браслет.</summary>
			internal const int Bracelet = 14;

			/// <summary>Торс і руки.</summary>
			internal const int Torso = 15;

			/// <summary>Переносимий комплект одягу.</summary>
			internal const int Outfit = 16;
		}
	}
}
