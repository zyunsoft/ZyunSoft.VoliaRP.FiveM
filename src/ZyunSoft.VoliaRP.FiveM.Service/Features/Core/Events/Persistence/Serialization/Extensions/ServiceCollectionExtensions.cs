namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Persistence.Serialization.Extensions;

/// <summary>
/// Реєструє залежності серіалізації подій.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSerialization(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddSingleton<EventSerializer>();
	}
}
