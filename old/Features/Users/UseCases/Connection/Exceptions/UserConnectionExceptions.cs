using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Connection.Exceptions;

/// <summary>
/// Базовий виняток підключення користувача.
/// </summary>
public abstract class UserConnectionException(
	string code,
	string messageKey,
	string defaultMessage)
	: UserException(code, messageKey, defaultMessage, resourceType: typeof(UserConnectionException));

/// <summary>
/// Виникає, коли під час підключення відсутній ідентифікатор Cfx.re/FiveM.
/// </summary>
public sealed class UserFiveMIdentifierRequiredException()
	: UserConnectionException(
		"user_fivem_identifier_required",
		"UserFiveMIdentifierRequired",
		"Увійдіть у свій обліковий запис Cfx.re і повторіть спробу.");

/// <summary>
/// Виникає, коли під час підключення відсутній ідентифікатор Discord.
/// </summary>
public sealed class UserDiscordIdentifierRequiredException()
	: UserConnectionException(
		"user_discord_identifier_required",
		"UserDiscordIdentifierRequired",
		"Прив’яжіть Discord до свого облікового запису Cfx.re: https://portal.cfx.re/account/linked-accounts та повторіть спробу.");
