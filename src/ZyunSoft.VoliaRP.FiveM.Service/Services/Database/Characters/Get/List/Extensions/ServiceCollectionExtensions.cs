namespace ZyunSoft.VoliaRP.FiveM.Service.Services.Database.Characters.Get.List.Extensions;

/// <summary>
/// Реєструє сервіс отримання списку персонажів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddList(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddScoped<CharacterGetListService>();
	}
}
