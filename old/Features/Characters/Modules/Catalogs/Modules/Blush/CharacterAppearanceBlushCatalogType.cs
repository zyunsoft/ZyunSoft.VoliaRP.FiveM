using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data.Options;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Modules.Blush;

/// <summary>Тип каталогу зовнішності: рум’яна.</summary>
public sealed record CharacterAppearanceBlushCatalogType : CharacterAppearanceCatalogType<CharacterAppearanceCatalogStyleOptionDefinition>
{
	private const short CatalogTypeCode = 5;

	private CharacterAppearanceBlushCatalogType()
		: base(CatalogTypeCode)
	{
	}

	/// <summary>Єдиний екземпляр типу каталогу.</summary>
	public static CharacterAppearanceBlushCatalogType Instance { get; } = new();
}
