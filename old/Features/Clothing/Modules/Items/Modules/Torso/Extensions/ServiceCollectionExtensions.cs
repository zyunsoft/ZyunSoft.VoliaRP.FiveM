using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Torso.Modules.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Items.Modules.Torso.Extensions;

/// <summary>Реєструє модуль категорії торс і руки.</summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddTorso(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddModules();
	}
}
