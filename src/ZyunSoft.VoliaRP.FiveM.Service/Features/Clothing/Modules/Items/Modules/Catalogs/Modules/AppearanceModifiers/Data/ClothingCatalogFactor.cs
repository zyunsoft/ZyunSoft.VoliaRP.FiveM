using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Modules.AppearanceModifiers.Data;

/// <summary>
/// Коефіцієнт змішування параметрів зовнішності в діапазоні від 0 до 1.
/// </summary>
public readonly record struct ClothingCatalogFactor
{
	/// <summary>
	/// Створює коефіцієнт змішування.
	/// </summary>
	[JsonConstructor]
	public ClothingCatalogFactor(double value)
	{
		if (!double.IsFinite(value) || value is < 0 or > 1)
		{
			throw new ClothingCatalogOptionInvalidException();
		}

		Value = value;
	}

	/// <summary>
	/// Значення коефіцієнта.
	/// </summary>
	public double Value { get; }
}
