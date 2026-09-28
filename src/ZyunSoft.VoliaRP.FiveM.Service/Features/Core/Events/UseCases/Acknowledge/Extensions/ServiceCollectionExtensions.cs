namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.UseCases.Acknowledge.Extensions;

/// <summary>
/// Реєструє сценарій підтвердження обробки подій.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddAcknowledge(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddScoped<EventAcknowledgeUseCase>();
	}
}
