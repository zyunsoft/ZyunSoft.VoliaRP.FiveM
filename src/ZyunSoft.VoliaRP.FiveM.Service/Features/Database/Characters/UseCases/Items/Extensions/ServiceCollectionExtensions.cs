using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.Modules.Appearance.Modules.Items.Tattoo.UseCases.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Items.Apply.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Items.Extensions;

/// <summary>
/// Компонує use case-и роботи з конкретними предметами зовнішності.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddItems(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddApply()
			.AddTattoo();
	}
}
