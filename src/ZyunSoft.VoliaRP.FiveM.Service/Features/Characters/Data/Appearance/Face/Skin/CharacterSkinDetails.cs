namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.Skin;

/// <summary>Природні особливості шкіри, які є частиною персонажа, а не інвентаря.</summary>
public sealed record CharacterSkinDetails(
	CharacterSkinOverlay Blemishes,
	CharacterSkinOverlay Ageing,
	CharacterSkinOverlay Complexion,
	CharacterSkinOverlay SunDamage,
	CharacterSkinOverlay Moles);
