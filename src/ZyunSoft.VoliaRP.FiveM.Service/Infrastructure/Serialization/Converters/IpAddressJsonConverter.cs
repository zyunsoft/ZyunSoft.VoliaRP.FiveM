using System.Net;
using System.Text.Json;
using System.Text.Json.Serialization;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Serialization.Converters;

/// <summary>
/// Серіалізує IP-адресу як звичайний рядок у JSON.
/// </summary>
internal sealed class IpAddressJsonConverter : JsonConverter<IPAddress>
{
	public override IPAddress Read(
		ref Utf8JsonReader reader,
		Type typeToConvert,
		JsonSerializerOptions options)
	{
		if (reader.TokenType != JsonTokenType.String
			|| !IPAddress.TryParse(reader.GetString(), out IPAddress? ipAddress))
		{
			throw new JsonException("IP-адреса має бути коректним рядком.");
		}

		return ipAddress;
	}

	public override void Write(
		Utf8JsonWriter writer,
		IPAddress value,
		JsonSerializerOptions options)
	{
		writer.WriteStringValue(value.ToString());
	}
}
