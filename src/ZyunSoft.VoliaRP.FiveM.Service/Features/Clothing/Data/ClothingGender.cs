using ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;
using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Data;

/// <summary>Стать, для якої призначений предмет одягу.</summary>
public readonly record struct ClothingGender
{
	/// <summary>Одяг підходить персонажам будь-якої статі.</summary>
	public static readonly ClothingGender Unisex = new(0);

	/// <summary>Одяг призначений для чоловічого персонажа.</summary>
	public static readonly ClothingGender Male = new(1);

	/// <summary>Одяг призначений для жіночого персонажа.</summary>
	public static readonly ClothingGender Female = new(2);

	/// <summary>Перевіряє, чи підходить цей одяг персонажу.</summary>
	public bool IsCompatibleWith(CharacterGender characterGender)
	{
		return this == Unisex || Value == (short)characterGender;
	}

	/// <summary>Відновлює стать одягу з її збереженого числового значення.</summary>
	public static ClothingGender From(short value)
	{
		return value switch
		{
			0 => Unisex,
			1 => Male,
			2 => Female,
			_ => throw new ClothingGenderInvalidException()
		};
	}

	/// <summary>Числове значення для збереження в базі даних.</summary>
	public short Value { get; }

	private ClothingGender(short value)
	{
		Value = value;
	}
}
