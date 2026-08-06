using System.Text.Json;

using Microsoft.AspNetCore.Diagnostics.HealthChecks;

namespace ZyunSoft.VoliaRP.FiveM.Service.Presentation.Extensions;

/// <summary>
/// Надає маршрути health checks Service.
/// </summary>
internal static class HealthCheckEndpointRouteBuilderExtensions
{
	/// <summary>
	/// Реєструє liveness і readiness health checks.
	/// </summary>
	public static IEndpointRouteBuilder MapServiceHealthChecks(this IEndpointRouteBuilder endpoints, IHostEnvironment environment)
	{
		ArgumentNullException.ThrowIfNull(endpoints);
		ArgumentNullException.ThrowIfNull(environment);

		_ = endpoints.MapHealthChecks("/health/live", new HealthCheckOptions
		{
			Predicate = _ => false
		});

		_ = endpoints.MapHealthChecks("/health/ready", new HealthCheckOptions
		{
			Predicate = check => check.Tags.Contains("ready"),
			ResponseWriter = async (context, report) =>
			{
				context.Response.ContentType = "application/json; charset=utf-8";
				var includeDescription = environment.IsDevelopment();
				var payload = new
				{
					status = report.Status.ToString(),
					entries = report.Entries.ToDictionary(
						entry => entry.Key,
						entry => new
						{
							status = entry.Value.Status.ToString(),
							description = includeDescription ? (entry.Value.Description ?? entry.Value.Exception?.Message) : null,
							duration = entry.Value.Duration.TotalMilliseconds
						})
				};

				JsonSerializerOptions serializerOptions = context.RequestServices.GetRequiredService<JsonSerializerOptions>();
				await context.Response.WriteAsJsonAsync(payload, serializerOptions);
			}
		});

		return endpoints;
	}
}
