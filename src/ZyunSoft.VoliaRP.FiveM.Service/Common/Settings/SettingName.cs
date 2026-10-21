using System.Diagnostics.CodeAnalysis;

namespace ZyunSoft.VoliaRP.FiveM.Service.Common.Settings;

/// <summary>
/// Валідна назва параметра налаштування користувача або персонажа.
/// </summary>
public sealed record SettingName : IParsable<SettingName>
{
	public const int MaximumLength = 64;

	private SettingName(string value)
	{
		Value = value;
	}

	public string Value { get; }

	public static SettingName Parse(string s, IFormatProvider? provider)
	{
		if (TryParse(s, provider, out SettingName? settingName))
		{
			return settingName;
		}

		throw new FormatException("Некоректна назва параметра налаштування.");
	}

	public static bool TryParse(
		string? s,
		IFormatProvider? provider,
		[MaybeNullWhen(false)] out SettingName result)
	{
		_ = provider;
		result = null;
		if (string.IsNullOrEmpty(s)
			|| s.Length > MaximumLength
			|| s[0] is < 'a' or > 'z')
		{
			return false;
		}

		foreach (var character in s)
		{
			if (character is not ((>= 'a' and <= 'z')
				or (>= 'A' and <= 'Z')
				or (>= '0' and <= '9')))
			{
				return false;
			}
		}

		result = new SettingName(s);
		return true;
	}

	public override string ToString()
	{
		return Value;
	}
}
