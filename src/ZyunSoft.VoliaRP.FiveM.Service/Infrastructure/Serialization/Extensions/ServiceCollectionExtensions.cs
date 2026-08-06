using System.Text.Json;
using System.Text.Json.Serialization;

using Microsoft.AspNetCore.Http.Json;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Serialization.Extensions;

/// <summary>
/// Реєструє єдині налаштування JSON для інфраструктури та HTTP API Service.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddSerializationDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		JsonSerializerOptions serializerOptions = new(JsonSerializerDefaults.Web)
		{
			DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull
		};

		_ = services.AddSingleton(serializerOptions);
		_ = services.Configure<JsonOptions>(options => Copy(serializerOptions, options.SerializerOptions));

		return services;
	}

	private static void Copy(JsonSerializerOptions source, JsonSerializerOptions target)
	{
		target.PropertyNamingPolicy = source.PropertyNamingPolicy;
		target.PropertyNameCaseInsensitive = source.PropertyNameCaseInsensitive;
		target.DefaultIgnoreCondition = source.DefaultIgnoreCondition;
	}
}
