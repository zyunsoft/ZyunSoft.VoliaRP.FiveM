using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Modules.AppearanceModifiers.Data;

/// <summary>
/// Індекс моделі обличчя для модифікатора предмета одягу.
/// </summary>
public readonly record struct ClothingCatalogHeritage
{
	/// <summary>
	/// Створює індекс із підтримуваного діапазону GTA V.
	/// </summary>
	[JsonConstructor]
	public ClothingCatalogHeritage(short index)
	{
		if (index is < 0 or > 45)
		{
			throw new ClothingCatalogOptionInvalidException();
		}

		Index = index;
	}

	/// <summary>
	/// Індекс моделі обличчя.
	/// </summary>
	public short Index { get; }
}
