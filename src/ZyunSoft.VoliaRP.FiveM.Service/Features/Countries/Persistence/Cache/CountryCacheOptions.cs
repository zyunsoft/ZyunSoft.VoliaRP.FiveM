namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Countries.Persistence.Cache;

/// <summary>
/// Налаштування строку життя кешу довідника країн.
/// </summary>
internal sealed class CountryCacheOptions
{
	internal const string SectionName = "Service:Countries:Cache";

	public TimeSpan TimeToLive { get; set; } = TimeSpan.FromHours(1);
}
