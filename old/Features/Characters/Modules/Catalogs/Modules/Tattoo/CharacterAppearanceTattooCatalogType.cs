using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Modules.Tattoo.Data;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Modules.Tattoo;

/// <summary>Тип каталогу зовнішності: татуювання.</summary>
public sealed record CharacterAppearanceTattooCatalogType : CharacterAppearanceCatalogType<CharacterAppearanceCatalogTattooOptionDefinition>
{
	private const short CatalogTypeCode = 7;

	private CharacterAppearanceTattooCatalogType()
		: base(CatalogTypeCode)
	{
	}

	/// <summary>Єдиний екземпляр типу каталогу.</summary>
	public static CharacterAppearanceTattooCatalogType Instance { get; } = new();
}
