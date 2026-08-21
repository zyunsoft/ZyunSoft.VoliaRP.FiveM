using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Model;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Inventory.Catalog;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Inventory.Appearance;

public static class BeardStyleCollection
{
	private static readonly int[] Values =
	[
		-1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28,
	];

	public static readonly AppearanceInventoryCollection Male = new(Values.Select(CreateItem));

	public static bool ContainsRuntimeValue(int value) => Male.ContainsRuntimeValue(value);

	private static AppearanceInventoryItem CreateItem(int value)
	{
		var id = new InventoryItemId($"appearance.beard.male.{value}");
		var metadata = new Dictionary<string, string>
		{
			["gender"] = "male",
			["runtimeValue"] = value.ToString(System.Globalization.CultureInfo.InvariantCulture),
		};
		return new AppearanceInventoryItem(new InventoryItemDefinition(id, InventoryItemCategory.AppearanceBeard, $"Борода #{value}", metadata), CharacterModelGender.Male, value);
	}

}
