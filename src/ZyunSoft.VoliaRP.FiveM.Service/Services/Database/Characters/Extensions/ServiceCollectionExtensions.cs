using ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Extensions;

/// <summary>
/// Реєструє сервіси фічі персонажів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCharacters(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddGet();
	}
}
