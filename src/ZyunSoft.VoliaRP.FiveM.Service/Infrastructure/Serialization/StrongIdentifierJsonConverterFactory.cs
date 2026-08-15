using System.Text.Json;
using System.Text.Json.Serialization;

using ZyunSoft.VoliaRP.FiveM.Service.Features.AuthFlows;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Assets;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Colors;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.Eyes;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.Features;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Face.HeadBlend;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Model;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Name;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Drafts;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Shared.Identifiers;
using ZyunSoft.VoliaRP.FiveM.Service.Features.TwoFactorAuthentication;

namespace ZyunSoft.VoliaRP.FiveM.Service.Infrastructure.Serialization;

/// <summary>Серіалізує спільні strongly typed identifiers як їхні примітивні значення.</summary>
internal sealed class StrongIdentifierJsonConverterFactory : JsonConverterFactory
{
	public override bool CanConvert(Type typeToConvert)
	{
		return typeToConvert == typeof(UserId) ||
			typeToConvert == typeof(CharacterId) ||
			typeToConvert == typeof(CharacterDraftId) ||
			typeToConvert == typeof(CharacterModelId) ||
			typeToConvert == typeof(CharacterFirstName) ||
			typeToConvert == typeof(CharacterSurname) ||
			typeToConvert == typeof(CharacterAppearanceAssetId) ||
			typeToConvert == typeof(CharacterColorId) ||
			typeToConvert == typeof(CharacterEyeColor) ||
			typeToConvert == typeof(FaceMorph) ||
			typeToConvert == typeof(FaceBlendIndex) ||
			typeToConvert == typeof(FaceMix) ||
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

		if (typeToConvert == typeof(CharacterId))
		{
			return new StrongIdentifierJsonConverter<CharacterId, long>(value => new CharacterId(value), id => id.Value);
		}

		if (typeToConvert == typeof(CharacterDraftId))
		{
			return new StrongIdentifierJsonConverter<CharacterDraftId, long>(value => new CharacterDraftId(value), id => id.Value);
		}

		if (typeToConvert == typeof(CharacterModelId))
		{
			return new StrongIdentifierJsonConverter<CharacterModelId, string>(value => new CharacterModelId(value), id => id.Value);
		}

		if (typeToConvert == typeof(CharacterFirstName))
		{
			return new StrongIdentifierJsonConverter<CharacterFirstName, string>(value => new CharacterFirstName(value), id => id.Value);
		}

		if (typeToConvert == typeof(CharacterSurname))
		{
			return new StrongIdentifierJsonConverter<CharacterSurname, string>(value => new CharacterSurname(value), id => id.Value);
		}

		if (typeToConvert == typeof(CharacterAppearanceAssetId))
		{
			return new StrongIdentifierJsonConverter<CharacterAppearanceAssetId, string>(value => new CharacterAppearanceAssetId(value), id => id.Value);
		}

		if (typeToConvert == typeof(CharacterColorId))
		{
			return new StrongIdentifierJsonConverter<CharacterColorId, int>(value => new CharacterColorId(value), id => id.Value);
		}

		if (typeToConvert == typeof(CharacterEyeColor))
		{
			return new StrongIdentifierJsonConverter<CharacterEyeColor, int>(value => new CharacterEyeColor(value), id => id.Value);
		}

		if (typeToConvert == typeof(FaceMorph))
		{
			return new StrongIdentifierJsonConverter<FaceMorph, float>(value => new FaceMorph(value), id => id.Value);
		}

		if (typeToConvert == typeof(FaceBlendIndex))
		{
			return new StrongIdentifierJsonConverter<FaceBlendIndex, int>(value => new FaceBlendIndex(value), id => id.Value);
		}

		if (typeToConvert == typeof(FaceMix))
		{
			return new StrongIdentifierJsonConverter<FaceMix, float>(value => new FaceMix(value), id => id.Value);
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
