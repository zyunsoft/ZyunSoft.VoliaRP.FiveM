using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance;

/// <summary>
/// Збережений інстанс шару з кодом варіанта, кольорами та інтенсивністю.
/// </summary>
public sealed record CharacterAppearanceLayer
{
	/// <summary>
	/// Створює шар зовнішності з усіма обов’язковими параметрами.
	/// </summary>
	public CharacterAppearanceLayer(CatalogCode code, CharacterAppearanceColor primaryColor, double opacity)
		: this(code, primaryColor, primaryColor, opacity)
	{
	}

	/// <summary>
	/// Створює шар зовнішності з основним і додатковим кольорами та інтенсивністю.
	/// </summary>
	public CharacterAppearanceLayer(
		CatalogCode code,
		CharacterAppearanceColor primaryColor,
		CharacterAppearanceColor secondaryColor,
		double opacity)
	{
		if (!double.IsFinite(opacity)
			|| opacity is < 0 or > 1)
		{
			throw new CharacterAppearanceInvalidException();
		}

		ArgumentNullException.ThrowIfNull(code);
		Code = code;
		PrimaryColor = primaryColor;
		SecondaryColor = secondaryColor;
		Opacity = opacity;
	}

	/// <summary>Стабільний код вибраного варіанта.</summary>
	public CatalogCode Code { get; }

	/// <summary>Основний колір шару.</summary>
	public CharacterAppearanceColor PrimaryColor { get; }

	/// <summary>Додатковий колір шару.</summary>
	public CharacterAppearanceColor SecondaryColor { get; }

	/// <summary>Інтенсивність шару від 0 до 1.</summary>
	public double Opacity { get; }
}
