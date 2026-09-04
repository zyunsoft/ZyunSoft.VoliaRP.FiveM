using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.Correlation.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.Correlation;

/// <summary>Ідентифікатор, що пов'язує одну runtime-операцію між Service і FiveM.</summary>
[JsonConverter(typeof(CorrelationIdJsonConverter))]
public readonly record struct CorrelationId
{
	/// <summary>Створює нормалізований ідентифікатор.</summary>
	public CorrelationId(string value)
	{
		if (string.IsNullOrWhiteSpace(value))
		{
			throw new CorrelationIdRequiredException();
		}

		Value = value.Trim();
	}

	/// <summary>Нормалізоване значення.</summary>
	public string Value { get; }

	/// <inheritdoc />
	public override string ToString()
	{
		return Value;
	}
}
