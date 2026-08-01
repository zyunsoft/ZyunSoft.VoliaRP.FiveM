using Microsoft.Extensions.DependencyInjection;

using ZyunSoft.Identity.ApiClient.Configuration;
using ZyunSoft.Identity.ApiClient.Extensions;

namespace ZyunSoft.VoliaRP.FiveM.Server.Infrastructure.Identity.Extensions;

internal static class ServiceCollectionExtensions
{
	private const string BaseAddressVariableName = "Identity__BaseAddress";
	private const string ProjectExternalIdVariableName = "ServerIdentity__ProjectExternalId";
	private const string ProjectSecretVariableName = "ServerIdentity__ProjectSecret";

	internal static IServiceCollection AddIdentityClientDependencies(this IServiceCollection services)
	{
		ArgumentNullException.ThrowIfNull(services);

		return services.AddZyunSoftIdentityClient(ConfigureIdentityClient);
	}

	private static void ConfigureIdentityClient(IdentityClientOptions options)
	{
		options.BaseAddress = new Uri(GetRequiredEnvironmentVariable(BaseAddressVariableName), UriKind.Absolute);
		options.ProjectExternalId = Guid.Parse(GetRequiredEnvironmentVariable(ProjectExternalIdVariableName));
		options.ProjectSecret = GetRequiredEnvironmentVariable(ProjectSecretVariableName);
	}

	private static string GetRequiredEnvironmentVariable(string variableName)
	{
		return Environment.GetEnvironmentVariable(variableName)
			?? throw new InvalidOperationException($"Змінна середовища '{variableName}' не налаштована.");
	}
}
