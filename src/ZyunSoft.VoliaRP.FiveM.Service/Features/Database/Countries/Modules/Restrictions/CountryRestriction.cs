using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Countries.Modules.Restrictions;

/// <summary>
/// Центральна сутність обмеження країни.
/// </summary>
public sealed record CountryRestriction(
	CountryId CountryId,
	string Reason);
