namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.UseCases.Poll.Extensions;

/// <summary>
/// Реєструє сценарій отримання подій.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPoll(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddScoped<EventPollUseCase>();
	}
}
