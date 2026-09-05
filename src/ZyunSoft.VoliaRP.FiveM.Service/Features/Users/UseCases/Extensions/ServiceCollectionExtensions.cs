namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.UseCases.Extensions;

/// <summary>
/// Реєструє use case-и фічі users.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCasesDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<ResolveUserUseCase>();

		return services;
	}
}
