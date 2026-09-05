using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.PlayerConnection.Exceptions;

/// <summary>
/// Базовий виняток workflow підключення гравця.
/// </summary>
public abstract class PlayerConnectionException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400)
	: DomainException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		typeof(PlayerConnectionException));

/// <summary>
/// Виникає, коли під час підключення не передано IP-адресу гравця.
/// </summary>
public sealed class PlayerConnectionIpRequiredException : PlayerConnectionException
{
	public PlayerConnectionIpRequiredException()
		: base(
			"connection_ip_required",
			"PlayerConnectionIpRequired",
			"Не вдалося отримати IP-адресу гравця.")
	{
	}
}
