namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.UseCases.Resolve.Extensions;

/// <summary>
/// Реєструє use case визначення користувача.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddResolve(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services
			.AddScoped<UserResolveUseCase>();
	}
}
