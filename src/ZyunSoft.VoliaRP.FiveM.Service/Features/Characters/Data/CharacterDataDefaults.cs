using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.Eyes;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.Features;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.HeadBlend;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.Skin;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Hair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Model;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Name;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

/// <summary>Стартові дані редактора нового персонажа.</summary>
public static class CharacterDataDefaults
{
	public static CharacterData Create(UserId ownerId, CharacterModelGender gender)
	{
		return new CharacterData(
			ownerId,
			CharacterName.Create(new CharacterFirstName("Новий"), new CharacterSurname("Персонаж")),
			CharacterStatus.Active,
			CharacterModel.Create(new CharacterModelId(gender == CharacterModelGender.Female ? "mp_f_freemode_01" : "mp_m_freemode_01"), gender),
			new CharacterAppearance(
				new CharacterFace(
					new CharacterHeadBlend(
						new FaceBlendIndex(21), new FaceBlendIndex(0), new FaceBlendIndex(21),
						new FaceBlendIndex(21), new FaceBlendIndex(0), new FaceBlendIndex(21),
						new FaceMix(0.5f), new FaceMix(0.5f), new FaceMix(0f)),
					new CharacterFaceFeatures(
						new FaceMorph(0f), new FaceMorph(0f), new FaceMorph(0f), new FaceMorph(0f),
						new FaceMorph(0f), new FaceMorph(0f), new FaceMorph(0f), new FaceMorph(0f),
						new FaceMorph(0f), new FaceMorph(0f), new FaceMorph(0f), new FaceMorph(0f),
						new FaceMorph(0f), new FaceMorph(0f), new FaceMorph(0f), new FaceMorph(0f),
						new FaceMorph(0f), new FaceMorph(0f), new FaceMorph(0f), new FaceMorph(0f)
						),
					new CharacterEyeColor(0),
					new CharacterSkinDetails(
						CreateOverlay(), CreateOverlay(), CreateOverlay(), CreateOverlay(), CreateOverlay())),
				new CharacterHair()));
	}

	private static CharacterSkinOverlay CreateOverlay()
	{
		return new CharacterSkinOverlay(null, new FaceMix(0f), null, null);
	}
}
