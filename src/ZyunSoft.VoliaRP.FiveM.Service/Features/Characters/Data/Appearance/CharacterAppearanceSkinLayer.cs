using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance;

/// <summary>
/// Збережений інстанс шару шкіри з кодом варіанта та інтенсивністю.
/// </summary>
public sealed record CharacterAppearanceSkinLayer
{
	/// <summary>
	/// Створює шар шкіри з усіма обов’язковими параметрами.
	/// </summary>
	public CharacterAppearanceSkinLayer(CatalogCode code, double opacity)
	{
		if (!double.IsFinite(opacity) || opacity is < 0 or > 1)
		{
			throw new CharacterAppearanceInvalidException();
		}

		ArgumentNullException.ThrowIfNull(code);
		Code = code;
		Opacity = opacity;
	}

	/// <summary>Стабільний код вибраного варіанта.</summary>
	public CatalogCode Code { get; }

	/// <summary>Інтенсивність шару від 0 до 1.</summary>
	public double Opacity { get; }
}
