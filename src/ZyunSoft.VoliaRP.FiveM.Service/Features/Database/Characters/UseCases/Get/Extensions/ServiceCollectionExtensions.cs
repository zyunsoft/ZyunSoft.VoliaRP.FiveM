namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.Get.Extensions;

/// <summary>
/// Реєструє сервіси отримання персонажів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddGet(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddScoped<CharacterGetUseCase>();
	}
}
