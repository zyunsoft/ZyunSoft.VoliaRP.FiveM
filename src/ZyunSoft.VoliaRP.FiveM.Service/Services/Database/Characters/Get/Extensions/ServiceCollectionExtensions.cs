using ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get.List.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get.Extensions;

/// <summary>
/// Реєструє сервіси отримання персонажів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddGet(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddScoped<CharacterGetService>()
			.AddList();
	}
}
