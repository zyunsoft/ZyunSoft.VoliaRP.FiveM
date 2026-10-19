using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Backpacks.Models;

/// <summary>Дані збереженого рюкзака.</summary>
internal sealed class ClothingBackpackModel
{
	public Guid Id { get; init; }
	public string Code { get; init; } = string.Empty;
	public short Type { get; init; }
	public short DefaultType { get; init; }
	public short Gender { get; init; }
	public long WeightGrams { get; init; }
	public int MaximumStackSize { get; init; }
	public int Quantity { get; init; }

	public ClothingBackpack ToDomain()
	{
		InventoryItemTemplate inventoryTemplate = new(
			new CatalogCode(Code),
			new InventoryWeight(WeightGrams),
			MaximumStackSize);
		ClothingBackpackDefinition definition = new(
			inventoryTemplate,
			(ClothingBackpackType)DefaultType,
			ClothingGender.From(Gender));
		return new ClothingBackpack(Id, definition, (ClothingBackpackType)Type);
	}
}
