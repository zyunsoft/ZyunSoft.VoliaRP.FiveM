using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;

/// <summary>
/// Змінні дані користувача.
/// </summary>
public sealed class UserData
{
	private const int IdentifierMaxLength = 256;

	internal static UserData Create(string fivem, string license, string discord)
	{
		DateTimeOffset now = DateTimeOffset.UtcNow;
		return new UserData(fivem, license, discord, now, now);
	}

	internal static string NormalizeRequiredIdentifier(string value)
	{
		return NormalizeOptionalIdentifier(value)
			?? throw new UserIdentifierRequiredException();
	}

	internal static string? NormalizeOptionalIdentifier(string? value)
	{
		if (string.IsNullOrWhiteSpace(value))
		{
			return null;
		}

		var normalized = value.Trim();
		if (normalized.Length > IdentifierMaxLength)
		{
			throw new UserIdentifierTooLongException();
		}

		return normalized;
	}

	/// <summary>
	/// Ідентифікатор Cfx.re/FiveM.
	/// </summary>
	public string FiveM { get; }

	/// <summary>
	/// Ліцензійний ідентифікатор FiveM.
	/// </summary>
	public string License { get; }

	/// <summary>
	/// Ідентифікатор Discord.
	/// </summary>
	public string Discord { get; }

	/// <summary>
	/// Налаштування облікового запису.
	/// </summary>
	public Dictionary<string, JsonElement> Settings { get; }

	/// <summary>
	/// Час створення користувача.
	/// </summary>
	public DateTimeOffset CreatedAt { get; }

	/// <summary>
	/// Час останньої зміни користувача.
	/// </summary>
	public DateTimeOffset UpdatedAt { get; internal set; }

	internal UserData(
		string fivem,
		string license,
		string discord,
		DateTimeOffset createdAt,
		DateTimeOffset updatedAt,
		Dictionary<string, JsonElement>? settings = null)
	{
		FiveM = NormalizeRequiredIdentifier(fivem);
		License = NormalizeRequiredIdentifier(license);
		Discord = NormalizeRequiredIdentifier(discord);
		CreatedAt = createdAt;
		UpdatedAt = updatedAt < createdAt ? createdAt : updatedAt;
		Settings = settings ?? new Dictionary<string, JsonElement>(StringComparer.Ordinal);
	}
}
