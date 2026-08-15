using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Name;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters;

/// <summary>Aggregate root ігрового персонажа.</summary>
public sealed class Character
{
	private Character(CharacterId id, CharacterData data)
	{
		if (data is null)
		{
			throw new CharacterDataRequiredException();
		}

		if (data.OwnerId.Value <= 0)
		{
			throw new CharacterOwnerIdRequiredException();
		}
		if (data.Name is null)
		{
			throw new CharacterNameRequiredException();
		}

		if (data.Model is null)
		{
			throw new CharacterModelRequiredException();
		}

		if (data.Appearance is null)
		{
			throw new CharacterAppearanceRequiredException();
		}

		if (!Enum.IsDefined(data.Status))
		{
			throw new CharacterStatusInvalidException();
		}

		if (!Enum.IsDefined(data.Name.SurnameOrigin))
		{
			throw new CharacterSurnameOriginInvalidException();
		}

		if (id.Value < 0)
		{
			throw new CharacterIdMustBeNonNegativeException();
		}

		Id = id;
		Data = data;
	}

	public CharacterId Id { get; }

	public CharacterData Data { get; }

	public static Character Create(CharacterData data)
	{
		return new Character(new CharacterId(0), data);
	}

	internal static Character Restore(CharacterId id, CharacterData data)
	{
		return new Character(id, data);
	}
}
