using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries;

/// <summary>
/// Центральна сутність країни з довідника.
/// </summary>
public sealed record Country(
	CountryId Id,
	CountryCode Code);
