using System.Net;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery;

/// <summary>
/// Репозиторій даних, отриманих через ipquery.io.
/// </summary>
public abstract class IpQueryRepository
{
	/// <summary>
	/// Повертає дані ipquery.io або <see langword="null"/>, якщо відповідь не отримано.
	/// </summary>
	public abstract Task<IpQuery?> FindAsync(
		IPAddress ipAddress,
		CancellationToken cancellationToken = default);
}
