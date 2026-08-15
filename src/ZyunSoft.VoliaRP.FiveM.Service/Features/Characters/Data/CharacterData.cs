using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Model;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Name;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

/// <summary>Дані персонажа без локального ідентифікатора агрегата.</summary>
public sealed record CharacterData(
	UserId OwnerId,
	CharacterName Name,
	CharacterStatus Status,
	CharacterModel Model,
	CharacterAppearance Appearance);
