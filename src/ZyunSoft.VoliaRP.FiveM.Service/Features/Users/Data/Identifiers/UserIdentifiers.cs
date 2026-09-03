using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.Identifiers;

/// <summary>
/// Набір зовнішніх ідентифікаторів користувача FiveM.
/// </summary>
public sealed record UserIdentifiers
{
	private const int MaxLength = 256;

	/// <summary>
	/// Створює набір ідентифікаторів користувача.
	/// </summary>
	/// <param name="fivem">Ідентифікатор Cfx.re/FiveM.</param>
	/// <param name="license">Ліцензійний ідентифікатор FiveM.</param>
	/// <param name="discord">Ідентифікатор Discord.</param>
	public UserIdentifiers(string fivem, string license, string discord)
	{
		FiveM = Normalize(fivem);
		License = Normalize(license);
		Discord = Normalize(discord);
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

	private static string Normalize(string value)
	{
		if (string.IsNullOrWhiteSpace(value))
		{
			throw new UserIdentifierRequiredException();
		}

		string normalized = value.Trim();
		if (normalized.Length > MaxLength)
		{
			throw new UserIdentifierTooLongException();
		}

		return normalized;
	}
}
