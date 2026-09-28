using System.Net;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.IpQuery;

/// <summary>
/// Репозиторій даних, отриманих через ipquery.io.
/// </summary>
public interface IIpQueryRepository
{
	/// <summary>
	/// Повертає дані ipquery.io або <see langword="null"/>, якщо відповідь не отримано.
	/// </summary>
	Task<IpQuery?> FindAsync(
		IPAddress ipAddress,
		CancellationToken cancellationToken = default);
}
