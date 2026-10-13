using ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Exceptions;

namespace ZyunSoft.VoliaRP.FiveM.Service.Features.Clothing.Modules.Outfits.Exceptions;

/// <summary>Базовий доменний виняток підмодуля аутфітів.</summary>
public abstract class ClothingOutfitException(
	string code,
	string messageKey,
	string defaultMessage,
	int statusCode = 400,
	Type? resourceType = null)
	: ClothingException(
		code,
		messageKey,
		defaultMessage,
		statusCode,
		resourceType ?? typeof(ClothingOutfitException))
{
}

/// <summary>Назва аутфіта порожня або задовга.</summary>
public sealed class ClothingOutfitNameInvalidException()
	: ClothingOutfitException(
		"outfit_name_invalid",
		"OutfitNameInvalid",
		"Назва аутфіта має містити від 1 до 64 символів.")
{
}
