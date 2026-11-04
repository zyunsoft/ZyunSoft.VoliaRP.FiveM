namespace ZyunSoft.VoliaRP.FiveM.Service.Features.DamageHistory.UseCases.Cleanup.Presentation;

/// <summary>
/// Налаштування періодичності очищення подій.
/// </summary>
internal sealed class DamageHistoryCleanupOptions
{
	internal const string SectionName = "Service:DamageHistory";
	internal const string CleanupIntervalConfigurationKey = SectionName + ":CleanupInterval";

	public TimeSpan CleanupInterval { get; set; } = TimeSpan.FromHours(1);
}
