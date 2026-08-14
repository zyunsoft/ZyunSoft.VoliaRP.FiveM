using ZyunSoft.Identity.ApiClient.Contracts.Dtos.Session;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Sessions;

/// <summary>
/// Дані, достатні для перевірки локальної сесії через Identity та відновлення Redis-кешу.
/// </summary>
public sealed record SessionRecovery(
	Session Session,
	SessionCredentialsDto IdentityCredentials);
