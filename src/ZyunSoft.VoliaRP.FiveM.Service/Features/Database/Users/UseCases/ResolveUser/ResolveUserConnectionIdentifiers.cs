using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.Identifiers.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.UseCases.ResolveUser;

/// <summary>
/// Ідентифікатори, отримані під час конкретного підключення до FiveM.
/// Частина ідентифікаторів може бути тимчасово відсутньою.
/// </summary>
public sealed record ResolveUserConnectionIdentifiers
{
	/// <summary>
	/// Створює набір доступних ідентифікаторів підключення.
	/// </summary>
	public ResolveUserConnectionIdentifiers(string? fivem, string license, string? discord)
	{
		FiveM = UserIdentifierNormalizer.NormalizeOptional(fivem);
		License = UserIdentifierNormalizer.NormalizeRequired(license);
		Discord = UserIdentifierNormalizer.NormalizeOptional(discord);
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
}
