using ZyunSoft.Identity.ApiClient.Extensions;

using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Extensions;
using ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Identity.Extensions;

/// <summary>
/// Реєструє клієнт ZyunSoft Identity API.
/// </summary>
internal static class ServiceCollectionExtensions
{
	private const string BaseAddressKey = "Identity:BaseAddress";
	private const string ProjectExternalIdKey = "Identity:ProjectExternalId";
	private const string ProjectSecretKey = "Identity:ProjectSecret";

	/// <summary>
	/// Додає типізований клієнт ZyunSoft Identity API.
	/// </summary>
	internal static IServiceCollection AddIdentityDependencies(this IServiceCollection services, IConfiguration configuration)
	{
		ArgumentNullException.ThrowIfNull(services);
		ArgumentNullException.ThrowIfNull(configuration);

		_ = services.AddSingleton<JsonPayloadDeserializer>();

		return services.AddZyunSoftIdentityClient(options =>
		{
			options.BaseAddress = configuration.GetRequiredUri(BaseAddressKey);
			options.ProjectExternalId = configuration.GetRequiredGuid(ProjectExternalIdKey);
			options.ProjectSecret = configuration.GetRequiredString(ProjectSecretKey);
		});
	}
}
