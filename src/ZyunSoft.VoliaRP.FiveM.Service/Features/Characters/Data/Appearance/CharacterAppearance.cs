using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Hair;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance;

/// <summary>Базова зовнішність персонажа. Одяг та інші inventory-елементи тут не зберігаються.</summary>
public sealed record CharacterAppearance(
	CharacterFace Face,
	CharacterHair? Hair = null);
