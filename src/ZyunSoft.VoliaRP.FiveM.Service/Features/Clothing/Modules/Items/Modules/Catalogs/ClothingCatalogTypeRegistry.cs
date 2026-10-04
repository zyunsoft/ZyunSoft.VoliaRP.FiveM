using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Exceptions;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs;

/// <summary>
/// Перетворює збережені коди категорій одягу на типи, зареєстровані їхніми модулями.
/// </summary>
internal sealed class ClothingCatalogTypeRegistry
{
	private readonly Dictionary<short, ClothingCatalogType> typesByValue;

	/// <summary>
	/// Створює реєстр зареєстрованих типів одягу.
	/// </summary>
	public ClothingCatalogTypeRegistry(IEnumerable<ClothingCatalogType> types)
	{
		ArgumentNullException.ThrowIfNull(types);
		ClothingCatalogType[] registeredTypes = [.. types];
		if (registeredTypes.Any(static type => type is null)
			|| registeredTypes.Select(static type => type.Value).Distinct().Count() != registeredTypes.Length)
		{
			throw new ClothingCatalogOptionInvalidException();
		}

		typesByValue = registeredTypes.ToDictionary(static type => type.Value);
	}

	/// <summary>
	/// Повертає тип одягу за його збереженим кодом.
	/// </summary>
	public ClothingCatalogType Get(short value)
	{
		return typesByValue.TryGetValue(value, out ClothingCatalogType? type)
			? type
			: throw new ClothingCatalogOptionInvalidException();
	}
}
