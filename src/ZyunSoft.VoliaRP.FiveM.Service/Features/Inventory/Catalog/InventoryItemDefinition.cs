namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Inventory.Catalog;

public enum InventoryItemCategory
{
	AppearanceHair,
	AppearanceEyebrows,
	AppearanceBeard,
}

/// <summary>Незмінний опис предмета каталогу. Належність гравцеві та кількість зберігатимуться окремо.</summary>
public sealed record InventoryItemDefinition(
	InventoryItemId Id,
	InventoryItemCategory Category,
	string Name,
	IReadOnlyDictionary<string, string> Metadata);
