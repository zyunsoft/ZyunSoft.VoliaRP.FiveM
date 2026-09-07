namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.UseCases.Extensions;

/// <summary>
/// Реєструє use case-и фічі events.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddUseCases(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddScoped<PublishEventUseCase>();

		return services;
	}
}
