namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Connection.Extensions;

/// <summary>
/// Реєструє залежності підключення користувача.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddConnection(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);
		return services.AddScoped<UserConnectionUseCase>();
	}
}
