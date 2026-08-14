using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.Eyes;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.Features;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.HeadBlend;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.Skin;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face;

public sealed record CharacterFace(
	CharacterHeadBlend HeadBlend,
	CharacterFaceFeatures Features,
	CharacterEyeColor EyeColor,
	CharacterSkinDetails Skin);
