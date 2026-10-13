using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Backpacks.Equip.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Backpacks.InstallExpansion.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Operations.Backpacks.Extensions;

/// <summary>Реєструє операції роботи з рюкзаками персонажів.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddBackpacks(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services
			.AddEquip()
			.AddInstallExpansion();
	}
}
