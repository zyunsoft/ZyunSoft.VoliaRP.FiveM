using System.Reflection;

using Microsoft.AspNetCore.Http.Metadata;

namespace ZyunSoft.VoliaRP.FiveM.Service.Workflows.Security.CountryRestriction.Presentation;

/// <summary>
/// Позначає endpoint, для якого потрібно перевірити обмеження країни.
/// </summary>
[AttributeUsage(AttributeTargets.Class | AttributeTargets.Method, Inherited = true)]
public sealed class RequireCountryRestrictionAttribute : Attribute, IEndpointMetadataProvider
{
	public static void PopulateMetadata(
		MethodInfo method,
		EndpointBuilder builder)
	{
		builder.Metadata.Add(RequireCountryRestrictionMetadata.Instance);
	}
}

/// <summary>
/// Metadata-маркер endpoint-а з перевіркою обмежень країни.
/// </summary>
public sealed class RequireCountryRestrictionMetadata
{
	public static RequireCountryRestrictionMetadata Instance { get; } = new();

	private RequireCountryRestrictionMetadata()
	{
	}
}
