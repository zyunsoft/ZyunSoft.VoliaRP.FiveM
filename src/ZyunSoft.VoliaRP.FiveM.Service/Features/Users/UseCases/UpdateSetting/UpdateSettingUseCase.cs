using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Common.Settings;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.UpdateSetting;

/// <summary>
/// Оновлює один параметр налаштувань облікового запису.
/// </summary>
public sealed class UpdateSettingUseCase(IUserRepository userRepository, TimeProvider timeProvider)
{
	public Task<Dictionary<string, JsonElement>?> ExecuteAsync(
		User user,
		SettingName settingName,
		JsonElement value,
		JsonElement expectedValue = default,
		CancellationToken cancellationToken = default)
	{
		ArgumentNullException.ThrowIfNull(user);
		ArgumentNullException.ThrowIfNull(settingName);
		if (value.ValueKind == JsonValueKind.Undefined)
		{
			throw new ArgumentException("Значення параметра налаштування є обов’язковим.", nameof(value));
		}

		return userRepository.UpdateSettingAsync(
			user.Id,
			settingName,
			value.GetRawText(),
			timeProvider.GetUtcNow(),
			expectedValue.ValueKind == JsonValueKind.Undefined ? null : expectedValue.GetRawText(),
			cancellationToken);
	}
}
