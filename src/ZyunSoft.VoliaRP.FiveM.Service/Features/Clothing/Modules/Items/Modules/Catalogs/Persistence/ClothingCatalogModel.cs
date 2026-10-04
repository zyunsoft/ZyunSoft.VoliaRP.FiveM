using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Data;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Persistence;

/// <summary>Рядок каталогу одягу на рівні persistence.</summary>
internal sealed class ClothingCatalogModel
{
	public long Id { get; init; }
	public short Type { get; init; }
	public string Code { get; init; } = string.Empty;
	public string Name { get; init; } = string.Empty;
	public string CollectionCode { get; init; } = string.Empty;
	public string DataJson { get; init; } = string.Empty;
	public bool IsEnabled { get; init; }

	internal ClothingCatalogOption ToDomain(ClothingCatalogTypeRegistry typeRegistry)
	{
		ArgumentNullException.ThrowIfNull(typeRegistry);
		ClothingCatalogOptionDefinition definition = ClothingCatalogJsonSerializer.DeserializeOptionDefinition(DataJson);
		return new ClothingCatalogOption(
			typeRegistry.Get(Type),
			Code,
			Name,
			new ClothingCatalogCollectionCode(CollectionCode),
			definition,
			IsEnabled);
	}

	internal static ClothingCatalogModel FromDomain(ClothingCatalogOption option)
	{
		ArgumentNullException.ThrowIfNull(option);
		return new ClothingCatalogModel
		{
			Type = option.Type.Value,
			Code = option.Code,
			Name = option.Name,
			CollectionCode = option.CollectionCode.Value,
			DataJson = ClothingCatalogJsonSerializer.SerializeOptionDefinition(option.Definition),
			IsEnabled = option.IsEnabled
		};
	}
}
