using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Settings;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.UseCases.UpdateSetting;

/// <summary>
/// Оновлює один параметр налаштувань персонажа.
/// </summary>
public sealed class UpdateSettingUseCase(
	ICharacterRepository characterRepository,
	TimeProvider timeProvider)
{
	public Task<Dictionary<string, JsonElement>?> ExecuteAsync(
		Character character,
		SettingName settingName,
		JsonElement value,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(character);
		ArgumentNullException.ThrowIfNull(settingName);
		if (settingName.Value == Character.CreationPositionSettingName)
		{
			throw new ArgumentException("Початкова позиція персонажа є незмінною.", nameof(settingName));
		}
		if (value.ValueKind == JsonValueKind.Undefined)
		{
			throw new ArgumentException("Значення параметра налаштування є обов’язковим.", nameof(value));
		}

		return characterRepository.UpdateSettingAsync(
			character.Id,
			settingName,
			value.GetRawText(),
			timeProvider.GetUtcNow(),
			cancellationToken);
	}
}
