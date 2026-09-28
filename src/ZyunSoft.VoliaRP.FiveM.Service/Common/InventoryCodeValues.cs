namespace ZyunSoft.VoliaRP.FiveM.Service.Common;

/// <summary>
/// Реєстр кодів власників, інвентарів, типів предметів і контексту операцій.
/// Значення зберігаються в базі даних, тому їх не можна змінювати.
/// </summary>
internal static class InventoryCodeValues
{
	public static class User
	{
		public const short OwnerType = 1;

		public static class Inventories
		{
			public const short Primary = 1;
		}
	}

	public static class Character
	{
		public const short OwnerType = 2;

		public static class Inventories
		{
			public const short Appearance = 2;
		}

		public const short ItemType = 1;

		public static class Appearance
		{
			public static class ItemTypes
			{
				public const short Face = 2;
				public const short Hair = 3;
				public const short Eyebrow = 4;
				public const short Beard = 5;
				public const short Makeup = 6;
				public const short Blush = 7;
				public const short Lipstick = 8;
				public const short Clothing = 9;
				public const short Prop = 10;
				public const short Tattoo = 11;
			}
		}
	}

	/// <summary>
	/// Спільні коди контексту журналу операцій.
	/// </summary>
	public static class Operation
	{
		public static class Actors
		{
			public const short User = 1;
			public const short Character = 2;
		}

		public static class Sources
		{
			public const short Registration = 1;
			public const short ItemCreation = 2;
		}
	}

	public static class Item
	{
		public const short OwnerType = 3;
	}
}
