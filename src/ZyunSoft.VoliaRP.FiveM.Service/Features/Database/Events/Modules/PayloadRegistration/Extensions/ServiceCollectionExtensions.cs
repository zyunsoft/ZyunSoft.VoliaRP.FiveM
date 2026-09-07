using System.Reflection;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Modules.PayloadRegistration.Extensions;

/// <summary>
/// Реєструє залежності payload registration для events.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddPayloadRegistration(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddOptions<EventPayloadTypeRegistryOptions>();
		_ = services.AddSingleton<EventPayloadTypeRegistry>();

		return services;
	}

	internal static IServiceCollection AddEventPayload<TPayload>(
		this IServiceCollection services,
		string eventType)
		where TPayload : IEventPayload
	{
		ArgumentNullException.ThrowIfNull(services);

		if (string.IsNullOrWhiteSpace(eventType))
		{
			throw new EventTypeRequiredException();
		}

		if (eventType.Length > Event.MaxTypeLength)
		{
			throw new EventTypeTooLongException();
		}

		_ = services.Configure<EventPayloadTypeRegistryOptions>(options => options.PayloadTypes[eventType] = typeof(TPayload));

		return services;
	}

	internal static IServiceCollection AddEventPayload<TPayload>(
		this IServiceCollection services)
		where TPayload : IEventPayload
	{
		ArgumentNullException.ThrowIfNull(services);

		EventPayloadTypeAttribute? attribute = typeof(TPayload)
			.GetCustomAttribute<EventPayloadTypeAttribute>();

		return attribute is null
			? throw new EventTypeRequiredException()
			: services.AddEventPayload<TPayload>(attribute.Type);
	}
}
