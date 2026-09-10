using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Extensions;

/// <summary>
/// Реєструє workflow застосування предметів зовнішності.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddAppearance(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddItems();
	}
}
