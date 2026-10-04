using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Common;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Tattoo;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Data.Options;
namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Modules.Tattoo.Data;

/// <summary>Зона та індекс татуювання у GTA.</summary>
public sealed record CharacterAppearanceCatalogTattooOptionDefinition(
	CharacterAppearanceTattooZone Zone,
	CharacterAppearanceIndex Overlay) : CharacterAppearanceCatalogOptionDefinition;
