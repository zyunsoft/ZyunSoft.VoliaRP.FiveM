namespace ZyunSoft.VoliaRP.FiveM.Service.Features.AirAlerts.Data.Extensions;

/// <summary>Допоміжні операції над плоским списком локацій повітряних тривог.</summary>
internal static class AirAlertLocationExtensions
{
	public static void MergeByName(
		this IDictionary<string, AirAlertLocation> locations,
		AirAlertLocation candidate)
	{
		ArgumentNullException.ThrowIfNull(locations);
		ArgumentNullException.ThrowIfNull(candidate);

		var name = candidate.Name.Trim();
		if (name.Length == 0)
		{
			throw new ArgumentException("Назва локації не може бути порожньою.", nameof(candidate));
		}

		if (!locations.TryGetValue(name, out AirAlertLocation? current)
			|| GetAlertPriority(candidate.AlertType) > GetAlertPriority(current.AlertType))
		{
			locations[name] = candidate with { Name = name };
		}
	}

	private static int GetAlertPriority(string alertType)
	{
		return alertType switch
		{
			AirAlertLocation.RedAlertType => 2,
			AirAlertLocation.YellowAlertType => 1,
			AirAlertLocation.NoAlertType => 0,
			_ => throw new ArgumentException($"Невідомий тип повітряної тривоги '{alertType}'.", nameof(alertType)),
		};
	}

	public static IReadOnlyList<AirAlertLocation> ToOrderedList(
		this IDictionary<string, AirAlertLocation> locations)
	{
		ArgumentNullException.ThrowIfNull(locations);

		return [.. locations.Values
			.OrderBy(static alert => alert.Name, StringComparer.OrdinalIgnoreCase)
			.ThenBy(static alert => alert.Name, StringComparer.Ordinal)];
	}
}
