using System.Text.Json;
using System.Text.Json.Serialization;

using HttpJsonOptions = Microsoft.AspNetCore.Http.Json.JsonOptions;
using MvcJsonOptions = Microsoft.AspNetCore.Mvc.JsonOptions;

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
		serializerOptions.Converters.Add(new StrongIdentifierJsonConverterFactory());

		_ = services.AddSingleton(serializerOptions);
		_ = services.Configure<HttpJsonOptions>(options => Copy(serializerOptions, options.SerializerOptions));
		_ = services.Configure<MvcJsonOptions>(options => Copy(serializerOptions, options.JsonSerializerOptions));

		return services;
	}

	private static void Copy(JsonSerializerOptions source, JsonSerializerOptions target)
	{
		target.PropertyNamingPolicy = source.PropertyNamingPolicy;
		target.PropertyNameCaseInsensitive = source.PropertyNameCaseInsensitive;
		target.DefaultIgnoreCondition = source.DefaultIgnoreCondition;
		foreach (JsonConverter converter in source.Converters)
		{
			target.Converters.Add(converter);
		}
	}
}
