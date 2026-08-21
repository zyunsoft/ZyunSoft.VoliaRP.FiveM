using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Model;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Inventory.Catalog;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Inventory.Appearance;

public static class HairStyleCollection
{
	private static readonly int[] Values =
	[
		0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 25, 26, 27, 28, 29, 30, 31,
		32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61,
		62, 63, 64, 65, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 79, 80,
	];

	public static readonly AppearanceInventoryCollection Male = Create(CharacterModelGender.Male, "male", "Чоловіча зачіска");
	public static readonly AppearanceInventoryCollection Female = Create(CharacterModelGender.Female, "female", "Жіноча зачіска");

	public static bool ContainsRuntimeValue(int value) => Male.ContainsRuntimeValue(value) || Female.ContainsRuntimeValue(value);

	private static AppearanceInventoryCollection Create(CharacterModelGender gender, string genderKey, string name)
	{
		return new AppearanceInventoryCollection(Values.Select(value => CreateItem(gender, genderKey, name, value)));
	}

	private static AppearanceInventoryItem CreateItem(CharacterModelGender gender, string genderKey, string name, int value)
	{
		var id = new InventoryItemId($"appearance.hair.{genderKey}.{value}");
		var metadata = new Dictionary<string, string>
		{
			["gender"] = genderKey,
			["runtimeValue"] = value.ToString(System.Globalization.CultureInfo.InvariantCulture),
		};
		return new AppearanceInventoryItem(new InventoryItemDefinition(id, InventoryItemCategory.AppearanceHair, $"{name} #{value}", metadata), gender, value);
	}

}
