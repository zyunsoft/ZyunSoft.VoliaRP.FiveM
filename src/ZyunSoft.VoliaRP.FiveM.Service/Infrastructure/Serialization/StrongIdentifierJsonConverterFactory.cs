using System.Text.Json;
using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.Correlation;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Common.Identifiers.User;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Serialization;

/// <summary>Серіалізує спільні strongly typed identifiers як їхні примітивні значення.</summary>
internal sealed class StrongIdentifierJsonConverterFactory : JsonConverterFactory
{
	public override bool CanConvert(Type typeToConvert)
	{
		return typeToConvert == typeof(CorrelationId)
			|| typeToConvert == typeof(UserId);
	}

	public override JsonConverter CreateConverter(Type typeToConvert, JsonSerializerOptions options)
	{
		ArgumentNullException.ThrowIfNull(typeToConvert);
		ArgumentNullException.ThrowIfNull(options);

		if (typeToConvert == typeof(CorrelationId))
		{
			return new StrongIdentifierJsonConverter<CorrelationId, string>(value => new CorrelationId(value), id => id.Value);
		}

		if (typeToConvert == typeof(UserId))
		{
			return new StrongIdentifierJsonConverter<UserId, long>(value => new UserId(value), id => id.Value);
		}

		throw new NotSupportedException($"Тип {typeToConvert} не підтримується фабрикою strongly typed identifier конвертерів.");
	}

	private sealed class StrongIdentifierJsonConverter<TIdentifier, TValue>(
		Func<TValue, TIdentifier> create,
		Func<TIdentifier, TValue> getValue) : JsonConverter<TIdentifier>
	{
		public override TIdentifier Read(ref Utf8JsonReader reader, Type typeToConvert, JsonSerializerOptions options)
		{
			TValue? value = JsonSerializer.Deserialize<TValue>(ref reader, options);
			return create(value ?? throw new JsonException($"Значення {typeof(TIdentifier).Name} відсутнє."));
		}

		public override void Write(Utf8JsonWriter writer, TIdentifier value, JsonSerializerOptions options)
		{
			JsonSerializer.Serialize(writer, getValue(value), options);
		}
	}
}
