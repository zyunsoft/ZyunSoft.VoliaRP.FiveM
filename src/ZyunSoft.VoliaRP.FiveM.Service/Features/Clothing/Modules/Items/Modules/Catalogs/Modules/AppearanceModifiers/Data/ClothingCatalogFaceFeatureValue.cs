using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Catalogs.Modules.AppearanceModifiers.Data;

/// <summary>
/// Значення риси обличчя, яку змінює предмет одягу.
/// </summary>
public readonly record struct ClothingCatalogFaceFeatureValue
{
	/// <summary>
	/// Створює значення в діапазоні від -1 до 1.
	/// </summary>
	[JsonConstructor]
	public ClothingCatalogFaceFeatureValue(double value)
	{
		if (!double.IsFinite(value) || value is < -1 or > 1)
		{
			throw new ClothingCatalogOptionInvalidException();
		}

		Value = value;
	}

	/// <summary>
	/// Значення риси.
	/// </summary>
	public double Value { get; }
}
