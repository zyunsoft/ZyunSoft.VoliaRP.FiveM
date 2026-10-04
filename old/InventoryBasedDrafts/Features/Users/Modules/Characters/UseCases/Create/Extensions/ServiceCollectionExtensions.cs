namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Modules.Characters.UseCases.Create.Extensions;

/// <summary>
/// Реєструє створення персонажів в інвентарі користувача.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddCreate(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<UserCharacterCreateUseCase>();
	}
}
