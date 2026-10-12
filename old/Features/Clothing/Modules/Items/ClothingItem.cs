using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Exceptions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items;

/// <summary>Предмет одягу з посиланням на запис каталогу та вибраною варіацією.</summary>
public sealed class ClothingItem : InventoryItem
{
	/// <summary>Створює предмет за зареєстрованою позицією каталогу.</summary>
	public ClothingItem(
		InventoryItemId id,
		ClothingCatalogOption catalogOption,
		string? variationCode = null)
		: this(id, CreateKey(catalogOption), variationCode)
	{
		if (variationCode is not null
			&& catalogOption.Definition.FindVariation(variationCode) is null)
		{
			throw new ClothingCatalogVariationNotFoundException();
		}
	}

	internal ClothingItem(
		InventoryItemId id,
		ClothingCatalogKey catalogKey,
		string? variationCode)
		: base(id, catalogKey.Type.ItemType)
	{
		CatalogKey = catalogKey;
		VariationCode = string.IsNullOrWhiteSpace(variationCode) ? null : variationCode.Trim();
	}

	/// <summary>Ключ зареєстрованої речі у відповідному каталозі одягу.</summary>
	public ClothingCatalogKey CatalogKey { get; }

	/// <summary>Обрана варіація або <see langword="null"/> для базового стану.</summary>
	public string? VariationCode { get; }

	private static ClothingCatalogKey CreateKey(ClothingCatalogOption catalogOption)
	{
		ArgumentNullException.ThrowIfNull(catalogOption);
		return new ClothingCatalogKey(
			catalogOption.Type,
			catalogOption.CollectionCode,
			catalogOption.Code);
	}
}
