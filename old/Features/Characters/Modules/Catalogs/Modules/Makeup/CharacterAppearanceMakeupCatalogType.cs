using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data.Options;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Modules.Makeup;

/// <summary>Тип каталогу зовнішності: макіяж.</summary>
public sealed record CharacterAppearanceMakeupCatalogType : CharacterAppearanceCatalogType<CharacterAppearanceCatalogStyleOptionDefinition>
{
	private const short CatalogTypeCode = 4;

	private CharacterAppearanceMakeupCatalogType()
		: base(CatalogTypeCode)
	{
	}

	/// <summary>Єдиний екземпляр типу каталогу.</summary>
	public static CharacterAppearanceMakeupCatalogType Instance { get; } = new();
}
