using System.Text.Json.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence.Serialization.Extensions;

/// <summary>
/// Реєструє JSON-серіалізацію даних користувача.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSerialization(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddSingleton<JsonConverter>(new UserIdJsonConverter());
		return services;
	}
}
