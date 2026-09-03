using System.Text.Json;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.State;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.State.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Serialization;

/// <summary>
/// Перетворює доменний стан у JSON для persistence та назад.
/// </summary>
internal static class StateJsonSerializer
{
	internal static IReadOnlyDictionary<string, IStateExtension> Deserialize(string json)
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

			var result = new Dictionary<string, IStateExtension>(StringComparer.Ordinal);
			foreach (JsonProperty property in document.RootElement.EnumerateObject())
			{
				result.Add(property.Name, new JsonStateExtension(property.Value.Clone()));
			}

			return result;
		}
		catch (JsonException)
		{
			throw new StateJsonInvalidException();
		}
	}

	internal static string Serialize(State state)
	{
		ArgumentNullException.ThrowIfNull(state);

		var value = new Dictionary<string, object?>(StringComparer.Ordinal);
		foreach ((string key, IStateExtension extension) in state.Extensions)
		{
			value.Add(
				key,
				extension is JsonStateExtension jsonExtension
					? jsonExtension.Value
					: extension);
		}

		return JsonSerializer.Serialize(value);
	}

	private sealed class JsonStateExtension(JsonElement value) : IStateExtension
	{
		internal JsonElement Value { get; } = value;
	}
}
