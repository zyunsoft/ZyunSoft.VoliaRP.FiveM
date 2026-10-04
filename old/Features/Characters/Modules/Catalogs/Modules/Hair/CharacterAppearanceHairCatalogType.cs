using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Modules.Hair.Data;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Modules.Hair;

/// <summary>Тип каталогу зовнішності: зачіска.</summary>
public sealed record CharacterAppearanceHairCatalogType : CharacterAppearanceCatalogType<CharacterAppearanceCatalogHairOptionDefinition>
{
	private const short CatalogTypeCode = 1;

	private CharacterAppearanceHairCatalogType()
		: base(CatalogTypeCode)
	{
	}

	/// <summary>Єдиний екземпляр типу каталогу.</summary>
	public static CharacterAppearanceHairCatalogType Instance { get; } = new();
}
