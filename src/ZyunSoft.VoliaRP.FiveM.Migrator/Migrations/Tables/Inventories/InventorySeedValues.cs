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
	internal const short CharacterAppearanceItemType = 2;
	internal const short CharacterHairItemType = 3;
	internal const short CharacterBeardItemType = 4;
	internal const short CharacterEyebrowItemType = 5;
	internal const short CharacterTattooItemType = 7;
	internal const short CharacterMakeupItemType = 8;
	internal const short CharacterBlushItemType = 9;
	internal const short CharacterLipstickItemType = 10;
}
