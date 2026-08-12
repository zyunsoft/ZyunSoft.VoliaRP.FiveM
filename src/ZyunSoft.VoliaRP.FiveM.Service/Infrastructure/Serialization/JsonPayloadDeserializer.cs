using System.Text.Json;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Serialization;

/// <summary>
/// Безпечно десеріалізує JSON payload у типізований об'єкт.
/// </summary>
public sealed class JsonPayloadDeserializer(JsonSerializerOptions serializerOptions)
{
	public bool TryDeserialize<TPayload>(JsonElement payload, out TPayload? result)
	{
		try
		{
			result = JsonSerializer.Deserialize<TPayload>(payload, serializerOptions);
			return result is not null;
		}
		catch (JsonException)
		{
			result = default;
			return false;
		}
		catch (NotSupportedException)
		{
			result = default;
			return false;
		}
	}
}
