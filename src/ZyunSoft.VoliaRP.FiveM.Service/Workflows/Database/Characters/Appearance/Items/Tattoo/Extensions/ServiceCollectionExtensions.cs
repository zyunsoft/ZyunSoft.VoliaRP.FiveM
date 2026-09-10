using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Tattoo.Add.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Tattoo.Remove.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Tattoo.Extensions;

/// <summary>
/// Реєструє workflow роботи з татуюваннями.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddTattoo(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddAdd()
			.AddRemove();
	}
}
