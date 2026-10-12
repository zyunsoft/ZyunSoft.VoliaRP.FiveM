using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs;

/// <summary>
/// Код GTA-колекції, з якої взято предмет одягу.
/// </summary>
public readonly record struct ClothingCatalogCollectionCode
{
	/// <summary>
	/// Базова колекція моделей, вбудована в GTA.
	/// </summary>
	public static ClothingCatalogCollectionCode BaseGame { get; } = new(string.Empty);

	/// <summary>
	/// Створює код колекції одягу.
	/// </summary>
	[JsonConstructor]
	public ClothingCatalogCollectionCode(string value)
	{
		if (value is null
			|| (value.Length > 0 && string.IsNullOrWhiteSpace(value))
			|| value.Length > 100)
		{
			throw new ClothingCatalogOptionInvalidException();
		}

		Value = value.Trim();
	}

	/// <summary>
	/// Код GTA-колекції. Порожній рядок означає базову колекцію гри.
	/// </summary>
	public string Value { get; }
}
