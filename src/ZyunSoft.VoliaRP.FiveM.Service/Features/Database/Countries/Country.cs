using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries;

/// <summary>
/// Центральна сутність країни з довідника.
/// </summary>
public sealed record Country(
	CountryId Id,
	CountryCode Code);
