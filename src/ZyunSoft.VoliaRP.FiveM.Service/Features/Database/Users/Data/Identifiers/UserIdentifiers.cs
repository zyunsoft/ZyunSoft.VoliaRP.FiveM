namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identifiers;

/// <summary>
/// Набір зовнішніх ідентифікаторів користувача FiveM.
/// </summary>
public sealed record UserIdentifiers
{
	/// <summary>
	/// Створює набір ідентифікаторів користувача.
	/// </summary>
	/// <param name="fivem">Ідентифікатор Cfx.re/FiveM.</param>
	/// <param name="license">Ліцензійний ідентифікатор FiveM.</param>
	/// <param name="discord">Ідентифікатор Discord.</param>
	public UserIdentifiers(string fivem, string license, string discord)
	{
		FiveM = UserIdentifierNormalizer.NormalizeRequired(fivem);
		License = UserIdentifierNormalizer.NormalizeRequired(license);
		Discord = UserIdentifierNormalizer.NormalizeRequired(discord);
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
}
