using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Data;

/// <summary>
/// Назва комплекту одягу.
/// </summary>
public readonly record struct OutfitName
{
	/// <summary>Назва першого outfit, який створюється разом із персонажем.</summary>
	public static OutfitName Default => new("Основний");

	/// <summary>
	/// Створює назву комплекту одягу.
	/// </summary>
	/// <param name="value">Назва комплекту.</param>
	/// <exception cref="OutfitNameInvalidException">Назва порожня або задовга.</exception>
	public OutfitName(string value)
	{
		if (string.IsNullOrWhiteSpace(value) || value.Trim().Length > 64)
		{
			throw new OutfitNameInvalidException();
		}

		Value = value.Trim();
	}

	/// <summary>
	/// Текст назви.
	/// </summary>
	public string Value { get; }
}
