using System.Text.Json;
using System.Text.Json.Serialization;
using System.Text.Json.Serialization.Metadata;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Inventories.Models;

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
				DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull,
				TypeInfoResolver = CreateTypeInfoResolver(serviceProvider.GetServices<IInventoryItemModelMapper>())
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
		target.TypeInfoResolver = source.TypeInfoResolver;
		foreach (JsonConverter converter in source.Converters)
		{
			target.Converters.Add(converter);
		}
	}

	private static DefaultJsonTypeInfoResolver CreateTypeInfoResolver(
		IEnumerable<IInventoryItemModelMapper> inventoryItemModelMappers)
	{
		DefaultJsonTypeInfoResolver resolver = new();
		JsonDerivedType[] inventoryItemModels = [..
			inventoryItemModelMappers.Select(static mapper =>
				new JsonDerivedType(mapper.ModelType, mapper.Discriminator))];

		resolver.Modifiers.Add(typeInfo =>
		{
			if (typeInfo.Type != typeof(InventoryItemModel))
			{
				return;
			}

			JsonPolymorphismOptions polymorphism = new()
			{
				TypeDiscriminatorPropertyName = InventoryItemModel.TypeDiscriminatorPropertyName
			};
			foreach (JsonDerivedType derivedType in inventoryItemModels)
			{
				polymorphism.DerivedTypes.Add(derivedType);
			}

			typeInfo.PolymorphismOptions = polymorphism;
		});

		return resolver;
	}
}
