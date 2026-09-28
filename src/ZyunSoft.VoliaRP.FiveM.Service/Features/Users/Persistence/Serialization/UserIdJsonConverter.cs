using System.Text.Json;
using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Data;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Users.Persistence.Serialization;

/// <summary>
/// Перетворює ідентифікатор користувача на числове JSON-значення.
/// </summary>
internal sealed class UserIdJsonConverter : JsonConverter<UserId>
{
	public override UserId Read(
		ref Utf8JsonReader reader,
		Type typeToConvert,
		JsonSerializerOptions options)
	{
		var value = JsonSerializer.Deserialize<long>(ref reader, options);
		return new UserId(value);
	}

	public override void Write(
		Utf8JsonWriter writer,
		UserId value,
		JsonSerializerOptions options)
	{
		JsonSerializer.Serialize(writer, value.Value, options);
	}
}
