using System.Reflection;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.ServiceEvents.PayloadRegistration.Extensions;

/// <summary>
/// Реєструє залежності payload registration для service events.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPayloadRegistrationDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddOptions<ServiceEventPayloadTypeRegistryOptions>();
		_ = services.AddSingleton<ServiceEventPayloadTypeRegistry>();

		return services;
	}

	internal static IServiceCollection AddServiceEventPayload<TPayload>(
		this IServiceCollection services,
		string eventType)
		where TPayload : IServiceEventPayload
	{
		ArgumentNullException.ThrowIfNull(services);

		if (string.IsNullOrWhiteSpace(eventType))
		{
			throw new ServiceEventTypeRequiredException();
		}

		if (eventType.Length > ServiceEvent.MaxTypeLength)
		{
			throw new ServiceEventTypeTooLongException();
		}

		_ = services.Configure<ServiceEventPayloadTypeRegistryOptions>(options => options.PayloadTypes[eventType] = typeof(TPayload));

		return services;
	}

	internal static IServiceCollection AddServiceEventPayload<TPayload>(
		this IServiceCollection services)
		where TPayload : IServiceEventPayload
	{
		ArgumentNullException.ThrowIfNull(services);

		ServiceEventTypeAttribute? attribute = typeof(TPayload)
			.GetCustomAttribute<ServiceEventTypeAttribute>();

		return attribute is null
			? throw new ServiceEventTypeRequiredException()
			: services.AddServiceEventPayload<TPayload>(attribute.Type);
	}
}
