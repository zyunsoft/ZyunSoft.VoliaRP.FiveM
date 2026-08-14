using System.Text.Json;
using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Serialization;

/// <summary>Серіалізує спільні strongly typed identifiers як їхні примітивні значення.</summary>
internal sealed class StrongIdentifierJsonConverterFactory : JsonConverterFactory
{
	public override bool CanConvert(Type typeToConvert)
	{
		return typeToConvert == typeof(UserId) ||
			typeToConvert == typeof(IdentityUserId) ||
			typeToConvert == typeof(IdentitySessionId) ||
			typeToConvert == typeof(SessionId) ||
			typeToConvert == typeof(SocialClubId) ||
			typeToConvert == typeof(DiscordId) ||
			typeToConvert == typeof(CorrelationId) ||
			typeToConvert == typeof(AuthFlowId) ||
			typeToConvert == typeof(TwoFactorChallengeId);
	}

	public override JsonConverter CreateConverter(Type typeToConvert, JsonSerializerOptions options)
	{
		ArgumentNullException.ThrowIfNull(typeToConvert);
		ArgumentNullException.ThrowIfNull(options);

		if (typeToConvert == typeof(UserId))
		{
			return new StrongIdentifierJsonConverter<UserId, long>(value => new UserId(value), id => id.Value);
		}

		if (typeToConvert == typeof(IdentityUserId))
		{
			return new StrongIdentifierJsonConverter<IdentityUserId, Guid>(value => new IdentityUserId(value), id => id.Value);
		}

		if (typeToConvert == typeof(IdentitySessionId))
		{
			return new StrongIdentifierJsonConverter<IdentitySessionId, Guid>(value => new IdentitySessionId(value), id => id.Value);
		}

		if (typeToConvert == typeof(SessionId))
		{
			return new StrongIdentifierJsonConverter<SessionId, Guid>(value => new SessionId(value), id => id.Value);
		}

		if (typeToConvert == typeof(SocialClubId))
		{
			return new StrongIdentifierJsonConverter<SocialClubId, string>(value => new SocialClubId(value), id => id.Value);
		}

		if (typeToConvert == typeof(DiscordId))
		{
			return new StrongIdentifierJsonConverter<DiscordId, string>(value => new DiscordId(value), id => id.Value);
		}

		if (typeToConvert == typeof(CorrelationId))
		{
			return new StrongIdentifierJsonConverter<CorrelationId, string>(value => new CorrelationId(value), id => id.Value);
		}

		if (typeToConvert == typeof(AuthFlowId))
		{
			return new StrongIdentifierJsonConverter<AuthFlowId, Guid>(value => new AuthFlowId(value), id => id.Value);
		}

		return new StrongIdentifierJsonConverter<TwoFactorChallengeId, Guid>(value => new TwoFactorChallengeId(value), id => id.Value);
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
