using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.State.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Common.State.Serialization;

/// <summary>
/// Перетворює доменний стан у JSON для persistence та назад.
/// </summary>
internal static class StateJsonSerializer
{
	internal static IReadOnlyDictionary<string, IStateExtension> Deserialize(
		string json,
		IReadOnlySet<string>? ignoredProperties = null)
	{
		if (string.IsNullOrWhiteSpace(json))
		{
			throw new StateJsonRequiredException();
		}

		try
		{
			using JsonDocument document = JsonDocument.Parse(json);
			if (document.RootElement.ValueKind != JsonValueKind.Object)
			{
				throw new StateValueInvalidException();
			}

			Dictionary<string, IStateExtension> result = new(StringComparer.Ordinal);
			foreach (JsonProperty property in document.RootElement.EnumerateObject())
			{
				if (ignoredProperties?.Contains(property.Name) == true)
				{
					continue;
				}

				result.Add(property.Name, new JsonStateExtension(property.Value.Clone()));
			}

			return result;
		}
		catch (JsonException)
		{
			throw new StateJsonInvalidException();
		}
	}

	internal static TEnum DeserializeEnum<TEnum>(
		string json,
		string propertyName,
		TEnum defaultValue)
		where TEnum : struct, Enum
	{
		if (string.IsNullOrWhiteSpace(json))
		{
			throw new StateJsonRequiredException();
		}

		try
		{
			using JsonDocument document = JsonDocument.Parse(json);
			if (document.RootElement.ValueKind != JsonValueKind.Object)
			{
				throw new StateValueInvalidException();
			}

			if (!document.RootElement.TryGetProperty(propertyName, out JsonElement property))
			{
				return defaultValue;
			}

			if (property.ValueKind != JsonValueKind.String
				|| !Enum.TryParse(property.GetString(), ignoreCase: false, out TEnum value))
			{
				throw new StateValueInvalidException();
			}

			return value;
		}
		catch (JsonException)
		{
			throw new StateJsonInvalidException();
		}
	}

	internal static string Serialize(
		State state,
		JsonSerializerOptions serializerOptions)
	{
		ArgumentNullException.ThrowIfNull(state);
		ArgumentNullException.ThrowIfNull(serializerOptions);

		return JsonSerializer.Serialize(
			BuildValue(state),
			serializerOptions);
	}

	internal static JsonElement SerializeToElement(
		State state,
		JsonSerializerOptions serializerOptions)
	{
		ArgumentNullException.ThrowIfNull(state);
		ArgumentNullException.ThrowIfNull(serializerOptions);

		return JsonSerializer.SerializeToElement(
			BuildValue(state),
			serializerOptions);
	}

	private static Dictionary<string, object?> BuildValue(State state)
	{
		Dictionary<string, object?> value = new(StringComparer.Ordinal);
		foreach ((var key, IStateExtension extension) in state.Extensions)
		{
			value.Add(
				key,
				extension is JsonStateExtension jsonExtension
					? jsonExtension.Value
					: extension);
		}

		foreach ((var key, var property) in state.SerializationProperties)
		{
			value[key] = property;
		}

		return value;
	}

	private sealed class JsonStateExtension(JsonElement value) : IStateExtension
	{
		internal JsonElement Value { get; } = value;
	}
}
