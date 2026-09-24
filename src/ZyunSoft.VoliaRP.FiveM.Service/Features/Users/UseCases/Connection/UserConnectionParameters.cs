using System.Net;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data.ExternalIdentifiers;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Connection;

/// <summary>
/// Параметри підключення користувача до сервера.
/// </summary>
public sealed record UserConnectionParameters(
	IPAddress Ip,
	UserConnectionExternalIdentifiers Identifiers);
