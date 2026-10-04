using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data.Options;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Modules.Beard;

/// <summary>Тип каталогу зовнішності: борода.</summary>
public sealed record CharacterAppearanceBeardCatalogType : CharacterAppearanceCatalogType<CharacterAppearanceCatalogStyleOptionDefinition>
{
	private const short CatalogTypeCode = 3;

	private CharacterAppearanceBeardCatalogType()
		: base(CatalogTypeCode)
	{
	}

	/// <summary>Єдиний екземпляр типу каталогу.</summary>
	public static CharacterAppearanceBeardCatalogType Instance { get; } = new();
}
