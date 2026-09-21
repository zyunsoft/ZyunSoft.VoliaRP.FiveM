namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Characters.UseCases.GetList.Extensions;

/// <summary>
/// Реєструє сервіс отримання списку персонажів.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddGetList(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddScoped<CharacterGetListUseCase>();
	}
}
