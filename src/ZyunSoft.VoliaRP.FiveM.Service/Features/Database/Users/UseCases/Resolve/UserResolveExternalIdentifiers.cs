using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.ExternalIdentifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.Data.ExternalIdentifiers.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.UseCases.Resolve;

/// <summary>
/// Ідентифікатори, отримані під час конкретного підключення до FiveM.
/// Частина ідентифікаторів може бути тимчасово відсутньою.
/// </summary>
public sealed record UserResolveExternalIdentifiers
{
	/// <summary>
	/// Створює набір доступних ідентифікаторів підключення.
	/// </summary>
	public UserResolveExternalIdentifiers(string? fivem, string license, string? discord)
	{
		FiveM = UserExternalIdentifierNormalizer.NormalizeOptional(fivem);
		License = UserExternalIdentifierNormalizer.NormalizeRequired(license);
		Discord = UserExternalIdentifierNormalizer.NormalizeOptional(discord);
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
	public UserExternalIdentifiers ToUserExternalIdentifiers()
	{
		if (FiveM is null)
		{
			throw new UserFiveMIdentifierRequiredException();
		}

		if (Discord is null)
		{
			throw new UserDiscordIdentifierRequiredException();
		}

		return new UserExternalIdentifiers(FiveM, License, Discord);
	}
}
