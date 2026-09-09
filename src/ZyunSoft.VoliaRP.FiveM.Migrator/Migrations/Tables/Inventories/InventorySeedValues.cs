namespace ZyunSoft.VoliaRP.FiveM.Migrator.Migrations.Tables.Inventories;

/// <summary>
/// Значення базових типів інвентаря, які потрібні міграціям.
/// </summary>
internal static class InventorySeedValues
{
	internal const short UserOwnerType = 1;
	internal const short CharacterOwnerType = 2;
	internal const short ItemOwnerType = 3;

	internal const short PrimaryInventoryType = 1;
	internal const short AppearanceInventoryType = 2;
	internal const short NestedInventoryType = 3;

	internal const short CharacterItemType = 1;
}
