using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Modules.Items.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Appearance.Modules.Customization.Persistence;

/// <summary>
/// Рядок таблиці налаштувань зовнішності персонажа.
/// </summary>
internal sealed class CharacterAppearanceCustomizationModel
{
	public long CharacterItemId { get; init; }
	public string SettingsJson { get; init; } = string.Empty;
	public DateTimeOffset CreatedAt { get; init; }
	public DateTimeOffset UpdatedAt { get; init; }

	internal CharacterAppearanceCustomization ToDomain()
	{
		CharacterAppearanceSettings settings = JsonSerializer.Deserialize<CharacterAppearanceSettings>(SettingsJson)
			?? throw new JsonException("Не вдалося прочитати налаштування зовнішності персонажа.");

		return new CharacterAppearanceCustomization(
			new InventoryItemId(CharacterItemId),
			settings,
			CreatedAt,
			UpdatedAt);
	}

	internal static CharacterAppearanceCustomizationModel FromDomain(
		CharacterAppearanceCustomization customization)
	{
		ArgumentNullException.ThrowIfNull(customization);
		return new CharacterAppearanceCustomizationModel
		{
			CharacterItemId = customization.CharacterId.Value,
			SettingsJson = JsonSerializer.Serialize(customization.Settings),
			CreatedAt = customization.CreatedAt,
			UpdatedAt = customization.UpdatedAt
		};
	}
}
