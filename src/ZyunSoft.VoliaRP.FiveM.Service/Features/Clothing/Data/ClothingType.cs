namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;

/// <summary>
/// Тип предмета в каталозі одягу. Рюкзак є окремим спорядженням персонажа.
/// Числові значення є внутрішніми номерами слотів, а не ID компонентів GTA.
/// </summary>
public enum ClothingType
{
	/// <summary>Маска.</summary>
	Mask = 1,

	/// <summary>Верхня частина тіла та руки.</summary>
	UpperBody = 2,

	/// <summary>Штани.</summary>
	Trousers = 3,

	/// <summary>Рюкзак; не є слотом аутфіта.</summary>
	Backpack = 4,

	/// <summary>Взуття.</summary>
	Footwear = 5,

	/// <summary>Аксесуар на шиї.</summary>
	NeckAccessory = 6,

	/// <summary>Нижній одяг.</summary>
	Undershirt = 7,

	/// <summary>Бронежилет.</summary>
	BodyArmor = 8,

	/// <summary>Декаль або нашивка.</summary>
	Decal = 9,

	/// <summary>Верхній одяг.</summary>
	Top = 10,

	/// <summary>Капелюх або шолом.</summary>
	Hat = 11,

	/// <summary>Окуляри.</summary>
	Glasses = 12,

	/// <summary>Сережки.</summary>
	Earrings = 13,

	/// <summary>Годинник.</summary>
	Watch = 14,

	/// <summary>Браслет.</summary>
	Bracelet = 15
}
