using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.UseCases.Add.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.UseCases.Remove.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.UseCases.Extensions;

/// <summary>
/// Компонує use case-и роботи з татуюваннями.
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
