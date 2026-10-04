using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data.Options;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Modules.Lipstick;

/// <summary>Тип каталогу зовнішності: помада.</summary>
public sealed record CharacterAppearanceLipstickCatalogType : CharacterAppearanceCatalogType<CharacterAppearanceCatalogStyleOptionDefinition>
{
	private const short CatalogTypeCode = 6;

	private CharacterAppearanceLipstickCatalogType()
		: base(CatalogTypeCode)
	{
	}

	/// <summary>Єдиний екземпляр типу каталогу.</summary>
	public static CharacterAppearanceLipstickCatalogType Instance { get; } = new();
}
