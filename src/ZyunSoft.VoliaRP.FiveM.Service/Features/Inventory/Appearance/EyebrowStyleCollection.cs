using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Model;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Inventory.Catalog;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Inventory.Appearance;

public static class EyebrowStyleCollection
{
	private static readonly int[] Values =
	[
		-1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33,
	];

	public static readonly AppearanceInventoryCollection Male = Create(CharacterModelGender.Male, "male", "Чоловічі брови");
	public static readonly AppearanceInventoryCollection Female = Create(CharacterModelGender.Female, "female", "Жіночі брови");

	public static bool ContainsRuntimeValue(int value) => Male.ContainsRuntimeValue(value) || Female.ContainsRuntimeValue(value);

	private static AppearanceInventoryCollection Create(CharacterModelGender gender, string genderKey, string name)
	{
		return new AppearanceInventoryCollection(Values.Select(value => CreateItem(gender, genderKey, name, value)));
	}

	private static AppearanceInventoryItem CreateItem(CharacterModelGender gender, string genderKey, string name, int value)
	{
		var id = new InventoryItemId($"appearance.eyebrows.{genderKey}.{value}");
		var metadata = new Dictionary<string, string>
		{
			["gender"] = genderKey,
			["runtimeValue"] = value.ToString(System.Globalization.CultureInfo.InvariantCulture),
		};
		return new AppearanceInventoryItem(new InventoryItemDefinition(id, InventoryItemCategory.AppearanceEyebrows, $"{name} #{value}", metadata), gender, value);
	}

}
