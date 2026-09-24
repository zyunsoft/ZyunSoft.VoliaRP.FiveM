using ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Restrictions;

/// <summary>
/// Центральна сутність обмеження країни.
/// </summary>
public sealed record CountryRestriction(
	CountryId CountryId,
	string Reason);
