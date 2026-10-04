namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Connection.Extensions;

/// <summary>
/// Реєструє use case підключення користувача.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddConnection(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<UserConnectionUseCase>();
		return services;
	}
}
