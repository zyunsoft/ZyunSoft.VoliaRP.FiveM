namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Modules.Restrictions.Persistence.Cache;

/// <summary>
/// Налаштування строку життя кешу обмежень країн.
/// </summary>
internal sealed class CountryRestrictionCacheOptions
{
	internal const string SectionName = "Service:Countries:Restrictions:Cache";

	public TimeSpan TimeToLive { get; set; } = TimeSpan.FromMinutes(5);
}
