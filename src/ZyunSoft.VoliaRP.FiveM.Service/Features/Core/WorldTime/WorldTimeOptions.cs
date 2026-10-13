namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.WorldTime;

/// <summary>
/// Налаштування часового поясу ігрового світу.
/// </summary>
internal sealed class WorldTimeOptions
{
	internal const string SectionName = "World";

	public string TimeZoneId { get; set; } = "Europe/Kyiv";
}
