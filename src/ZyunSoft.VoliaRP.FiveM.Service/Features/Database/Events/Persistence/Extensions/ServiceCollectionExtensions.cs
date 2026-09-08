using ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Persistence.Serialization;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Database.Events.Persistence.Extensions;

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

		TimeSpan retention = configuration.GetRequiredTimeSpan(
			EventOptions.RetentionConfigurationKey);
		if (retention <= TimeSpan.Zero)
		{
			throw new InvalidOperationException(
				$"Значення налаштування '{EventOptions.RetentionConfigurationKey}' має бути більшим за нуль.");
		}

		_ = services.AddSingleton<EventSerializer>();
		_ = services.AddOptions<EventOptions>()
			.Configure(options => options.Retention = retention);
		_ = services.AddScoped<IEventRepository, EventPersistence>();

		return services;
	}
}
