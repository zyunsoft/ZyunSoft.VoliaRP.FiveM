namespace ZyunSoft.VoliaRP.FiveM.Service.Features.CountryAccess;

/// <summary>
/// Результат перевірки доступу за країною IP-адреси.
/// </summary>
public sealed record CountryAccessResult(
	string? CountryCode,
	bool IsBlocked)
{
	/// <summary>
	/// Визначає, чи дозволений доступ.
	/// </summary>
	public bool IsAllowed => !IsBlocked;
}
