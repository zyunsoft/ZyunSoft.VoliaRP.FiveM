using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data.Options;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Modules.Eyebrow;

/// <summary>Тип каталогу зовнішності: брови.</summary>
public sealed record CharacterAppearanceEyebrowCatalogType : CharacterAppearanceCatalogType<CharacterAppearanceCatalogStyleOptionDefinition>
{
	private const short CatalogTypeCode = 2;

	private CharacterAppearanceEyebrowCatalogType()
		: base(CatalogTypeCode)
	{
	}

	/// <summary>Єдиний екземпляр типу каталогу.</summary>
	public static CharacterAppearanceEyebrowCatalogType Instance { get; } = new();
}
