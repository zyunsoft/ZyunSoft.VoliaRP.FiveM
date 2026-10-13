using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;

/// <summary>Назва комплекту одягу.</summary>
public sealed record ClothingOutfitName
{
	/// <summary>Стандартна назва нового аутфіта.</summary>
	public static ClothingOutfitName Default => new("Основний");

	/// <summary>Створює назву аутфіта.</summary>
	/// <param name="value">Текст назви.</param>
	/// <exception cref="ClothingOutfitNameInvalidException">Назва порожня або задовга.</exception>
	public ClothingOutfitName(string value)
	{
		ArgumentNullException.ThrowIfNull(value);
		if (string.IsNullOrWhiteSpace(value) || value.Trim().Length > 64)
		{
			throw new ClothingOutfitNameInvalidException();
		}

		Value = value.Trim();
	}

	/// <summary>Текст назви.</summary>
	public string Value { get; }
}
