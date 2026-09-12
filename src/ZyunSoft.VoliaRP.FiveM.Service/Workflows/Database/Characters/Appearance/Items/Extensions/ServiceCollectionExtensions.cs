using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Apply.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Resolve.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Tattoo.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Database.Characters.Appearance.Items.Extensions;

/// <summary>
/// Реєструє workflow застосування конкретних предметів зовнішності.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddItems(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddApply()
			.AddResolve()
			.AddTattoo();
	}
}
