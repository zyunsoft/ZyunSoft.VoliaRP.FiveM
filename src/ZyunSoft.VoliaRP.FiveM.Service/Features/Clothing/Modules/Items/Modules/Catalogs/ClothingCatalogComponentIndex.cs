using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs;

/// <summary>
/// Невід’ємний індекс компонента одягу або його варіанта в GTA.
/// </summary>
public readonly record struct ClothingCatalogComponentIndex
{
	/// <summary>
	/// Створює індекс компонента одягу.
	/// </summary>
	[JsonConstructor]
	public ClothingCatalogComponentIndex(int value)
	{
		if (value < 0)
		{
			throw new ClothingCatalogOptionInvalidException();
		}

		Value = value;
	}

	/// <summary>
	/// Значення індексу.
	/// </summary>
	public int Value { get; }
}
