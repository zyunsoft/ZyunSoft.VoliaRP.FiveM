using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.UseCases.ResolveUser;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Users.UseCases.Extensions;

/// <summary>
/// Реєструє use case-и фічі users.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<ResolveUserUseCase>();

		return services;
	}
}
