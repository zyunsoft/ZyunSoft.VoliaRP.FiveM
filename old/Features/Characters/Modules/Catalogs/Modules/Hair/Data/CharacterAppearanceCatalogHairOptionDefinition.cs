using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data.Options;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Modules.Hair.Data;

/// <summary>Індекси моделі та текстури зачіски у GTA.</summary>
public sealed record CharacterAppearanceCatalogHairOptionDefinition(
	CharacterAppearanceIndex Drawable,
	CharacterAppearanceIndex Texture) : CharacterAppearanceCatalogOptionDefinition;
