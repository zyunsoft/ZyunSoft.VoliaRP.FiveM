using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Appearance.Hair;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Model;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data.Name;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

/// <summary>Правила, що діють лише під час створення, але не під час майбутніх cosmetic-механік.</summary>
public static class CharacterCreationPolicy
{
	public static void Validate(CharacterData data)
	{
		ArgumentNullException.ThrowIfNull(data);

		if (data.Model.Gender == CharacterModelGender.Female && data.Appearance.Hair?.BeardStyle >= 0)
		{
			throw new CharacterFemaleBeardNotAllowedException();
		}

		if (data.Name.SurnameOrigin != CharacterSurnameOrigin.Birth
			|| data.Name.BirthSurname != data.Name.CurrentSurname)
		{
			throw new CharacterSurnameOriginInvalidException();
		}
	}
}
