using Microsoft.Extensions.DependencyInjection;

using ZyunSoft.Identity.ApiClient.Configuration;
using ZyunSoft.Identity.ApiClient.Extensions;

using ZyunSoft.VoliaRP.FiveM.SharedKernel.Configuration;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Identity.Extensions;

internal static class ServiceCollectionExtensions
{
	private const string BaseAddressVariableName = "Identity__BaseAddress";
	private const string ProjectExternalIdVariableName = "ServiceIdentity__ProjectExternalId";
	private const string ProjectSecretVariableName = "ServiceIdentity__ProjectSecret";

	internal static IServiceCollection AddIdentityClientDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddZyunSoftIdentityClient(ConfigureIdentityClient);
	}

	private static void ConfigureIdentityClient(IdentityClientOptions options)
	{
		options.BaseAddress = new Uri(EnvironmentVariables.GetRequiredString(BaseAddressVariableName), UriKind.Absolute);
		options.ProjectExternalId = EnvironmentVariables.GetRequiredGuid(ProjectExternalIdVariableName);
		options.ProjectSecret = EnvironmentVariables.GetRequiredString(ProjectSecretVariableName);
	}
}
