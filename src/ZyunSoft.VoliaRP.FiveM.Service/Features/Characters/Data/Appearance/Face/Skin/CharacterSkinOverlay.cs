using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Assets;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Colors;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.HeadBlend;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.Skin;

public sealed record CharacterSkinOverlay(
	CharacterAppearanceAssetId? Style,
	FaceMix Opacity,
	CharacterColorId? PrimaryColor,
	CharacterColorId? SecondaryColor);
