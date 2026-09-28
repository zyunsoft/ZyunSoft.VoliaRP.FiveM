using System.Reflection;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Payload.Registration.Extensions;

/// <summary>
/// Реєструє залежності payload для подій.
/// </summary>
internal static class ServiceCollectionExtensions
{
	internal static IServiceCollection AddRegistration(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		_ = services.AddOptions<EventPayloadTypeRegistryOptions>()
			.Validate(
				options => options.PayloadTypes.All(static registration =>
					!string.IsNullOrWhiteSpace(registration.Key)
					&& registration.Key.Length <= Event.MaxTypeLength
					&& typeof(IEventPayload).IsAssignableFrom(registration.Value)
					&& !registration.Value.IsAbstract
					&& !registration.Value.ContainsGenericParameters),
				$"Реєстрації типів подій мають містити коректний код і конкретний тип, що реалізує {nameof(IEventPayload)}.")
			.ValidateOnStart();
		_ = services.AddSingleton<EventPayloadTypeRegistry>();

		return services;
	}

	internal static IServiceCollection AddEventPayload<TPayload>(
		this IServiceCollection services,
		string eventType)
		where TPayload : IEventPayload
	{
		ArgumentNullException.ThrowIfNull(services);

		ArgumentException.ThrowIfNullOrWhiteSpace(eventType);

		if (eventType.Length > Event.MaxTypeLength)
		{
			throw new ArgumentOutOfRangeException(
				nameof(eventType),
				eventType,
				$"Тип події не може перевищувати {Event.MaxTypeLength} символів.");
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
			? throw new InvalidOperationException(
				$"Тип payload '{typeof(TPayload)}' має бути позначений атрибутом {nameof(EventPayloadTypeAttribute)}.")
			: services.AddEventPayload<TPayload>(attribute.Type);
	}
}
