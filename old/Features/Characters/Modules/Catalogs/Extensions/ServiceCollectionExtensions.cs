using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Persistence.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Modules.Catalogs.Extensions;

/// <summary>
/// Реєструє каталоги параметрів зовнішності персонажів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCatalogs(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddPersistence();
	}
}
