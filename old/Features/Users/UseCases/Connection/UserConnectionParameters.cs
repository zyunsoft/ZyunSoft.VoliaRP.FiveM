using System.Net;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Connection.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Connection;

/// <summary>
/// Параметри підключення користувача до сервера.
/// </summary>
public sealed record UserConnectionParameters
{
	/// <summary>
	/// Створює параметри підключення користувача.
	/// </summary>
	/// <param name="ip">IP-адреса гравця.</param>
	/// <param name="fivem">Ідентифікатор Cfx.re/FiveM.</param>
	/// <param name="license">Ліцензійний ідентифікатор FiveM.</param>
	/// <param name="discord">Ідентифікатор Discord.</param>
	public UserConnectionParameters(IPAddress ip, string? fivem, string license, string? discord)
	{
		ArgumentNullException.ThrowIfNull(ip);

		Ip = ip;
		FiveM = UserData.NormalizeOptionalIdentifier(fivem)
			?? throw new UserFiveMIdentifierRequiredException();
		License = UserData.NormalizeRequiredIdentifier(license);
		Discord = UserData.NormalizeOptionalIdentifier(discord)
			?? throw new UserDiscordIdentifierRequiredException();
	}

	/// <summary>
	/// IP-адреса гравця.
	/// </summary>
	public IPAddress Ip { get; }

	/// <summary>
	/// Ідентифікатор Cfx.re/FiveM, якщо він наданий.
	/// </summary>
	public string FiveM { get; }

	/// <summary>
	/// Ліцензійний ідентифікатор FiveM.
	/// </summary>
	public string License { get; }

	/// <summary>
	/// Ідентифікатор Discord, якщо він наданий.
	/// </summary>
	public string Discord { get; }
}
