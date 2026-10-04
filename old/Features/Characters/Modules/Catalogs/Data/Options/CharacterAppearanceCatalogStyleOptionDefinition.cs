using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data.Options;

/// <summary>
/// Індекс стилю в каталозі зовнішності.
/// </summary>
public sealed record CharacterAppearanceCatalogStyleOptionDefinition(CharacterAppearanceIndex Style)
	: CharacterAppearanceCatalogOptionDefinition;
