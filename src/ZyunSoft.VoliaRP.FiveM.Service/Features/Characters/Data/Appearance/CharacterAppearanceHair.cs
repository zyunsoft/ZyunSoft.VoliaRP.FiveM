using ZyunSoft.VoliaRP.FiveM.Service.Common.Catalogs;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance;

/// <summary>
/// Збережений інстанс зачіски та її кольорів.
/// </summary>
public sealed record CharacterAppearanceHair
{
	/// <summary>
	/// Створює інстанс зачіски з обов’язковим кодом каталогу.
	/// </summary>
	public CharacterAppearanceHair(
		CatalogCode code,
		CharacterAppearanceColor primaryColor,
		CharacterAppearanceColor highlightColor)
	{
		ArgumentNullException.ThrowIfNull(code);
		Code = code;
		PrimaryColor = primaryColor;
		HighlightColor = highlightColor;
	}

	/// <summary>Стабільний код конкретної зачіски в каталозі.</summary>
	public CatalogCode Code { get; }

	/// <summary>Основний колір волосся.</summary>
	public CharacterAppearanceColor PrimaryColor { get; }

	/// <summary>Колір відблисків волосся.</summary>
	public CharacterAppearanceColor HighlightColor { get; }

	/// <summary>Початкова зачіска з базового каталогу.</summary>
	public static CharacterAppearanceHair Default { get; } = new(
		new CatalogCode("base"),
		new CharacterAppearanceColor(0),
		new CharacterAppearanceColor(0));
}
