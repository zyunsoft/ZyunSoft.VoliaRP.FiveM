namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Characters.Data;

/// <summary>
/// Стан життєвого циклу персонажа.
/// </summary>
public enum CharacterStatus : short
{
	/// <summary>
	/// Персонаж ще проходить початкове створення.
	/// </summary>
	Creating = 1,

	/// <summary>
	/// Персонаж готовий до гри.
	/// </summary>
	Ready = 2
}
