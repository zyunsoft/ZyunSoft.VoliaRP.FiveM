using System.Text.Json;
using System.Text.Json.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.Correlation;

/// <summary>
/// JSON-конвертер ідентифікатора кореляції.
/// </summary>
internal sealed class CorrelationIdJsonConverter : JsonConverter<CorrelationId>
{
	public override CorrelationId Read(
		ref Utf8JsonReader reader,
		Type typeToConvert,
		JsonSerializerOptions options)
	{
		var value = JsonSerializer.Deserialize<string>(ref reader, options);
		return new CorrelationId(value ?? throw new JsonException("Значення CorrelationId відсутнє."));
	}

	public override void Write(
		Utf8JsonWriter writer,
		CorrelationId value,
		JsonSerializerOptions options)
	{
		JsonSerializer.Serialize(writer, value.Value, options);
	}
}
