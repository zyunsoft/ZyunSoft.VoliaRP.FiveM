using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload.Registration.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload.Extensions;

/// <summary>
/// Реєструє залежності модуля даних подій.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPayload(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddRegistration();
	}
}
