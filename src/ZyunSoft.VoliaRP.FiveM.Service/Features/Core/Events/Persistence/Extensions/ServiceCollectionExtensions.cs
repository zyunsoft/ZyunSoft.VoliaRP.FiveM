using ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Persistence.Serialization.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Core.Events.Persistence.Extensions;

/// <summary>
/// Реєструє persistence-залежності фічі events.
/// </summary>
internal static class ServiceCollectionExtensions
{
	/// <summary>
	/// Додає persistence-залежності events до контейнера.
	/// </summary>
	internal static IServiceCollection AddPersistence(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddOptions<EventOptions>()
			.Bind(configuration.GetSection(EventOptions.SectionName))
			.Validate(
				options => options.Retention > TimeSpan.Zero,
				$"Значення налаштування '{EventOptions.RetentionConfigurationKey}' має бути більшим за нуль.")
			.ValidateOnStart();

		return services
			.AddSerialization()
			.AddScoped<IEventRepository, EventPersistence>();
	}
}
