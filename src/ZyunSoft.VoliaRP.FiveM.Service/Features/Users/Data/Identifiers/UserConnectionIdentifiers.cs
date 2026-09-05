using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;

/// <summary>
/// Ідентифікатори, отримані під час конкретного підключення до FiveM.
/// Частина ідентифікаторів може бути тимчасово відсутньою.
/// </summary>
public sealed record UserConnectionIdentifiers
{
	private const int MaxLength = 256;

	/// <summary>
	/// Створює набір доступних ідентифікаторів підключення.
	/// </summary>
	public UserConnectionIdentifiers(string? fivem, string license, string? discord)
	{
		FiveM = NormalizeOptional(fivem);
		License = NormalizeRequired(license);
		Discord = NormalizeOptional(discord);
	}

	/// <summary>
	/// Ідентифікатор Cfx.re/FiveM.
	/// </summary>
	public string? FiveM { get; }

	/// <summary>
	/// Ліцензійний ідентифікатор FiveM.
	/// </summary>
	public string License { get; }

	/// <summary>
	/// Ідентифікатор Discord.
	/// </summary>
	public string? Discord { get; }

	/// <summary>
	/// Перетворює набір підключення на повний набір ідентифікаторів користувача.
	/// </summary>
	/// <exception cref="UserIdentifierRequiredException">
	/// Виникає, якщо хоча б один обов’язковий ідентифікатор відсутній.
	/// </exception>
	public UserIdentifiers ToUserIdentifiers()
	{
		if (FiveM is null)
		{
			throw new UserFiveMIdentifierRequiredException();
		}

		if (Discord is null)
		{
			throw new UserDiscordIdentifierRequiredException();
		}

		return new UserIdentifiers(FiveM, License, Discord);
	}

	private static string NormalizeRequired(string value)
	{
		if (string.IsNullOrWhiteSpace(value))
		{
			throw new UserIdentifierRequiredException();
		}

		var normalized = value.Trim();
		if (normalized.Length > MaxLength)
		{
			throw new UserIdentifierTooLongException();
		}

		return normalized;
	}

	private static string? NormalizeOptional(string? value)
	{
		if (string.IsNullOrWhiteSpace(value))
		{
			return null;
		}

		var normalized = value.Trim();
		if (normalized.Length > MaxLength)
		{
			throw new UserIdentifierTooLongException();
		}

		return normalized;
	}
}
