using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Data.AppearanceSettings;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items;

using CharacterAggregate = ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Character;

namespace ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get.Presentation;

/// <summary>
/// Модель персонажа для зовнішнього клієнта.
/// </summary>
public sealed record CharacterModel(
	long Id,
	CharacterName Name,
	CharacterGender Gender,
	CharacterStatus Status,
	CharacterAppearanceSettingsModel AppearanceSettings,
	CharacterAppearanceItemsModel AppearanceItems,
	DateTimeOffset CreatedAt,
	DateTimeOffset UpdatedAt)
{
	public static CharacterModel FromDomain(
		CharacterAggregate character,
		CharacterAppearanceItems appearanceItems)
	{
		ArgumentNullException.ThrowIfNull(character);
		ArgumentNullException.ThrowIfNull(appearanceItems);

		CharacterData data = character.Data;
		return new CharacterModel(
			character.ItemInstanceId.Value,
			data.Name,
			data.Gender,
			data.Status,
			CharacterAppearanceSettingsModel.FromDomain(data.AppearanceSettings),
			CharacterAppearanceItemsModel.FromDomain(appearanceItems),
			data.CreatedAt,
			data.UpdatedAt);
	}
}
