using System.Text.Json;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Settings;

/// <summary>
/// Значення одного параметра налаштувань користувача або персонажа.
/// </summary>
public sealed class SettingValueRequest
{
	public required JsonElement Value { get; init; }

	/// <summary>Попереднє значення для умовного, повторюваного запису.</summary>
	public JsonElement ExpectedValue { get; init; }
}
