using System.Globalization;

namespace ZyunSoft.VoliaRP.FiveM.SharedKernel.Configuration;

/// <summary>
/// Надає типобезпечне читання обов'язкових і необов'язкових змінних середовища.
/// </summary>
public static class EnvironmentVariables
{
	/// <summary>
	/// Повертає обов'язкову числову змінну середовища.
	/// </summary>
	public static long GetRequiredLong(string name)
	{
		return long.TryParse(GetRequiredString(name), NumberStyles.Integer, CultureInfo.InvariantCulture, out var value)
			? value
			: throw new InvalidOperationException($"Значення змінної середовища '{name}' не є числом.");
	}

	/// <summary>
	/// Повертає обов'язкову GUID-змінну середовища.
	/// </summary>
	public static Guid GetRequiredGuid(string name)
	{
		return Guid.TryParse(GetRequiredString(name), out Guid value)
			? value
			: throw new InvalidOperationException($"Значення змінної середовища '{name}' не є GUID.");
	}

	/// <summary>
	/// Повертає обов'язкову рядкову змінну середовища.
	/// </summary>
	public static string GetRequiredString(string name)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(name);

		var value = System.Environment.GetEnvironmentVariable(name);
		if (string.IsNullOrWhiteSpace(value))
		{
			throw new InvalidOperationException($"Змінну середовища '{name}' не знайдено.");
		}

		return value.Trim();
	}

	/// <summary>
	/// Повертає необов'язкову рядкову змінну середовища або <see langword="null"/>.
	/// </summary>
	public static string? GetOptionalString(string name)
	{
		ArgumentException.ThrowIfNullOrWhiteSpace(name);

		var value = System.Environment.GetEnvironmentVariable(name);
		return string.IsNullOrWhiteSpace(value) ? null : value.Trim();
	}
}
