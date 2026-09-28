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
	internal static IServiceCollection AddSerialization(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddSingleton<JsonConverter>(new IpAddressJsonConverter());
		_ = services.AddSingleton(serviceProvider =>
		{
			JsonSerializerOptions options = new(JsonSerializerDefaults.Web)
			{
				DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull
			};
			foreach (JsonConverter converter in serviceProvider.GetServices<JsonConverter>())
			{
				options.Converters.Add(converter);
			}

			return options;
		});
		_ = services.AddOptions<HttpJsonOptions>()
			.Configure<JsonSerializerOptions>((options, serializerOptions) =>
				Copy(serializerOptions, options.SerializerOptions));
		_ = services.AddOptions<MvcJsonOptions>()
			.Configure<JsonSerializerOptions>((options, serializerOptions) =>
				Copy(serializerOptions, options.JsonSerializerOptions));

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
