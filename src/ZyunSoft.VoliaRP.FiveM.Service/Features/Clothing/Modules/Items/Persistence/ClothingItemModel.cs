using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Persistence;

/// <summary>Рядок прив’язки предмета одягу до каталогу.</summary>
internal sealed class ClothingItemModel
{
	public long ItemId { get; init; }
	public short CatalogType { get; init; }
	public string CollectionCode { get; init; } = string.Empty;
	public string CatalogCode { get; init; } = string.Empty;
	public string? VariationCode { get; init; }

	internal ClothingItem ToDomain(ClothingCatalogTypeRegistry typeRegistry)
	{
		ArgumentNullException.ThrowIfNull(typeRegistry);
		return new ClothingItem(
			new InventoryItemId(ItemId),
			new ClothingCatalogKey(
				typeRegistry.Get(CatalogType),
				new ClothingCatalogCollectionCode(CollectionCode),
				CatalogCode),
			VariationCode);
	}

	internal static ClothingItemModel FromDomain(ClothingItem item)
	{
		ArgumentNullException.ThrowIfNull(item);
		return new ClothingItemModel
		{
			ItemId = item.Id.Value,
			CatalogType = item.CatalogKey.Type.Value,
			CollectionCode = item.CatalogKey.CollectionCode.Value,
			CatalogCode = item.CatalogKey.Code,
			VariationCode = item.VariationCode
		};
	}
}
